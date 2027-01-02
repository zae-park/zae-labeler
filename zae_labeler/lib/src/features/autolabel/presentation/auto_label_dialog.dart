// lib/src/features/autolabel/presentation/auto_label_dialog.dart
//
// 검수 화면의 "AI 자동 라벨링": 키·모델 설정 → 범위 고르기 → 진행(멈출 수 있음) → 결과.
import 'package:zae_labeler/src/shared/ui/guide/overview_diagrams.dart' show showAiGuide;
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart' show GuideButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../label/label.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../project/project.dart';
import '../../review/review.dart';
import '../application/auto_label_runner.dart';
import '../data/claude_labeler.dart';
import '../application/auto_label_provider.dart';
import '../application/ai_usage_provider.dart';
import '../application/local_models_provider.dart';
import '../application/example_check.dart';
import '../application/auto_label_undo.dart';
import '../domain/label_examples.dart';
import '../domain/open_models.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 이 프로젝트에 AI 자동 라벨링을 쓸 수 있는지(라벨링 종류에 따라).
bool canAutoLabel(Project project) => autoLabelSupportsMode(project.mode);

/// AI 자동 라벨링 대화상자를 엽니다.
/// [localModel]을 주면 API 키 대신 이 기기에서 오픈 모델로 라벨링합니다.
/// AI 자동 라벨링 대화상자를 엽니다. 끝난 뒤 "지금 확인하기"를 누르면 true.
Future<bool> showAutoLabelDialog(BuildContext context, Project project, {OpenModel? localModel}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AutoLabelDialog(project: project, localModel: localModel),
    ) ??
    false;

class AutoLabelButton extends ConsumerWidget {
  final Project project;

  /// 대화상자를 닫은 뒤(지금 확인하기를 눌렀으면 true)
  final void Function(bool reviewNow)? onClosed;
  const AutoLabelButton({super.key, required this.project, this.onClosed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canAutoLabel(project)) return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey('auto-label'),
      icon: const Icon(LucideIcons.sparkles),
      tooltip: context.l10n.ai_autoLabel,
      onPressed: () async {
        final now = await showAutoLabelDialog(context, project);
        onClosed?.call(now);
      },
    );
  }
}

class AutoLabelDialog extends ConsumerStatefulWidget {
  final Project project;
  final OpenModel? localModel;
  const AutoLabelDialog({super.key, required this.project, this.localModel});

  @override
  ConsumerState<AutoLabelDialog> createState() => _AutoLabelDialogState();
}

/// 라벨 없는 항목 / 확인 안 한 AI 초벌 다시 / 사람 라벨까지 모두(확인 후 덮어씀)
enum _Scope { unlabeled, aiDrafts, overwrite }

/// 마지막 AI 초벌을 되돌립니다(지금 검수 표시를 기준으로). 기록이 없으면 null.
Future<AutoLabelUndoResult?> undoLastAutoLabelRun(WidgetRef ref, String projectId) async {
  final record = ref.read(lastAutoLabelRunProvider)[projectId];
  final project = ref.read(projectListProvider).value?.where((p) => p.id == projectId).firstOrNull;
  if (record == null || project == null) return null;
  final result = await undoAutoLabelRun(
    project,
    record,
    labels: ref.read(labelUseCasesProvider),
    markReview: ref.read(projectListProvider.notifier).setReviewMarks,
  );
  ref.read(lastAutoLabelRunProvider.notifier).forget(projectId);
  ref.invalidate(reviewLabelsProvider(projectId));
  ref.invalidate(projectSummaryProvider(projectId));
  return result;
}

/// 되돌린 결과 문구
String autoLabelUndoMessage(BuildContext context, AutoLabelUndoResult r) =>
    [context.l10n.ai_undone(r.restored), if (r.kept > 0) context.l10n.ai_undoKept(r.kept)].join(' ');

