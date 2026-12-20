import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@immutable
class IrFrequencyRange {
  const IrFrequencyRange(this.minHz, this.maxHz);

  final int minHz;
  final int maxHz;

  @override
  bool operator ==(Object other) =>
      other is IrFrequencyRange && other.minHz == minHz && other.maxHz == maxHz;

  @override
  int get hashCode => Object.hash(minHz, maxHz);

  @override
  String toString() => 'IrFrequencyRange($minHz, $maxHz)';
}

class IrService {
  const IrService();

  static const channel = MethodChannel('io.github.homeremote/ir');
  static const maxFrequencyHz = 0x7fffffff;
  static const maxPatternMicros = 2000000;

  Future<bool> hasIrEmitter() => _invokeBool('hasIrEmitter');

  Future<List<IrFrequencyRange>> getCarrierFrequencies() async {
    try {
      final values =
          await channel.invokeListMethod<int>('getCarrierFrequencies') ??
          const <int>[];
      return [
        for (var i = 0; i + 1 < values.length; i += 2)
          IrFrequencyRange(values[i], values[i + 1]),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  /// Sends [pattern], alternating on/off durations in microseconds.
  Future<bool> transmit(int frequency, List<int> pattern) async {
    if (!isValidTransmission(frequency, pattern)) return false;
    return _invokeBool('transmit', {
      'frequency': frequency,
      'pattern': Int32List.fromList(pattern),
    });
  }

  static bool isValidTransmission(int frequency, List<int> pattern) {
    if (frequency <= 0 || frequency > maxFrequencyHz || pattern.isEmpty) {
      return false;
    }
    var total = 0;
    for (final duration in pattern) {
      if (duration <= 0 || duration > maxPatternMicros - total) return false;
      total += duration;
    }
    return true;
  }

  Future<bool> _invokeBool(String method, [Object? arguments]) async {
    try {
      return await channel.invokeMethod<bool>(method, arguments) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
