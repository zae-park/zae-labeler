// lib/src/features/label/presentation/widgets/viewers/text_viewer.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 텍스트 파일 보기(.txt, .md): 읽기 좋은 폭으로 스크롤, 글자를 고를 수 있음.
class TextDataViewer extends StatelessWidget {
  final String text;
  const TextDataViewer({super.key, required this.text});

  @override
  Widget build(BuildContext context) => TextPage(child: SelectableText(text, style: textPageStyle(context)));
}

/// 본문 글꼴(줄 간격 넉넉하게).
TextStyle? textPageStyle(BuildContext context) => Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.7);

/// 가운데 정렬된 읽기 폭(최대 820) 종이 모양 틀.
class TextPage extends StatelessWidget {
  final Widget child;
  const TextPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}
