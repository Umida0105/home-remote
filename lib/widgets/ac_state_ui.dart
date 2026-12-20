import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/ac_state.dart';

extension AcModeUi on AcMode {
  String label(AppLocalizations l10n) => switch (this) {
    AcMode.cool => l10n.modeCool,
    AcMode.heat => l10n.modeHeat,
    AcMode.dry => l10n.modeDry,
    AcMode.fan => l10n.fan,
    AcMode.auto => l10n.auto,
  };

  IconData get icon => switch (this) {
    AcMode.cool => Icons.ac_unit,
    AcMode.heat => Icons.wb_sunny,
    AcMode.dry => Icons.water_drop,
    AcMode.fan => Icons.air,
    AcMode.auto => Icons.autorenew,
  };
}

extension AcFanSpeedUi on AcFanSpeed {
  String label(AppLocalizations l10n) => switch (this) {
    AcFanSpeed.auto => l10n.auto,
    AcFanSpeed.low => l10n.low,
    AcFanSpeed.medium => l10n.medium,
    AcFanSpeed.high => l10n.high,
  };
}
