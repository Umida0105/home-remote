// Adapted from IRremoteESP8266 (ir_Midea.cpp, ir_Midea.h, ir_Coolix.cpp, ir_Coolix.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2017 bwze, crankyoldgit
// Copyright 2017-2019 David Conran
// Copyright bakrus
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _messageGap = 100000;

const _mideaTiming = AcTiming(
  header: [4480, 4480],
  mark: 560,
  zero: 560,
  one: 1680,
);
const _mideaGap = 5600;
const _mideaSwingToggle = 0xA201FFFFFF7C;

List<int> encodeMidea(AcState state, {required bool toggleSwing}) {
  final mode = switch (state.mode) {
    AcMode.cool => 0,
    AcMode.dry => 1,
    AcMode.auto => 2,
    AcMode.heat => 3,
    AcMode.fan => 4,
  };
  final temperature = state.temperature < 17 ? 17 : state.temperature;
  final bytes = [
    0xA1,
    mode | state.fanSpeed.index << 3 | (state.power ? 0x80 : 0),
    0x40 | (temperature - 17),
    0xFF,
    0xFF,
  ];
  bytes.add(_reverseByte(-sumOf(bytes.map(_reverseByte)) & 0xFF));
  final message = bytes.fold(0, (value, byte) => value << 8 | byte);
  return [
    ..._mideaMessage(message),
    if (toggleSwing) ...[
      _mideaGap + _messageGap,
      ..._mideaMessage(_mideaSwingToggle),
    ],
  ];
}

int _reverseByte(int byte) =>
    lsbFirst(byte, 8).fold(0, (value, bit) => value << 1 | (bit ? 1 : 0));

/// Every message is followed by its inverse.
List<int> _mideaMessage(int message) => [
  ..._mideaTiming.frame(msbFirst(message, 48)),
  _mideaGap,
  ..._mideaTiming.frame(msbFirst(~message, 48)),
];

const _coolixTiming = AcTiming(
  header: [4692, 4416],
  mark: 552,
  zero: 552,
  one: 1656,
);
const _coolixGap = 5244;
const _coolixOff = 0xB27BE0;
const _coolixSwingToggle = 0xB26BE0;

/// Codes for 17 °C to 30 °C.
const _coolixTemperatures = [
  0x0, 0x1, 0x3, 0x2, 0x6, 0x7, 0x5, //
  0x4, 0xC, 0xD, 0x9, 0x8, 0xA, 0xB,
];
const _coolixFanModeTemperature = 0xE;

List<int> encodeCoolix(AcState state, {required bool toggleSwing}) {
  if (!state.power) return _coolixMessage(_coolixOff);

  final mode = switch (state.mode) {
    AcMode.cool => 0,
    AcMode.dry || AcMode.fan => 1,
    AcMode.auto => 2,
    AcMode.heat => 3,
  };
  final automaticFan = switch (state.mode) {
    AcMode.dry || AcMode.auto => 0,
    _ => 5,
  };
  final fan = switch (state.fanSpeed) {
    AcFanSpeed.auto => automaticFan,
    AcFanSpeed.low => 4,
    AcFanSpeed.medium => 2,
    AcFanSpeed.high => 1,
  };
  final temperature = state.temperature < 17 ? 17 : state.temperature;
  final temperatureCode = state.mode == AcMode.fan
      ? _coolixFanModeTemperature
      : _coolixTemperatures[temperature - 17];
  return [
    ..._coolixMessage(0xB21F00 | fan << 13 | temperatureCode << 4 | mode << 2),
    if (toggleSwing) ...[
      _coolixGap + _messageGap,
      ..._coolixMessage(_coolixSwingToggle),
    ],
  ];
}

/// Every byte is followed by its inverse and every message is sent twice.
List<int> _coolixMessage(int message) {
  final frame = _coolixTiming.frame([
    for (final shift in const [16, 8, 0]) ...[
      ...msbFirst(message >> shift, 8),
      ...msbFirst(~(message >> shift), 8),
    ],
  ]);
  return [...frame, _coolixGap, ...frame];
}
