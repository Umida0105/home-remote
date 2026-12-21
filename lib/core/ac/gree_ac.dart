// Adapted from IRremoteESP8266 (ir_Gree.cpp, ir_Gree.h, ir_Kelvinator.cpp):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2016-2022 David Conran
// Copyright 2017 Ville Skyttä (scop)
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _timing = AcTiming(header: [9000, 4500], mark: 620, zero: 540, one: 1600);
const _blockGap = 19980;

List<int> encodeGree(AcState state, {required bool yaw1f}) {
  final mode = switch (state.mode) {
    AcMode.auto => 0,
    AcMode.cool => 1,
    AcMode.dry => 2,
    AcMode.fan => 3,
    AcMode.heat => 4,
  };
  // The unit only accepts 25 °C in auto mode and the lowest fan speed in dry.
  final temperature = state.mode == AcMode.auto ? 25 : state.temperature;
  final fan = state.mode == AcMode.dry ? 1 : state.fanSpeed.index;
  final bytes = [
    mode |
        (state.power ? 0x08 : 0) |
        fan << 4 |
        (state.swingVertical ? 0x40 : 0),
    temperature - 16,
    0x20 | (state.power && yaw1f ? 0x40 : 0),
    0x50,
    (state.swingVertical ? 0x01 : 0) | (state.swingHorizontal ? 0x10 : 0),
    0x20,
    0x00,
  ];
  final checksum =
      10 +
      sumOf(bytes.take(4).map((byte) => byte & 0xF)) +
      sumOf(bytes.skip(4).map((byte) => byte >> 4));
  bytes.add((checksum & 0xF) << 4);

  return [
    ..._timing.frame(
      bytesLsbFirst(bytes.take(4)).followedBy(const [false, true, false]),
    ),
    _blockGap,
    ..._timing.data(bytesLsbFirst(bytes.skip(4))),
    _timing.footer,
  ];
}
