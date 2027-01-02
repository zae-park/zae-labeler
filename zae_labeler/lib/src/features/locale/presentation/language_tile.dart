// lib/src/features/locale/presentation/language_tile.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/ui/i18n.dart';
import '../../../shared/ui/widgets/country_flag.dart';
import '../application/locale_provider.dart';
import '../domain/app_language.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 설정의 언어 줄: 지금 언어(국기·국가 코드·이름)를 보여 주고, 누르면 목록에서 고릅니다.
class LanguageTile extends ConsumerWidget {
  const LanguageTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final current = appLanguageOf(ref.watch(localeProvider).languageCode);
    return ListTile(
      key: const Key('language-tile'),
      leading: const Icon(LucideIcons.languages),
      title: Text(l.settings_language),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CountryFlag(current.countryCode),
          const SizedBox(width: 8),
          Text(current.nativeName),
          const SizedBox(width: 6),
          _CodeBadge(current.countryCode),
          const SizedBox(width: 2),
          const Icon(LucideIcons.chevronRight),
        ],
      ),
      onTap: () => showLanguagePicker(context, ref),
    );
  }
}

/// 언어 목록 창. 고르면 바로 바뀌고 닫힙니다.
Future<void> showLanguagePicker(BuildContext context, WidgetRef ref) => showDialog<void>(
  context: context,
  builder: (ctx) {
    final selected = ref.read(localeProvider).languageCode;
    return SimpleDialog(
      key: const Key('language-picker'),
      title: Text(ctx.l10n.appbar_language),
      children: [
        for (final lang in appLanguages)
          ListTile(
            key: Key('language-${lang.code}'),
            leading: CountryFlag(lang.countryCode, width: 30),
            title: Text(lang.nativeName),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CodeBadge(lang.countryCode),
                SizedBox(width: 32, child: lang.code == selected ? Icon(LucideIcons.check, color: Theme.of(ctx).colorScheme.primary) : null),
              ],
            ),
            selected: lang.code == selected,
            onTap: () {
              Navigator.of(ctx).pop();
              ref.read(localeProvider.notifier).changeLocale(lang.code);
            },
          ),
      ],
    );
  },
);

class _CodeBadge extends StatelessWidget {
  final String code;
  const _CodeBadge(this.code);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(4)),
      child: Text(
        code,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600, letterSpacing: 0.5),
      ),
    );
  }
}
