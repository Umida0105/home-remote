// Adapted from IRremoteESP8266 (ir_Samsung.cpp, ir_Samsung.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2009 Ken Shirriff
// Copyright 2017-2021 David Conran
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _timing = AcTiming(header: [3086, 8864], mark: 586, zero: 436, one: 1432);
const _leader = [690, 17844];
const _sectionGap = 2886;

/// Always uses the extended message, which is the one that can change power.
List<int> encodeSamsung(AcState state) {
  final power = state.power ? 0xF0 : 0xC0;
  final mode = switch (state.mode) {
    AcMode.auto => 0,
    AcMode.cool => 1,
    AcMode.dry => 2,
    AcMode.fan => 3,
    AcMode.heat => 4,
  };
  final fan = switch (state.fanSpeed) {
    _ when state.mode == AcMode.auto => 6,
    AcFanSpeed.auto => 0,
    AcFanSpeed.low => 2,
    AcFanSpeed.medium => 4,
    AcFanSpeed.high => 5,
  };
  final swing = switch ((state.swingVertical, state.swingHorizontal)) {
    (true, true) => 4,
    (false, true) => 3,
    (true, false) => 2,
    (false, false) => 7,
  };
  final sections = [
    [0x02, 0x02, 0x00, 0x00, 0x00, 0x00, power],
    [0x01, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00],
    [
      0x01,
      0x02,
      0x80 | swing << 4,
      0x71,
      (state.temperature - 16) << 4,
      0x01 | fan << 1 | mode << 4,
      power,
    ],
  ];
  return [
    ..._leader,
    for (final (index, section) in sections.indexed) ...[
      if (index > 0) _sectionGap,
      ..._timing.frame(bytesLsbFirst(_withChecksum(section))),
    ],
  ];
}

/// The checksum goes to the upper half of byte 1 and the lower half of byte 2.
List<int> _withChecksum(List<int> section) {
  final checksum = ~sumOf(section.map(bitCount)) & 0xFF;
  return [
    section[0],
    section[1] | (checksum & 0xF) << 4,
    section[2] | checksum >> 4,
    ...section.skip(3),
  ];
}
