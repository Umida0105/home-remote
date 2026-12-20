import 'device_category.dart';
import 'ir_signal.dart';

class IrProfile {
  const IrProfile({
    required this.category,
    required this.model,
    required this.signals,
  });

  factory IrProfile.fromJson(Map<String, dynamic> json) => IrProfile(
    category: DeviceCategory.fromId(json['category'] as String),
    model: json['model'] as String,
    signals: [
      for (final signal in json['signals'] as List<dynamic>)
        IrSignal.fromJson(signal as List<dynamic>),
    ],
  );

  final DeviceCategory category;
  final String model;
  final List<IrSignal> signals;
}
