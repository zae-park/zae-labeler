// lib/src/features/autolabel/presentation/model_hub_view.dart
//
// 모델 탭: 라벨링을 도와주는 AI를 한곳에 모아 상태를 보여 주고 프로젝트에 바로 적용합니다.
// - Claude(내 API 키): 키 입력·기본 모델, "프로젝트에 적용" → 자동 라벨링 대화상자
// - PC 에이전트(MCP): 연결 상태, 연결 설정
// - 내 모델 예측 가져오기: 프로젝트를 골라 가져오기
// - 브라우저에서 도는 모델: 준비 중 안내
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../agent/agent.dart';
import '../../project/project.dart';
import '../../review/review.dart';
import '../application/auto_label_provider.dart';
import '../data/claude_labeler.dart';
import 'auto_label_dialog.dart';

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
      icon: Icons.auto_awesome_rounded,
      color: const Color(0xFFD97757),
      title: l.hub_claudeTitle,
      desc: l.hub_claudeDesc,
      status: ai.hasKey ? _Status(l.hub_statusReady, true) : _Status(l.hub_statusNeedsKey, false),
      extra: Row(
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
      actions: [
        OutlinedButton.icon(
          key: const Key('hub-claude-key'),
          onPressed: () => _editKey(context, ref),
          icon: const Icon(Icons.key_outlined, size: 18),
          label: Text(ai.hasKey ? l.hub_keyChange : l.hub_keySet),
        ),
        FilledButton.tonalIcon(
          key: const Key('hub-claude-apply'),
          onPressed: () async {
            final p = await _pickProject(context, projects.where(canAutoLabel).toList());
            if (p != null && context.mounted) await showAutoLabelDialog(context, p);
          },
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: Text(l.hub_apply),
        ),
      ],
    );

    final agentCard = _ModelCard(
      key: const Key('hub-agent'),
      icon: Icons.smart_toy_outlined,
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
            icon: const Icon(Icons.link_rounded, size: 18),
            label: Text(l.hub_agentOpen),
          ),
      ],
    );

    final importCard = _ModelCard(
      key: const Key('hub-import'),
      icon: Icons.move_to_inbox_outlined,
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
          icon: const Icon(Icons.upload_file_rounded, size: 18),
          label: Text(l.hub_importPredictions),
        ),
      ],
    );

    final browserCard = _ModelCard(
      key: const Key('hub-browser'),
      icon: Icons.memory_rounded,
      color: const Color(0xFF6366F1),
      title: l.hub_browserTitle,
      desc: l.hub_browserDesc,
      status: _Status(l.hub_soon, false),
      muted: true,
      extra: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final t in [l.hub_browserClassify, l.hub_browserDetect, l.hub_browserSegment])
            Chip(label: Text(t), visualDensity: VisualDensity.compact, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
        ],
      ),
    );

    final cards = [claude, agentCard, importCard, browserCard];
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 900 ? 2 : 1;
        const gap = 16.0;
        final inner = (box.maxWidth.clamp(0, 1100) - 32).toDouble();
        final w = (inner - gap * (cols - 1)) / cols;
        return SingleChildScrollView(
          key: const Key('model-hub'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1068),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l.hub_intro, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [for (final c in cards) SizedBox(width: w, child: c)],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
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
                child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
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
          Icon(status.ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 14, color: color),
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
    return AlertDialog(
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
