// Adapted from IRremoteESP8266 (ir_Daikin.cpp, ir_Daikin.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2016 sillyfrog
// Copyright 2017 sillyfrog, crankyoldgit
// Copyright 2018-2022 crankyoldgit
// Copyright 2019 pasna
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _timing = AcTiming(header: [3650, 1623], mark: 428, zero: 428, one: 1280);
const _gap = 29428;

List<int> encodeDaikin(AcState state) {
  final mode = switch (state.mode) {
    AcMode.auto => 0,
    AcMode.dry => 2,
    AcMode.cool => 3,
    AcMode.heat => 4,
    AcMode.fan => 6,
  };
  final fan = switch (state.fanSpeed) {
    AcFanSpeed.auto => 0xA,
    AcFanSpeed.low => 3,
    AcFanSpeed.medium => 5,
    AcFanSpeed.high => 7,
  };
  final sections = [
    [0x11, 0xDA, 0x27, 0x00, 0xC5, 0x00, 0x00],
    [0x11, 0xDA, 0x27, 0x00, 0x42, 0x00, 0x00],
    [
      0x11, 0xDA, 0x27, 0x00, 0x00, //
      0x08 | (state.power ? 0x01 : 0) | mode << 4,
      state.temperature * 2,
      0x00,
      (state.swingVertical ? 0x0F : 0) | fan << 4,
      state.swingHorizontal ? 0x0F : 0,
      0x00, 0x06, 0x60, 0x00, 0x00, 0xC0, 0x00, 0x00,
    ],
  ];
  return [
    ..._timing.data(lsbFirst(0, 5)),
    _timing.footer,
    for (final section in sections) ...[
      _gap,
      ..._timing.frame(bytesLsbFirst([...section, sumOf(section) & 0xFF])),
    ],
  ];
}
