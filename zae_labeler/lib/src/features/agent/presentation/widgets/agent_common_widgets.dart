// lib/src/features/agent/presentation/widgets/agent_common_widgets.dart
//
// 연결 화면 공용 조각: 구역 제목, 복사 상자, 접히는 구역, Node.js 안내, 링크 열기.
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AgentSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const AgentSectionTitle(this.title, {super.key, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class AgentCopyBox extends StatelessWidget {
  final String text;
  const AgentCopyBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(text, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
          ),
          IconButton(
            tooltip: l.agent_copy,
            icon: const Icon(LucideIcons.copy, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.agent_copied)));
            },
          ),
        ],
      ),
    );
  }
}

/// 접히는 구역(구분선 없음)
class AgentExpander extends StatelessWidget {
  final String id;
  final String title;
  final String subtitle;
  final List<Widget> children;
  const AgentExpander({super.key, required this.id, required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: ValueKey(id),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        children: children,
      ),
    );
  }
}

/// "Cursor·VS Code·터미널은 Node.js가 필요해요" 한 줄
class AgentNodeNote extends StatelessWidget {
  const AgentNodeNote({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(LucideIcons.info, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(context.l10n.agent_nodeHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
        TextButton(onPressed: () => openAgentLink('https://nodejs.org/'), child: const Text('Node.js')),
      ],
    );
  }
}

/// 새 창으로 링크 열기
Future<void> openAgentLink(String url) => _launch(Uri.parse(url), '_blank');

/// 앱 딥링크는 같은 창에서 엽니다(브라우저가 "앱 열기"를 묻습니다).
Future<void> openAgentAppLink(Uri uri) => _launch(uri, '_self');

/// 앱이 없어 열지 못해도 화면은 그대로 둡니다.
Future<void> _launch(Uri uri, String window) async {
  try {
    await launchUrl(uri, webOnlyWindowName: window);
  } catch (e) {
    debugPrint('⚠️ open $uri failed: $e');
  }
}
