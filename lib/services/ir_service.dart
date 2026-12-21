import 'dart:typed_data';

import 'package:flutter/services.dart';

class IrService {
  const IrService();

  static const channel = MethodChannel('io.github.homeremote/ir');
  static const maxFrequencyHz = 0x7fffffff;
  static const maxPatternMicros = 2000000;

  Future<bool> hasIrEmitter() => _invokeBool('hasIrEmitter');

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
