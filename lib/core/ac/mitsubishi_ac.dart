// Adapted from IRremoteESP8266 (ir_Mitsubishi.cpp, ir_Mitsubishi.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2009 Ken Shirriff
// Copyright 2017-2021 David Conran
// Copyright 2018 Denes Varga
// Copyright 2019 Mark Kuchel
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _timing = AcTiming(
  header: [3400, 1750],
  mark: 450,
  zero: 420,
  one: 1300,
  footer: 440,
);
const _repeatGap = 15500;

List<int> encodeMitsubishi(AcState state) {
  final (mode, modeExtra) = switch (state.mode) {
    AcMode.heat => (1, 0x0),
    AcMode.dry => (2, 0x2),
    AcMode.cool => (3, 0x6),
    AcMode.auto => (4, 0x0),
    AcMode.fan => (7, 0x7),
  };
  final fan = switch (state.fanSpeed) {
    AcFanSpeed.auto => 0x80,
    AcFanSpeed.low => 1,
    AcFanSpeed.medium => 2,
    AcFanSpeed.high => 4,
  };
  final vane = state.swingVertical ? 7 : 0;
  final wideVane = state.swingHorizontal ? 8 : 3;
  final bytes = [
    0x23, 0xCB, 0x26, 0x01, 0x00, //
    state.power ? 0x20 : 0x00,
    mode << 3,
    state.temperature - 16,
    modeExtra | wideVane << 4,
    0x40 | fan | vane << 3,
    0x67, 0x00, 0x00, 0x00, 0x00, 0x00,
    vane << 3,
  ];
  final frame = _timing.frame(bytesLsbFirst([...bytes, sumOf(bytes) & 0xFF]));
  return [...frame, _repeatGap, ...frame];
}
