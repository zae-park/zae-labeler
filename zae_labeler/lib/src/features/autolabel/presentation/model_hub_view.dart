// lib/src/features/autolabel/presentation/model_hub_view.dart
//
// 모델 탭: 라벨링을 도와주는 AI를 한곳에 모아 상태를 보여 주고 프로젝트에 바로 적용합니다.
// - Claude(내 API 키): 키 입력·기본 모델, "프로젝트에 적용" → 자동 라벨링 대화상자
// - PC 에이전트(MCP): 연결 상태, 연결 설정
// - 내 모델 예측 가져오기: 프로젝트를 골라 가져오기
// - 브라우저에서 도는 모델: 준비 중 안내
import 'package:zae_labeler/src/shared/ui/guide/overview_diagrams.dart' show showAiGuide;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../agent/agent.dart';
import '../../project/project.dart';
import '../../review/review.dart';
import '../application/ai_usage_provider.dart';
import '../application/auto_label_provider.dart';
import '../application/local_models_provider.dart';
import '../domain/open_models.dart';
import '../data/claude_labeler.dart';
import 'auto_label_dialog.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ModelHubView extends ConsumerWidget {
  final List<Project> projects;
  const ModelHubView({super.key, required this.projects});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final ai = ref.watch(autoLabelSettingsProvider);
    final agent = ref.watch(agentBridgeProvider).status;

    final claude = _ModelCard(
      key: const Key('hub-claude'),
      icon: LucideIcons.sparkles,
      color: const Color(0xFFD97757),
      title: l.hub_claudeTitle,
      desc: l.hub_claudeDesc,
      status: ai.hasKey ? _Status(l.hub_statusReady, true) : _Status(l.hub_statusNeedsKey, false),
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l.ai_model, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(width: 8),
              Flexible(
                child: MenuChip<String>(
                  key: const Key('hub-claude-model'),
                  value: ai.model,
                  items: {for (final m in autoLabelModels) m: autoLabelModelName(m)},
                  onChanged: (v) => ref.read(autoLabelSettingsProvider.notifier).setModel(v),
                ),
              ),
            ],
          ),
          ?_UsageLine.of(context, ref.watch(aiUsageProvider)[AiUsageNotifier.claude], key: const Key('hub-usage-claude')),
        ],
      ),
      actions: [
        OutlinedButton.icon(
          key: const Key('hub-claude-key'),
          onPressed: () => _editKey(context, ref),
          icon: const Icon(LucideIcons.keyRound, size: 18),
          label: Text(ai.hasKey ? l.hub_keyChange : l.hub_keySet),
        ),
        FilledButton.tonalIcon(
          key: const Key('hub-claude-apply'),
          onPressed: () async {
            final p = await _pickProject(context, projects.where(canAutoLabel).toList());
            if (p != null && context.mounted) await showAutoLabelDialog(context, p);
          },
          icon: const Icon(LucideIcons.play, size: 18),
          label: Text(l.hub_apply),
        ),
      ],
    );

    final agentCard = _ModelCard(
      key: const Key('hub-agent'),
      icon: LucideIcons.bot,
      color: const Color(0xFF059669),
      title: l.hub_agentTitle,
      desc: l.hub_agentDesc,
      status: switch (agent) {
        AgentBridgeStatus.connected => _Status(l.hub_statusReady, true),
        AgentBridgeStatus.unsupported => _Status(l.hub_statusUnsupported, false),
        _ => _Status(l.hub_statusOff, false),
      },
      actions: [
        if (agent != AgentBridgeStatus.unsupported)
          FilledButton.tonalIcon(
            key: const Key('hub-agent-open'),
            onPressed: () => showAgentConnectDialog(context),
            icon: const Icon(LucideIcons.link, size: 18),
            label: Text(l.hub_agentOpen),
          ),
      ],
    );

    final importCard = _ModelCard(
      key: const Key('hub-import'),
      icon: LucideIcons.inbox,
      color: const Color(0xFF0284C7),
      title: l.hub_importTitle,
      desc: l.hub_importDesc,
      extra: Text(l.predict_formats, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      actions: [
        FilledButton.tonalIcon(
          key: const Key('hub-import-open'),
          onPressed: () async {
            final p = await _pickProject(context, projects.where(canImportPredictions).toList());
            if (p != null && context.mounted) await importPredictions(context, ref, p);
          },
          icon: const Icon(LucideIcons.fileUp, size: 18),
          label: Text(l.hub_importPredictions),
        ),
      ],
    );

    final engineOk = ref.watch(localModelEngineProvider).supported;
    final cards = [claude, agentCard, importCard];
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 16.0;
        final inner = (box.maxWidth.clamp(0, 1100) - 32).toDouble();
        double width(int cols) => (inner - gap * (cols - 1)) / cols;
        final topCols = box.maxWidth >= 1100 ? 3 : (box.maxWidth >= 760 ? 2 : 1);
        final modelCols = box.maxWidth >= 760 ? 2 : 1;
        return SingleChildScrollView(
          key: const Key('model-hub'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1068),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(l.hub_intro, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                      const SizedBox(width: 8),
                      // AI 초벌이 어떻게 흘러가는지 그림으로
                      TextButton.icon(
                        key: const Key('hub-guide'),
                        onPressed: () => showAiGuide(context),
                        icon: const Icon(LucideIcons.route, size: 18),
                        label: Text(l.firstSteps_cycle),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(l.hub_connected, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [for (final c in cards) SizedBox(width: width(topCols), child: c)],
                  ),
                  const SizedBox(height: 32),
                  Text(l.local_title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    engineOk ? l.local_intro : [l.local_intro, l.local_webOnly, if (_desktopApp) l.local_desktopHint].join(' '),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  if (engineOk) ...[const SizedBox(height: 12), const _GpuSwitch()],
                  // 하는 일별로 묶고, 내 프로젝트에 쓸 수 있는 묶음을 먼저 보여 줍니다.
                  for (final (group, fits) in orderedOpenModelGroups(projects.map((p) => p.mode))) ...[
                    const SizedBox(height: 20),
                    _GroupHeader(group: group, fits: fits),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final m in openModels.where((m) => m.task.group == group))
                          SizedBox(
                            width: width(modelCols),
                            child: _OpenModelCard(model: m, enabled: engineOk, onApply: () => _applyLocal(context, m)),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _applyLocal(BuildContext context, OpenModel m) async {
    final p = await _pickProject(context, projects.where((p) => m.supports(p.mode)).toList());
    if (p != null && context.mounted) await showAutoLabelDialog(context, p, localModel: m);
  }

  Future<void> _editKey(BuildContext context, WidgetRef ref) async {
    final key = await showDialog<String>(context: context, builder: (_) => const _KeyDialog());
    if (key == null || key.isEmpty) return;
    await ref.read(autoLabelSettingsProvider.notifier).save(apiKey: key, model: ref.read(autoLabelSettingsProvider).model);
  }

  /// 적용할 프로젝트를 고릅니다. 고를 것이 없으면 안내만 합니다.
  Future<Project?> _pickProject(BuildContext context, List<Project> candidates) async {
    final l = context.l10n;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(projects.isEmpty ? l.hub_noProjects : l.hub_unsupportedMode)));
      return null;
    }
    return showDialog<Project>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.hub_pickProject),
        children: [
          for (final p in candidates)
            SimpleDialogOption(
              key: ValueKey('hub-pick-${p.id}'),
              onPressed: () => Navigator.pop(c, p),
              child: Row(
                children: [
                  ModeIconBox(mode: p.mode, size: 32),
                  const SizedBox(width: 12),
                  Expanded(child: Text(p.name, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 오픈 모델 묶음 머리말: 묶음 이름과 내 프로젝트 중 쓸 수 있는 수.
class _GroupHeader extends StatelessWidget {
  final OpenModelGroup group;
  final int fits;
  const _GroupHeader({required this.group, required this.fits});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final title = switch (group) {
      OpenModelGroup.classify => l.local_groupClassify,
      OpenModelGroup.box => l.local_groupBox,
      OpenModelGroup.region => l.local_groupRegion,
    };
    // 좁으면 설명이 제목 아래로 내려갑니다.
    return Wrap(
      key: ValueKey('local-group-${group.name}'),
      spacing: 10,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(
          fits > 0 ? l.local_groupFits(fits) : l.local_groupNoFit,
          style: theme.textTheme.bodySmall?.copyWith(color: fits > 0 ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// "최근 적용: 프로젝트 · 제안 n개 · 언제" 한 줄(기록이 없으면 그리지 않음).
class _UsageLine extends StatelessWidget {
  final AiUsage usage;
  const _UsageLine({super.key, required this.usage});

  static Widget? of(BuildContext context, AiUsage? usage, {Key? key}) => usage == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: _UsageLine(key: key, usage: usage),
        );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(LucideIcons.history, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            l.hub_lastUse(usage.projectName, usage.saved, relativeTime(l, usage.at)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

class _Status {
  final String text;
  final bool ok;
  const _Status(this.text, this.ok);
}

class _ModelCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String desc;
  final _Status? status;

  /// 제목 옆 작은 표시(예: 추천)
  final String? badge;
  final Widget? extra;
  final List<Widget> actions;
  final bool muted;
  const _ModelCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.desc,
    this.status,
    this.badge,
    this.extra,
    this.actions = const [],
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? Color.lerp(color, Colors.white, 0.35)! : color;
    final s = status;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: muted ? cs.surfaceContainerLow : cs.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: cs.outlineVariant),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent, accent, Colors.transparent, Colors.transparent],
          stops: const [0, 0.012, 0.012, 1],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    if (badge case final b?) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: dark ? 0.25 : 0.12),
                          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                        ),
                        child: Text(
                          b,
                          style: theme.textTheme.labelSmall?.copyWith(color: accent, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (s != null) _StatusPill(status: s),
            ],
          ),
          const SizedBox(height: 12),
          Text(desc, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          if (extra != null) ...[const SizedBox(height: 12), extra!],
          if (actions.isNotEmpty) ...[const SizedBox(height: 16), Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions)],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final _Status status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = status.ok ? const Color(0xFF16A34A) : cs.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: status.ok ? color.withValues(alpha: 0.12) : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.ok ? LucideIcons.circleCheck : LucideIcons.circle, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// API 키 입력(저장하면 이 기기에만 보관).
class _KeyDialog extends StatefulWidget {
  const _KeyDialog();

  @override
  State<_KeyDialog> createState() => _KeyDialogState();
}

class _KeyDialogState extends State<_KeyDialog> {
  final _ctl = TextEditingController();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    return AppDialog(
      iconData: LucideIcons.keyRound,
      tone: DialogTone.primary,
      title: Text(l.ai_keyLabel),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('hub-key-field'),
                controller: _ctl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                autofocus: true,
                decoration: InputDecoration(labelText: l.ai_keyLabel, hintText: 'sk-ant-…'),
                onSubmitted: (v) => Navigator.pop(context, v.trim()),
              ),
              const SizedBox(height: 8),
              Text(l.ai_keyHelp, style: small),
              const SizedBox(height: 4),
              Text(l.ai_privacy, style: small),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton(key: const Key('hub-key-save'), onPressed: () => Navigator.pop(context, _ctl.text.trim()), child: Text(l.common_ok)),
      ],
    );
  }
}

/// 오픈 모델 하나: 하는 일·라이선스·크기, 받기·지우기·프로젝트에 적용.
/// 받기 전 어림: 이 기기에서 쓸 만한지와 이유.
class _FitLine extends StatelessWidget {
  final String modelId;
  final LocalCheck check;
  const _FitLine({required this.modelId, required this.check});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    // 아이콘·색이 정도를 말하고, 글은 이유만 짧게 씁니다.
    final (icon, color, label) = switch (check.fit) {
      LocalFit.ok => (LucideIcons.circleCheck, const Color(0xFF15803D), l.local_fitOk),
      LocalFit.caution => (LucideIcons.info, const Color(0xFFB45309), null),
      LocalFit.hard => (LucideIcons.ban, theme.colorScheme.error, l.local_fitHard),
    };
    final why = [
      for (final r in check.reasons)
        switch (r) {
          LocalCheckReason.noSpace => l.local_whyNoSpace,
          LocalCheckReason.lowSpace => l.local_whyLowSpace,
          LocalCheckReason.lowMemory => l.local_whyLowMemory,
          LocalCheckReason.heavyForPhone => l.local_whyPhone,
          LocalCheckReason.slowOnCpu => l.local_whySlowCpu,
        },
    ];
    // 받기 전 어림이라는 것을 알 수 있게 길게 누르거나 올리면 설명을 보여 줍니다.
    return Tooltip(
      message: l.local_fitNote,
      child: Row(
        key: ValueKey('local-fit-$modelId-${check.fit.name}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text([?label, ...why].join(', '), style: theme.textTheme.bodySmall?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// WebGPU(그래픽카드) 켜기. 지원하지 않는 브라우저면 꺼진 채로 이유를 보여 줍니다.
class _GpuSwitch extends ConsumerWidget {
  const _GpuSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final gpu = ref.watch(localGpuProvider);
    final device = ref.watch(localDeviceProvider).value;
    final mobile = ref.watch(localIsMobileProvider);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    // 이 기기: 그래픽카드 · 메모리 · 남은 저장 공간(아는 것만)
    final facts = [
      if (device?.gpuName case final g?) l.local_deviceGpu(g),
      if (device?.memoryGb case final m?) l.local_deviceMemory(m >= 8 ? '8+' : m.toStringAsFixed(m % 1 == 0 ? 0 : 1)),
      if (device?.freeMb case final f?) l.local_deviceFree(f >= 1024 ? '${(f / 1024).toStringAsFixed(1)}GB' : '${f}MB'),
    ];
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const Key('local-gpu'),
            secondary: Icon(LucideIcons.cpu, color: gpu.active ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant),
            title: Text(l.local_gpuTitle, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurface)),
            subtitle: Text([gpu.available ? l.local_gpuDesc : l.local_gpuUnavailable, if (gpu.available && mobile) l.local_gpuPhone].join(' ')),
            value: gpu.active,
            onChanged: gpu.available ? (v) => ref.read(localGpuProvider.notifier).setOn(v) : null,
          ),
          if (facts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              // 항목 안에서는 줄을 바꾸지 않고, 항목 사이에서만 바꿉니다.
              child: Text('${l.local_deviceTitle} ${facts.map((f) => f.replaceAll(' ', '\u00A0')).join(', ')}', key: const Key('local-device'), style: muted),
            ),
        ],
      ),
    );
  }
}

class _OpenModelCard extends ConsumerWidget {
  final OpenModel model;
  final bool enabled;
  final VoidCallback onApply;
  const _OpenModelCard({required this.model, required this.enabled, required this.onApply});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final st = ref.watch(localModelsProvider)[model.id] ?? const LocalModelState(LocalModelStatus.none);
    final notifier = ref.read(localModelsProvider.notifier);
    final (icon, color, task, desc) = switch (model.task) {
      OpenModelTask.zeroShotClassify => (LucideIcons.tag, const Color(0xFF6366F1), l.local_taskClassify, l.local_descClassify),
      OpenModelTask.zeroShotDetect => (LucideIcons.focus, const Color(0xFF0284C7), l.local_taskDetect, l.local_descDetect),
      OpenModelTask.cocoDetect => (LucideIcons.scan, const Color(0xFF0D9488), l.local_taskCoco, l.local_descCoco),
      OpenModelTask.pointSegment => (LucideIcons.pointer, const Color(0xFFDB2777), l.local_taskSegment, l.local_descSegment),
    };
    final mb = (st.total / (1024 * 1024)).round();
    // GPU용 원본 파일은 CPU용(8비트)보다 약 4배 큽니다.
    final approx = ref.watch(localGpuProvider).active ? model.approxMb * 4 : model.approxMb;
    // 줄이 바뀌어도 "약"과 숫자·단위가 떨어지지 않게 붙여 둡니다.
    final size = (st.status == LocalModelStatus.ready && mb > 0 ? l.local_size(mb) : l.local_sizeApprox(approx)).replaceAll(' ', '\u00A0');
    final status = switch (st.status) {
      LocalModelStatus.ready => _Status(l.local_ready, true),
      LocalModelStatus.downloading => _Status(l.local_downloading(((st.progress ?? 0) * 100).round()), false),
      LocalModelStatus.error => _Status(l.local_failed, false),
      LocalModelStatus.none => null,
    };
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final busy = st.status == LocalModelStatus.downloading;
    final ready = st.status == LocalModelStatus.ready;
    final device = ref.watch(localDeviceProvider).value;
    final check = enabled && device != null ? checkOpenModel(model, device, gpu: ref.watch(localGpuProvider).active, downloaded: ready) : null;
    final test = ref.watch(localSelfTestProvider)[model.id];
    return _ModelCard(
      key: ValueKey('local-${model.id}'),
      icon: icon,
      color: color,
      title: model.name,
      desc: desc,
      status: status,
      badge: model.recommended ? l.local_recommended : null,
      muted: !enabled,
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$task, ${model.origin}, ${model.license}, $size', style: muted),
          ?_UsageLine.of(context, ref.watch(aiUsageProvider)[model.id], key: ValueKey('local-usage-${model.id}')),
          if (check != null) ...[const SizedBox(height: 8), _FitLine(modelId: model.id, check: check)],
          if (test case LocalTestState(:final running, :final result)) ...[
            const SizedBox(height: 6),
            if (running)
              Text(l.local_testRunning, key: ValueKey('local-test-result-${model.id}'), style: muted)
            else if (result != null)
              Text(
                result.ok
                    ? l.local_testOk((result.ms / 1000).toStringAsFixed(1), result.device == 'webgpu' ? 'GPU' : 'CPU')
                    : l.local_testFailed(result.error ?? ''),
                key: ValueKey('local-test-result-${model.id}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: muted?.copyWith(color: result.ok ? const Color(0xFF15803D) : theme.colorScheme.error),
              ),
          ],
          if (busy) ...[const SizedBox(height: 8), LinearProgressIndicator(value: st.progress)],
          if (st.status == LocalModelStatus.error && st.error != null) ...[
            const SizedBox(height: 6),
            Text(
              st.error!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: muted?.copyWith(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        if (ready)
          TextButton.icon(
            key: ValueKey('local-test-${model.id}'),
            onPressed: enabled && test?.running != true ? () => ref.read(localSelfTestProvider.notifier).run(model) : null,
            icon: const Icon(LucideIcons.gauge, size: 18),
            label: Text(l.local_test),
          ),
        if (ready)
          TextButton.icon(
            key: ValueKey('local-remove-${model.id}'),
            onPressed: () => notifier.remove(model),
            icon: const Icon(LucideIcons.trash2, size: 18),
            label: Text(l.local_remove),
          )
        else
          OutlinedButton.icon(
            key: ValueKey('local-download-${model.id}'),
            onPressed: enabled && !busy ? () => notifier.download(model) : null,
            icon: const Icon(LucideIcons.download, size: 18),
            label: Text(l.local_download),
          ),
        if (model.task.batch)
          FilledButton.tonalIcon(
            key: ValueKey('local-apply-${model.id}'),
            onPressed: enabled && !busy ? onApply : null,
            icon: const Icon(LucideIcons.play, size: 18),
            label: Text(l.hub_apply),
          ),
      ],
    );
  }
}

/// 데스크톱 앱(Windows·macOS·Linux): 오픈 모델은 같은 PC의 브라우저에서 돌리고 결과를 동기화·Drive로 가져옵니다.
bool get _desktopApp =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.linux);
