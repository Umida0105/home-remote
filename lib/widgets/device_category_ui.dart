import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/device_category.dart';

extension DeviceCategoryUi on DeviceCategory {
  String label(AppLocalizations l10n) => switch (this) {
    DeviceCategory.tv => l10n.deviceTv,
    DeviceCategory.ac => l10n.deviceAc,
    DeviceCategory.audio => l10n.deviceAudio,
    DeviceCategory.projector => l10n.deviceProjector,
    DeviceCategory.fan => l10n.deviceFan,
    DeviceCategory.led => l10n.deviceLight,
  };

  IconData get icon => switch (this) {
    DeviceCategory.tv => Icons.tv,
    DeviceCategory.ac => Icons.ac_unit,
    DeviceCategory.audio => Icons.speaker,
    DeviceCategory.projector => Icons.slideshow,
    DeviceCategory.fan => Icons.wind_power,
    DeviceCategory.led => Icons.lightbulb,
  };

  String searchHint(AppLocalizations l10n) => switch (this) {
    DeviceCategory.tv => l10n.searchTv('Samsung, LG, Sony'),
    DeviceCategory.ac => l10n.searchAc('LG, Vestel, Daikin'),
    DeviceCategory.audio => l10n.searchAudio('JBL, Sony, Yamaha'),
    DeviceCategory.projector => l10n.searchProjector('Epson, Sony, Canon'),
    DeviceCategory.fan => l10n.searchFan('Dyson, Rowenta, Vornado'),
    DeviceCategory.led => l10n.searchLight('Livarno, Noma, Arlec'),
  };
}
