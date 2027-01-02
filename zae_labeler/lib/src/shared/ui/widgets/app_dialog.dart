// lib/src/shared/ui/widgets/app_dialog.dart
//
// 앱 공용 대화상자. AlertDialog 자리에 그대로 바꿔 넣을 수 있게 같은 이름의 인자(title·content·actions·icon)를 받습니다.
// - 넓은 화면: 가운데 둥근 창
// - 좁은 화면(휴대폰): 아래에 붙은 시트 모양(손잡이 + 위쪽만 둥글게), 버튼은 엄지가 닿는 아래쪽
// - 머리: 색 원 안의 아이콘 + 제목 + 보조 설명
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// 대화상자 머리의 아이콘 색 묶음.
enum DialogTone { primary, danger, success, caution, neutral }

/// 휴대폰에서 시트 모양으로 바꾸는 폭
const double kSheetBreakpoint = 600;

class AppDialog extends StatelessWidget {
  final Widget? title;

  /// 제목 아래 한 줄 설명(어느 항목인지 등)
  final Widget? subtitle;

  /// 머리 왼쪽 아이콘. [IconData] 대신 위젯을 받으면 그대로 씁니다.
  final IconData? iconData;
  final Widget? icon;
  final DialogTone tone;
  final Widget? content;
  final List<Widget>? actions;

  /// 넓은 화면의 바깥 여백(AlertDialog와 같은 뜻)
  final EdgeInsets? insetPadding;

  /// 넓은 화면에서의 최대 폭(내용이 정한 폭이 우선, 이보다 넓어지지는 않음)
  final double maxWidth;

  const AppDialog({
    super.key,
    this.title,
    this.subtitle,
    this.iconData,
    this.icon,
    this.tone = DialogTone.primary,
    this.content,
    this.actions,
    this.insetPadding,
    this.maxWidth = 760,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final sheet = MediaQuery.sizeOf(context).width < kSheetBreakpoint;
    final (bg, fg) = toneColors(context, tone);

    final Widget? lead =
        icon ??
        (iconData == null
            ? null
            : Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(iconData, size: 20, color: fg),
              ));

    final header = (title == null && lead == null)
        ? null
        : Row(
            children: [
              if (lead != null) ...[lead, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      DefaultTextStyle.merge(
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        child: title!,
                      ),
                    if (subtitle != null)
                      DefaultTextStyle.merge(
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: subtitle!,
                      ),
                  ],
                ),
              ),
            ],
          );

    final body = Padding(
      padding: EdgeInsets.fromLTRB(24, sheet ? 8 : 22, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sheet)
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: cs.outline.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
              ),
            ),
          ?header,
          if (header != null && content != null) const SizedBox(height: 16),
          if (content != null)
            Flexible(
              child: DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                child: content!,
              ),
            ),
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(height: 20),
            OverflowBar(alignment: MainAxisAlignment.end, spacing: 8, overflowSpacing: 8, overflowAlignment: OverflowBarAlignment.end, children: actions!),
          ],
        ],
      ),
    );

    if (sheet) {
      return Dialog(
        alignment: Alignment.bottomCenter,
        insetPadding: const EdgeInsets.only(top: 48),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl))),
        child: SafeArea(
          top: false,
          child: SizedBox(width: double.infinity, child: body),
        ),
      );
    }
    return Dialog(
      insetPadding: insetPadding ?? const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: IntrinsicWidth(stepWidth: 56, child: body),
      ),
    );
  }
}

/// 아이콘 원의 (바탕색, 아이콘색)
(Color, Color) toneColors(BuildContext context, DialogTone tone) {
  final cs = Theme.of(context).colorScheme;
  final t = AppTones.of(context);
  return switch (tone) {
    DialogTone.primary => (cs.primaryContainer, cs.onPrimaryContainer),
    DialogTone.danger => (cs.errorContainer, cs.onErrorContainer),
    DialogTone.success => (t.successContainer, t.onSuccessContainer),
    DialogTone.caution => (t.cautionContainer, t.onCautionContainer),
    DialogTone.neutral => (cs.surfaceContainerHighest, cs.onSurfaceVariant),
  };
}
