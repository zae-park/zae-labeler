import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../core/models/label/label_model.dart';

/// 라벨링 모드 선택 드롭다운.
class LabelingModeSelector extends StatelessWidget {
  final LabelingMode selectedMode;
  final Function(LabelingMode) onModeChanged;

  const LabelingModeSelector.dropdown({super.key, required this.selectedMode, required this.onModeChanged});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return DropdownButtonFormField<LabelingMode>(
      // initialValue가 바뀌면 DropdownButtonFormField가 표시 값을 다시 맞춥니다(didUpdateWidget).
      initialValue: selectedMode,
      decoration: InputDecoration(labelText: l.configPage_labeling_mode),
      items: [for (final mode in LabelingMode.values) DropdownMenuItem<LabelingMode>(value: mode, child: Text(mode.label(l)))],
      onChanged: (LabelingMode? newMode) => newMode != null ? onModeChanged(newMode) : null,
    );
  }
}
