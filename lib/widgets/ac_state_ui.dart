import 'package:material_ui/material_ui.dart';

import '../models/ac_state.dart';

extension AcModeUi on AcMode {
  String get label => switch (this) {
    AcMode.cool => 'Soğutma',
    AcMode.heat => 'Isıtma',
    AcMode.dry => 'Nem Alma',
    AcMode.fan => 'Fan',
    AcMode.auto => 'Otomatik',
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
  String get label => switch (this) {
    AcFanSpeed.auto => 'Otomatik',
    AcFanSpeed.low => 'Düşük',
    AcFanSpeed.medium => 'Orta',
    AcFanSpeed.high => 'Yüksek',
  };
}
