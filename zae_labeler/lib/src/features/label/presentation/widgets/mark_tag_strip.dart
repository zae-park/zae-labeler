// lib/src/features/label/presentation/widgets/mark_tag_strip.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/core/models/label/mark_tags.dart';

/// 고른 표시(상자·다각형·구간)의 태그를 켜고 끄는 칩 줄.
/// 프로젝트에 태그가 없으면 아무것도 그리지 않습니다. 고른 표시가 없으면 칩을 끄고 안내합니다.
class MarkTagStrip extends StatelessWidget {
  final MarkTagging vm;
  final bool wide;

  const MarkTagStrip({super.key, required this.vm, required this.wide});

  @override
  Widget build(BuildContext context) {
    final vocab = vm.tagVocabulary;
    if (vocab.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    final on = vm.selectedMarkTags;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(on == null ? l.tags_selectMark : l.tags_title, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: wide ? WrapAlignment.start : WrapAlignment.center,
            children: [
              for (final t in vocab)
                FilterChip(
                  key: ValueKey('mark-tag-$t'),
                  label: Text(t),
                  selected: on?.contains(t) ?? false,
                  onSelected: on == null ? null : (_) => vm.toggleSelectedTag(t),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
