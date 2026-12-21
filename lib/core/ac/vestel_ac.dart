// Adapted from IRremoteESP8266 (ir_Vestel.cpp, ir_Vestel.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2018 Erdem U. Altinyurt
// Copyright 2019 David Conran
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _timing = AcTiming(header: [3110, 9066], mark: 520, zero: 480, one: 1535);

List<int> encodeVestel(AcState state) {
  final mode = switch (state.mode) {
    AcMode.auto => 0,
    AcMode.cool => 1,
    AcMode.dry => 2,
    AcMode.fan => 3,
    AcMode.heat => 4,
  };
  final fan = switch (state.fanSpeed) {
    AcFanSpeed.auto => 1,
    AcFanSpeed.low => 5,
    AcFanSpeed.medium => 9,
    AcFanSpeed.high => 0xB,
  };
  final temperature = state.temperature < 18 ? 18 : state.temperature;
  final settings =
      (state.swingVertical ? 0xA : 0xF) |
      0x1 << 4 |
      (temperature - 16) << 16 |
      fan << 20 |
      mode << 24 |
      (state.power ? 0xF : 0xC) << 32;
  final checksum = 0xFF - (bitCount(settings) + 2);
  return _timing.frame(lsbFirst(0x201 | checksum << 12 | settings << 20, 56));
}
