// 📁 lib/common/i18n.dart
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

extension L10nExt on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
