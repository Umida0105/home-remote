import 'package:material_ui/material_ui.dart';

import '../models/device_category.dart';

extension DeviceCategoryUi on DeviceCategory {
  String get label => switch (this) {
    DeviceCategory.tv => 'Televizyon',
    DeviceCategory.ac => 'Klima',
    DeviceCategory.audio => 'Ses Sistemi',
    DeviceCategory.projector => 'Projektör',
    DeviceCategory.fan => 'Vantilatör',
    DeviceCategory.led => 'LED Aydınlatma',
  };

  IconData get icon => switch (this) {
    DeviceCategory.tv => Icons.tv,
    DeviceCategory.ac => Icons.ac_unit,
    DeviceCategory.audio => Icons.speaker,
    DeviceCategory.projector => Icons.slideshow,
    DeviceCategory.fan => Icons.wind_power,
    DeviceCategory.led => Icons.lightbulb,
  };

  String get searchHint => switch (this) {
    DeviceCategory.tv =>
      'Televizyonunuzun markası nedir? Örn: Samsung, LG, Sony...',
    DeviceCategory.ac => 'Klimanızın markası nedir? Örn: LG, Vestel, Daikin...',
    DeviceCategory.audio =>
      'Ses sisteminizin markası nedir? Örn: JBL, Sony, Yamaha...',
    DeviceCategory.projector =>
      'Projektörünüzün markası nedir? Örn: Epson, Sony, Canon...',
    DeviceCategory.fan =>
      'Vantilatörünüzün markası nedir? Örn: Dyson, Rowenta, Vornado...',
    DeviceCategory.led =>
      'Aydınlatmanızın markası nedir? Örn: Livarno, Noma, Arlec...',
  };
}
