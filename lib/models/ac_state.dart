import 'package:flutter/foundation.dart';

enum AcMode { cool, heat, dry, fan, auto }

enum AcFanSpeed { auto, low, medium, high }

@immutable
class AcState {
  /// [temperature] is limited to [minTemperature]..[maxTemperature] °C.
  AcState({
    this.power = false,
    this.mode = AcMode.cool,
    int temperature = 24,
    this.fanSpeed = AcFanSpeed.auto,
    this.swingVertical = false,
    this.swingHorizontal = false,
  }) : temperature = temperature.clamp(minTemperature, maxTemperature);

  factory AcState.fromJson(Map<String, dynamic> json) => AcState(
    power: json['power'] as bool,
    mode: AcMode.values.byName(json['mode'] as String),
    temperature: json['temperature'] as int,
    fanSpeed: AcFanSpeed.values.byName(json['fan'] as String),
    swingVertical: json['swingVertical'] as bool,
    swingHorizontal: json['swingHorizontal'] as bool,
  );

  static const minTemperature = 16;
  static const maxTemperature = 30;

  final bool power;
  final AcMode mode;
  final int temperature;
  final AcFanSpeed fanSpeed;

  /// Up and down.
  final bool swingVertical;

  /// Left and right.
  final bool swingHorizontal;

  Map<String, dynamic> toJson() => {
    'power': power,
    'mode': mode.name,
    'temperature': temperature,
    'fan': fanSpeed.name,
    'swingVertical': swingVertical,
    'swingHorizontal': swingHorizontal,
  };

  AcState copyWith({
    bool? power,
    AcMode? mode,
    int? temperature,
    AcFanSpeed? fanSpeed,
    bool? swingVertical,
    bool? swingHorizontal,
  }) => AcState(
    power: power ?? this.power,
    mode: mode ?? this.mode,
    temperature: temperature ?? this.temperature,
    fanSpeed: fanSpeed ?? this.fanSpeed,
    swingVertical: swingVertical ?? this.swingVertical,
    swingHorizontal: swingHorizontal ?? this.swingHorizontal,
  );

  @override
  bool operator ==(Object other) =>
      other is AcState &&
      other.power == power &&
      other.mode == mode &&
      other.temperature == temperature &&
      other.fanSpeed == fanSpeed &&
      other.swingVertical == swingVertical &&
      other.swingHorizontal == swingHorizontal;

  @override
  int get hashCode => Object.hash(
    power,
    mode,
    temperature,
    fanSpeed,
    swingVertical,
    swingHorizontal,
  );
}
