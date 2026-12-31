// lib/src/features/autolabel/presentation/auto_label_dialog.dart
//
// 검수 화면의 "AI 자동 라벨링": 키·모델 설정 → 범위 고르기 → 진행(멈출 수 있음) → 결과.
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
import '../domain/open_models.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

/// 이 프로젝트에 AI 자동 라벨링을 쓸 수 있는지(라벨링 종류에 따라).
bool canAutoLabel(Project project) => autoLabelSupportsMode(project.mode);

/// AI 자동 라벨링 대화상자를 엽니다.
/// [localModel]을 주면 API 키 대신 이 기기에서 오픈 모델로 라벨링합니다.
Future<void> showAutoLabelDialog(BuildContext context, Project project, {OpenModel? localModel}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => AutoLabelDialog(project: project, localModel: localModel),
);

class AutoLabelButton extends ConsumerWidget {
  final Project project;
  const AutoLabelButton({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canAutoLabel(project)) return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey('auto-label'),
      icon: const Icon(Icons.auto_awesome_outlined),
      tooltip: context.l10n.ai_autoLabel,
      onPressed: () => showAutoLabelDialog(context, project),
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

enum _Scope { unlabeled, notApproved }

class _AutoLabelDialogState extends ConsumerState<AutoLabelDialog> {
  late final TextEditingController _key;
  late String _model;
  _Scope _scope = _Scope.unlabeled;
  int? _limit = 20; // null = 전체
  bool _obscure = true;

  List<ReviewItem>? _items;
  AutoLabelRunner? _runner;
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
    setState(() => _items = computeProjectStats(widget.project, labels).items);
  }

  @override
  void dispose() {
    _runner?.cancel();
    _key.dispose();
    super.dispose();
  }

  List<String> _targets(_Scope scope) => [
    for (final i in _items ?? const <ReviewItem>[])
      if (widget.project.review[i.id]?.status != ReviewStatus.approved && (scope == _Scope.notApproved || i.status == LabelStatus.incomplete)) i.id,
  ];

  Future<void> _start() async {
    if (widget.localModel case final m?) return _startLocal(m);
    final settings = ref.read(autoLabelSettingsProvider.notifier);
    await settings.save(apiKey: _key.text, model: _model);
    final key = ref.read(autoLabelSettingsProvider).apiKey;
    if (key.isEmpty) return;

    final all = _targets(_scope);
    final ids = _limit == null ? all : all.take(_limit!).toList();
    final project = widget.project;
    final labeler = ClaudeLabeler(client: ref.read(autoLabelHttpClientProvider), apiKey: key, model: _model);
    final load = ref.read(autoLabelFileLoaderProvider);
    final runner = AutoLabelRunner(
      project: project,
      loadFiles: (id) => load(project, id),
      ask: (files) => labeler.label(project, files),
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
    final load = ref.read(autoLabelFileLoaderProvider);
    final runner = AutoLabelRunner(
      project: project,
      loadFiles: (id) => load(project, id),
      ask: localModelAsk(ref.read(localModelEngineProvider), m, project),
      labels: ref.read(labelUseCasesProvider),
      markReview: ref.read(projectListProvider.notifier).setReviewMarks,
      source: m.name,
      concurrency: 1,
    );
    setState(() {
      _runner = runner;
      _progress = AutoLabelProgress(total: ids.length);
    });
    // 아직 받지 않았으면 먼저 받습니다(진행은 모델 탭과 같은 상태로 보입니다).
    if (!await ref.read(localModelsProvider.notifier).download(m)) {
      if (mounted) {
        setState(() {
          _progress = AutoLabelProgress(total: ids.length, stopError: ref.read(localModelsProvider)[m.id]?.error ?? 'download failed');
          _finished = true;
        });
      }
      return;
    }
    final result = await runner.run(
      ids,
      onProgress: (p) {
        if (mounted) setState(() => _progress = p);
      },
    );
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
          const Icon(Icons.auto_awesome_outlined),
          const SizedBox(width: 8),
          Expanded(child: Text(widget.localModel == null ? context.l10n.ai_autoLabel : '${context.l10n.ai_autoLabel} · ${widget.localModel!.name}')),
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
            onPressed: _items != null && (widget.localModel != null || _key.text.trim().isNotEmpty) && _targets(_scope).isNotEmpty ? _start : null,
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
    final unlabeled = _targets(_Scope.unlabeled).length, notApproved = _targets(_Scope.notApproved).length;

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
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(l.ai_keyHelp, style: muted),
          if (hasSavedKey)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.key_off_outlined, size: 18),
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
        if (_items == null)
          const LinearProgressIndicator()
        else if (notApproved == 0)
          Text(l.ai_nothing)
        else ...[
          RadioGroup<_Scope>(
            groupValue: _scope,
            onChanged: (v) => setState(() => _scope = v ?? _scope),
            child: Column(
              children: [
                RadioListTile(contentPadding: EdgeInsets.zero, value: _Scope.unlabeled, enabled: unlabeled > 0, title: Text(l.ai_scopeUnlabeled(unlabeled))),
                RadioListTile(contentPadding: EdgeInsets.zero, value: _Scope.notApproved, title: Text(l.ai_scopeAll(notApproved))),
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
        if (_finished && p.saved > 0) ...[const SizedBox(height: 8), Text(l.ai_finished(p.saved))],
      ],
    );
  }

  String _name(String id) => _items?.where((i) => i.id == id).firstOrNull?.name ?? id;
}
