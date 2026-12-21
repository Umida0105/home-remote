// Adapted from IRremoteESP8266 (ir_LG.cpp, ir_LG.h):
// https://github.com/crankyoldgit/IRremoteESP8266
//
// Copyright 2015 Darryl Smith
// Copyright 2015 cheaplin
// Copyright 2017-2021 David Conran
//
// Rewritten in Dart in 2026. The original is under LGPL-2.1; this version is
// distributed under GPL-3.0-or-later, as section 3 of that licence allows.

import 'dart:math';

import '../../models/ac_state.dart';
import 'ac_frame.dart';

const _lgTiming = AcTiming(
  header: [8500, 4250],
  mark: 550,
  zero: 550,
  one: 1600,
);
const _lg2Timing = AcTiming(
  header: [3200, 9900],
  mark: 480,
  zero: 550,
  one: 1600,
);
const _minGap = 39750;
const _minMessageLength = 108050;

const _off = 0x88C0051;
const _swingVerticalToggle = 0x8810001;
const _swingVerticalOn = 0x8813149;
const _swingVerticalOff = 0x881315A;
const _swingHorizontalOn = 0x881316B;
const _swingHorizontalOff = 0x881317C;

List<int> encodeLgAkb74955603(AcState state, {required bool sendSwing}) =>
    _encode(
      state,
      _lg2Timing,
      lowFan: 9,
      highFan: 10,
      swing: sendSwing
          ? (state.swingVertical ? _swingVerticalOn : _swingVerticalOff)
          : null,
    );

List<int> encodeLgAkb73757604(AcState state, {required bool sendSwing}) =>
    _encode(
      state,
      _lg2Timing,
      swing: sendSwing
          ? (state.swingHorizontal ? _swingHorizontalOn : _swingHorizontalOff)
          : null,
    );

List<int> encodeLg6711a20083v(AcState state, {required bool toggleSwing}) =>
    _encode(state, _lgTiming, swing: toggleSwing ? _swingVerticalToggle : null);

List<int> _encode(
  AcState state,
  AcTiming timing, {
  int lowFan = 1,
  int highFan = 4,
  int? swing,
}) {
  if (!state.power) return timing.frame(msbFirst(_off, 28));

  final mode = switch (state.mode) {
    AcMode.cool => 0,
    AcMode.dry => 1,
    AcMode.fan => 2,
    AcMode.auto => 3,
    AcMode.heat => 4,
  };
  final fan = switch (state.fanSpeed) {
    AcFanSpeed.auto => 5,
    AcFanSpeed.low => lowFan,
    AcFanSpeed.medium => 2,
    AcFanSpeed.high => highFan,
  };
  final temperature = state.temperature - 15;
  final message =
      0x8800000 |
      mode << 12 |
      temperature << 8 |
      fan << 4 |
      ((mode + temperature + fan) & 0xF);
  final frame = timing.frame(msbFirst(message, 28));
  return [
    ...frame,
    if (swing != null) ...[
      max(_minGap, _minMessageLength - sumOf(frame)),
      ...timing.frame(msbFirst(swing, 28)),
    ],
  ];
}