class _AutoLabelDialogState extends ConsumerState<AutoLabelDialog> {
  late final TextEditingController _key;
  late String _model;
  _Scope _scope = _Scope.unlabeled;
  int? _limit = 20; // null = 전체
  bool _obscure = true;

  List<ReviewItem>? _items;

  /// 사람이 붙인 라벨 중 예시로 보낼 것과, 먼저 맞춰 볼 것(예시와 겹치지 않음)
  List<LabelExample> _examples = const [];
  List<LabelModel> _held = const [];
  bool _useExamples = true;
  Future<List<ClaudeExample>>? _claudeExamples;
  Future<Map<String, List<double>>>? _prototypes;
  Future<Map<String, double>>? _thresholds;
  bool _busy = false;
  bool _checking = false;
  ExampleCheckResult? _check;

  AutoLabelRunner? _runner;
  AutoLabelUndoResult? _undone;
  bool _undoing = false;
  AutoLabelProgress? _progress;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final s = ref.read(autoLabelSettingsProvider);
    _key = TextEditingController(text: s.apiKey);
    _model = s.model;
    _loadItems();
  }

  Future<void> _loadItems() async {
    final labels = await ref.read(labelUseCasesProvider).loadAll(widget.project.id);
    if (!mounted) return;
    final examples = pickExamples(widget.project, labels);
    final exampleIds = {for (final e in examples) e.itemId};
    final heldIds = {for (final e in pickExamples(widget.project, labels, exclude: exampleIds, maxTotal: 6)) e.itemId};
    setState(() {
      _items = computeProjectStats(widget.project, labels).items;
      _examples = examples;
      _held = [
        for (final m in labels)
          if (heldIds.contains(m.dataId)) m,
      ];
    });
    // 라벨 없는 항목이 없으면 다음으로 안전한 범위를 먼저 고릅니다(덮어쓰기는 직접 골라야 함).
    if (_targets(_Scope.unlabeled).isEmpty && _targets(_Scope.aiDrafts).isNotEmpty) setState(() => _scope = _Scope.aiDrafts);
  }

  /// 이 실행 방식이 예시를 쓸 수 있는지: Claude는 지원하는 모든 종류, 기기 안 모델은 분류(CLIP)만.
  /// 상자 찾기 모델은 사람이 그린 상자로 클래스별 기준 점수를 맞춥니다.
  bool get _examplesSupported => widget.localModel == null || widget.localModel!.task == OpenModelTask.zeroShotClassify || _localDetect;

  bool get _localDetect =>
      widget.project.mode == LabelingMode.boundingBox &&
      (widget.localModel?.task == OpenModelTask.zeroShotDetect || widget.localModel?.task == OpenModelTask.cocoDetect);

  /// 기기 안 분류 모델은 모든 클래스에 기준점이 있어야 예시를 씁니다.
  /// 상자 찾기는 상자가 하나라도 그려진 예시가 있어야 합니다.
  bool get _examplesEnough =>
      _examples.isNotEmpty &&
      (widget.localModel == null || (_localDetect ? _examples.any((e) => answerClasses(e.answer).isNotEmpty) : coversAllClasses(widget.project, _examples)));

  bool get _examplesActive => _examplesSupported && _examplesEnough && _useExamples;

  /// 맞춰 보기를 할 수 있는 종류인지(키포인트 등은 비교 규칙이 없음)
  bool get _canCheck => _held.isNotEmpty && answersAgree(widget.project.mode, const {}, const {}) != null;

  Future<List<AutoLabelFile>> Function(String) get _load {
    final load = ref.read(autoLabelFileLoaderProvider);
    return (id) => load(widget.project, id);
  }

  /// 지금 설정(예시 포함 여부)으로 항목 하나를 묻는 함수. Claude는 키를 저장한 뒤 부릅니다.
  Future<AskLabel?> _ask() async {
    final project = widget.project;
    if (widget.localModel case final m?) {
      if (!await ref.read(localModelsProvider.notifier).download(m)) return null;
      final engine = ref.read(localModelEngineProvider);
      if (_localDetect) {
        final thresholds = _examplesActive ? await (_thresholds ??= calibrateBoxThresholds(engine, m, project, _examples, _load)) : const <String, double>{};
        return localModelAsk(engine, m, project, thresholds: thresholds);
      }
      final protos = _examplesActive ? await (_prototypes ??= buildClassPrototypes(engine, m, project, _examples, _load)) : const <String, List<double>>{};
      return localModelAsk(engine, m, project, prototypes: protos);
    }
    final key = ref.read(autoLabelSettingsProvider).apiKey;
    if (key.isEmpty) return null;
    final labeler = ClaudeLabeler(client: ref.read(autoLabelHttpClientProvider), apiKey: key, model: _model);
    final examples = _examplesActive ? await (_claudeExamples ??= _loadClaudeExamples()) : const <ClaudeExample>[];
    return (files) => labeler.label(project, files, examples: examples);
  }

  Future<List<ClaudeExample>> _loadClaudeExamples() async {
    final out = <ClaudeExample>[];
    for (final e in _examples) {
      try {
        final files = await _load(e.itemId);
        out.add(ClaudeExample(files, ClaudeLabeler.exampleAnswer(widget.project, e.answer, files)));
      } catch (_) {
        // 파일을 읽지 못한 예시는 빼고 보냅니다.
      }
    }
    return out;
  }

  Future<void> _runCheck() async {
    if (widget.localModel == null) await ref.read(autoLabelSettingsProvider.notifier).save(apiKey: _key.text, model: _model);
    setState(() {
      _checking = true;
      _check = null;
    });
    ExampleCheckResult? result;
    try {
      final ask = await _ask();
      if (ask != null) result = await checkAgainstHumans(project: widget.project, humans: _held, loadFiles: _load, ask: ask, cancelled: () => !mounted);
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
          _check = result;
        });
      }
    }
  }

  @override
  void dispose() {
    _runner?.cancel();
    _key.dispose();
    super.dispose();
  }

  /// 예시로 쓰는 항목은 AI가 다시 라벨링하지 않습니다(자기 답을 베끼게 되므로).
  List<String> _targets(_Scope scope) {
    final examples = _examplesActive ? {for (final e in _examples) e.itemId} : const <String>{};
    bool inScope(ReviewItem i) {
      final mark = widget.project.review[i.id];
      if (mark?.status == ReviewStatus.approved || examples.contains(i.id)) return false;
      return switch (scope) {
        _Scope.unlabeled => i.status == LabelStatus.incomplete,
        _Scope.aiDrafts => _isUncheckedDraft(mark),
        _Scope.overwrite => true,
      };
    }

    return [
      for (final i in _items ?? const <ReviewItem>[])
        if (inScope(i)) i.id,
    ];
  }

  static bool _isUncheckedDraft(ReviewMark? m) => m?.status == ReviewStatus.aiSuggested && !m!.edited;

  /// [ids] 가운데 사람이 붙이거나 고친 라벨(덮어쓰면 사람 작업이 바뀌는 항목) 수
  int _humanCount(List<String> ids) {
    final status = {for (final i in _items ?? const <ReviewItem>[]) i.id: i.status};
    return ids.where((id) => status[id] != LabelStatus.incomplete && !_isUncheckedDraft(widget.project.review[id])).length;
  }

  /// 사람 라벨을 덮어쓰는 범위면 한 번 더 묻습니다.
  Future<void> _onStart() async {
    if (_scope == _Scope.overwrite) {
      final all = _targets(_scope);
      final n = _humanCount(_limit == null ? all : all.take(_limit!).toList());
      if (n > 0) {
        final l = context.l10n;
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l.ai_overwriteTitle),
            content: Text(l.ai_overwriteBody(n)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
              FilledButton(key: const ValueKey('auto-label-overwrite-ok'), onPressed: () => Navigator.pop(c, true), child: Text(l.ai_overwriteConfirm)),
            ],
          ),
        );
        if (ok != true || !mounted) return;
      }
    }
    await _start();
  }

  /// 끝난 실행을 기억합니다(이 대화상자와 검수 화면에서 되돌릴 수 있게).
  void _remember(AutoLabelRunner runner) => ref.read(lastAutoLabelRunProvider.notifier).remember(runner.record);

  Future<void> _undo() async {
    setState(() => _undoing = true);
    final r = await undoLastAutoLabelRun(ref, widget.project.id);
    if (mounted) {
      setState(() {
        _undoing = false;
        _undone = r;
      });
    }
  }

  Future<void> _start() async {
    if (widget.localModel case final m?) return _startLocal(m);
    final settings = ref.read(autoLabelSettingsProvider.notifier);
    await settings.save(apiKey: _key.text, model: _model);
    final key = ref.read(autoLabelSettingsProvider).apiKey;
    if (key.isEmpty) return;

    final all = _targets(_scope);
    final ids = _limit == null ? all : all.take(_limit!).toList();
    final project = widget.project;
    setState(() => _busy = true);
    final ask = await _ask();
    if (!mounted) return;
    if (ask == null) return setState(() => _busy = false);
    final runner = AutoLabelRunner(
      project: project,
      loadFiles: _load,
      ask: ask,
      labels: ref.read(labelUseCasesProvider),
      markReview: ref.read(projectListProvider.notifier).setReviewMarks,
      source: autoLabelModelName(_model),
    );
    setState(() {
      _runner = runner;
      _progress = AutoLabelProgress(total: ids.length);
    });
    final result = await runner.run(
      ids,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    _remember(runner);
    if (result.saved > 0) {
      if (mounted) await ref.read(aiUsageProvider.notifier).record(AiUsageNotifier.claude, projectName: project.name, saved: result.saved);
      ref.invalidate(reviewLabelsProvider(project.id));
      ref.invalidate(projectSummaryProvider(project.id));
    }
    if (mounted) {
      setState(() {
        _progress = result;
        _finished = true;
      });
    }
  }

  Future<void> _startLocal(OpenModel m) async {
    final all = _targets(_scope);
    final ids = _limit == null ? all : all.take(_limit!).toList();
    final project = widget.project;
    // 묻는 함수를 만들 때 모델을 받고(진행은 모델 탭과 같은 상태로 보입니다), 예시가 있으면 기준점도 만듭니다.
    late AskLabel ask;
    final runner = AutoLabelRunner(
      project: project,
      loadFiles: _load,
      ask: (files) => ask(files),
      labels: ref.read(labelUseCasesProvider),
      markReview: ref.read(projectListProvider.notifier).setReviewMarks,
      source: m.name,
      concurrency: 1,
    );
    setState(() {
      _runner = runner;
      _progress = AutoLabelProgress(total: ids.length);
    });
    final prepared = await _ask();
    if (prepared == null) {
      if (mounted) {
        setState(() {
          _progress = AutoLabelProgress(total: ids.length, stopError: ref.read(localModelsProvider)[m.id]?.error ?? 'download failed');
          _finished = true;
        });
      }
      return;
    }
    ask = prepared;
    final result = await runner.run(
      ids,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
    _remember(runner);
    if (result.saved > 0) {
      if (mounted) await ref.read(aiUsageProvider.notifier).record(m.id, projectName: project.name, saved: result.saved);
      ref.invalidate(reviewLabelsProvider(project.id));
      ref.invalidate(projectSummaryProvider(project.id));
    }
    if (mounted) {
      setState(() {
        _progress = result;
        _finished = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final running = _runner != null && !_finished;
    return AppDialog(
      title: Row(
        children: [
          const Icon(LucideIcons.sparkles),
          const SizedBox(width: 8),
          Expanded(child: Text(widget.localModel == null ? context.l10n.ai_autoLabel : '${context.l10n.ai_autoLabel}, ${widget.localModel!.name}')),
          GuideButton(onPressed: () => showAiGuide(context)),
        ],
      ),
      content: SizedBox(width: 480, child: SingleChildScrollView(child: _runner == null ? _setup(context) : _status(context))),
      actions: [
        if (running)
          TextButton(onPressed: _runner!.cancelled ? null : () => setState(() => _runner!.cancel()), child: Text(context.l10n.ai_stop))
        else
          TextButton(onPressed: () => Navigator.pop(context), child: Text(_finished ? context.l10n.common_close : context.l10n.common_cancel)),
        if (_runner == null)
          FilledButton(
            key: const ValueKey('auto-label-start'),
            onPressed: !_busy && !_checking && _items != null && (widget.localModel != null || _key.text.trim().isNotEmpty) && _targets(_scope).isNotEmpty
                ? _onStart
                : null,
            child: Text(context.l10n.ai_start),
          ),
      ],
    );
  }

  Widget _setup(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final hasSavedKey = ref.watch(autoLabelSettingsProvider).hasKey;
    final unlabeled = _targets(_Scope.unlabeled).length, drafts = _targets(_Scope.aiDrafts).length, notApproved = _targets(_Scope.overwrite).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.localModel == null) ...[
          TextField(
            key: const ValueKey('auto-label-key'),
            controller: _key,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.ai_keyLabel,
              hintText: 'sk-ant-…',
              suffixIcon: IconButton(icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff), onPressed: () => setState(() => _obscure = !_obscure)),
            ),
          ),
          const SizedBox(height: 6),
          Text(l.ai_keyHelp, style: muted),
          if (hasSavedKey)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(LucideIcons.trash2, size: 18),
                label: Text(l.ai_forgetKey),
                onPressed: () async {
                  await ref.read(autoLabelSettingsProvider.notifier).forgetKey();
                  setState(() => _key.clear());
                },
              ),
            ),
          const SizedBox(height: 12),
          Text(l.ai_model, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            key: const Key('auto-label-model'),
            showSelectedIcon: false,
            segments: [for (final m in autoLabelModels) ButtonSegment(value: m, label: Text(autoLabelModelName(m).replaceFirst('Claude ', '')))],
            selected: {_model},
            onSelectionChanged: (v) {
              setState(() => _model = v.first);
              ref.read(autoLabelSettingsProvider.notifier).setModel(v.first);
            },
          ),
          const SizedBox(height: 6),
          Text(l.ai_modelHint, style: muted),
          const SizedBox(height: 12),
        ] else ...[
          Text(l.local_runsHere, key: const ValueKey('auto-label-local'), style: muted),
          const SizedBox(height: 12),
        ],
        if (_items != null && _examplesSupported) ...[_examplesSection(context), const SizedBox(height: 12)],
        if (_items == null || _busy)
          const LinearProgressIndicator()
        else if (notApproved == 0)
          Text(l.ai_nothing)
        else ...[
          RadioGroup<_Scope>(
            groupValue: _scope,
            onChanged: (v) => setState(() => _scope = v ?? _scope),
            child: Column(
              children: [
                RadioListTile(
                  key: const ValueKey('auto-label-scope-unlabeled'),
                  contentPadding: EdgeInsets.zero,
                  value: _Scope.unlabeled,
                  enabled: unlabeled > 0,
                  title: Text(l.ai_scopeUnlabeled(unlabeled)),
                ),
                RadioListTile(
                  key: const ValueKey('auto-label-scope-drafts'),
                  contentPadding: EdgeInsets.zero,
                  value: _Scope.aiDrafts,
                  enabled: drafts > 0,
                  title: Text(l.ai_scopeAiDrafts(drafts)),
                ),
                RadioListTile(
                  key: const ValueKey('auto-label-scope-all'),
                  contentPadding: EdgeInsets.zero,
                  value: _Scope.overwrite,
                  title: Text(l.ai_scopeAll(notApproved)),
                  subtitle: Text(l.ai_scopeAllHint, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(l.ai_limit, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            key: const Key('auto-label-limit'),
            showSelectedIcon: false,
            segments: [
              for (final n in const [10, 20, 50, 100]) ButtonSegment(value: n, label: Text('$n')),
              ButtonSegment(value: 0, label: Text(l.ai_limitAll)),
            ],
            selected: {_limit ?? 0},
            onSelectionChanged: (v) => setState(() => _limit = v.first == 0 ? null : v.first),
          ),
        ],
        const SizedBox(height: 8),
        if (widget.localModel == null) Text(l.ai_privacy, style: muted),
      ],
    );
  }

  Widget _examplesSection(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final local = widget.localModel != null;
    final String detail;
    if (_examples.isEmpty) {
      detail = l.ai_examplesNone;
    } else if (!_examplesEnough) {
      detail = l.ai_examplesNeedAll;
    } else {
      detail = !local
          ? l.ai_examplesOn(_examples.length)
          : _localDetect
          ? l.ai_examplesThreshold(_examples.length)
          : l.ai_examplesLocal(_examples.length);
    }
    final check = _check;
    return Container(
      key: const ValueKey('auto-label-examples'),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 10),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.graduationCap, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(l.ai_examplesTitle, style: theme.textTheme.titleSmall)),
              Switch(
                key: const ValueKey('auto-label-examples-switch'),
                value: _examplesEnough && _useExamples,
                onChanged: _examplesEnough && !_checking
                    ? (v) => setState(() {
                        _useExamples = v;
                        _check = null;
                      })
                    : null,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(detail, style: muted),
          ),
          if (_canCheck && (widget.localModel != null || _key.text.trim().isNotEmpty)) ...[
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('auto-label-check'),
                  icon: _checking
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(LucideIcons.listChecks, size: 18),
                  label: Text(_checking ? l.ai_checkRunning : l.ai_checkButton(_held.length)),
                  onPressed: _checking || _busy ? null : _runCheck,
                ),
                if (check != null)
                  Text(
                    [l.ai_checkResult(check.agreed, check.compared), if (check.failed > 0) l.ai_checkFailed(check.failed)].join(' '),
                    key: const ValueKey('auto-label-check-result'),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(l.ai_checkHint, style: muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final p = _progress!;
    final failed = p.failed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(value: p.total == 0 ? 1 : p.done / p.total),
        const SizedBox(height: 8),
        Text(l.ai_progress(p.done, p.total, p.saved), key: const ValueKey('auto-label-progress')),
        if (failed.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(l.ai_failedCount(failed.length), style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: 4),
          Text(
            [for (final (id, e) in failed.take(5)) '• ${_name(id)} — $e'].join('\n'),
            maxLines: 10,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        if (p.stopError case final e?) ...[const SizedBox(height: 8), Text(l.ai_stopped(e), style: TextStyle(color: theme.colorScheme.error))],
        if (_finished && p.saved > 0 && _undone == null) ...[
          const SizedBox(height: 8),
          Text(l.ai_finished(p.saved)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('auto-label-review-now'),
                icon: const Icon(LucideIcons.listChecks, size: 18),
                label: Text(l.ai_reviewNow),
                onPressed: _undoing ? null : () => Navigator.pop(context, true),
              ),
              TextButton.icon(
                key: const ValueKey('auto-label-undo'),
                icon: _undoing
                    ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(LucideIcons.undo2, size: 18),
                label: Text(l.ai_undo),
                onPressed: _undoing ? null : _undo,
              ),
            ],
          ),
        ],
        if (_undone case final u?) ...[const SizedBox(height: 8), Text(autoLabelUndoMessage(context, u), key: const ValueKey('auto-label-undone'))],
      ],
    );
  }

  String _name(String id) => _items?.where((i) => i.id == id).firstOrNull?.name ?? id;
}
