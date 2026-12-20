import '../models/device_category.dart';

/// Brands that people are likely to look for, most common first. They are
/// listed even when the database has no codes for them yet.
const popularBrands = <DeviceCategory, List<String>>{
  DeviceCategory.tv: [
    'Samsung', 'LG', 'Vestel', 'Philips', 'Sony', 'Arçelik', 'Beko', //
    'Grundig', 'TCL', 'Hisense', 'Xiaomi', 'Panasonic', 'Toshiba', 'Sunny',
    'Onvo', 'Regal', 'Altus', 'Profilo', 'Axen', 'Telefunken', 'Finlux',
    'Sharp', 'Haier',
  ],
  DeviceCategory.ac: [
    'Arçelik', 'Vestel', 'LG', 'Samsung', 'Daikin', 'Mitsubishi', 'Beko', //
    'Bosch', 'Toshiba', 'Gree', 'Midea', 'Panasonic', 'Hisense', 'Fujitsu',
    'Airfel', 'Altus', 'Regal', 'Profilo', 'Siemens', 'Sharp', 'Haier', 'TCL',
    'Xiaomi',
  ],
  DeviceCategory.audio: [
    'Samsung', 'LG', 'Sony', 'JBL', 'Philips', 'Yamaha', 'Bose', 'Xiaomi', //
    'Panasonic', 'Grundig',
  ],
  DeviceCategory.projector: [
    'Epson', 'Sony', 'BenQ', 'Optoma', 'Canon', 'Samsung', 'LG', 'Xiaomi', //
  ],
  DeviceCategory.fan: [
    'Dyson', 'Rowenta', 'Honeywell', 'Arçelik', 'Beko', 'Xiaomi', //
  ],
  DeviceCategory.led: ['Livarno', 'Philips', 'Xiaomi'],
};
