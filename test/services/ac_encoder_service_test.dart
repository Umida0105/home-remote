import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/services/ac_encoder_service.dart';
import 'package:home_remote/services/ir_service.dart';

const service = AcEncoderService();

List<int> encode(AcProtocol protocol, AcState state, {AcState? previous}) =>
    (service.encode(
      protocol,
      state,
      previous: previous,
    ) as RawIrSignal).pattern;

/// Must visit the states in the same order as tools/generate_ac_reference.cpp.
Iterable<(AcState, AcState?)> allStates() sync* {
  final previousStates = [
    null,
    AcState(power: true),
    AcState(power: true, swingVertical: true, swingHorizontal: true),
  ];
  for (final previous in previousStates) {
    for (final power in [false, true]) {
      for (final mode in AcMode.values) {
        for (var temperature = 16; temperature <= 30; temperature++) {
          for (final fanSpeed in AcFanSpeed.values) {
            for (var swing = 0; swing < 4; swing++) {
              yield (
                AcState(
                  power: power,
                  mode: mode,
                  temperature: temperature,
                  fanSpeed: fanSpeed,
                  swingVertical: swing & 1 != 0,
                  swingHorizontal: swing & 2 != 0,
                ),
                previous,
              );
            }
          }
        }
      }
    }
  }
}

void main() {
  final reference = jsonDecode(
    File('test/fixtures/ac_reference.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('the reference covers every protocol', () {
    expect(reference.keys, AcProtocol.values.map((protocol) => protocol.name));
  });

  for (final protocol in AcProtocol.values) {
    group(protocol.label, () {
      final data = reference[protocol.name] as Map<String, dynamic>;

      for (final entry in data['cases'] as List<dynamic>) {
        final json = entry as Map<String, dynamic>;
        final state = AcState(
          power: json['power'] as bool,
          mode: AcMode.values.byName(json['mode'] as String),
          temperature: json['temperature'] as int,
          fanSpeed: AcFanSpeed.values.byName(json['fanSpeed'] as String),
          swingVertical: json['swingVertical'] as bool,
          swingHorizontal: json['swingHorizontal'] as bool,
        );
        final name = [
          if (state.power) 'on' else 'off',
          state.mode.name,
          '${state.temperature} °C',
          'fan ${state.fanSpeed.name}',
          if (state.swingVertical) 'vertical swing',
          if (state.swingHorizontal) 'horizontal swing',
        ].join(', ');
        test('matches IRremoteESP8266: $name', () {
          expect(encode(protocol, state), json['pattern']);
        });
      }

      test('matches IRremoteESP8266 for all 7200 states', () {
        var hash = 2166136261;
        void add(int value) => hash = ((hash ^ value) * 16777619) & 0xFFFFFFFF;
        var count = 0;
        for (final (state, previous) in allStates()) {
          final pattern = encode(protocol, state, previous: previous);
          expect(
            IrService.isValidTransmission(AcEncoderService.frequency, pattern),
            isTrue,
          );
          add(pattern.length);
          pattern.forEach(add);
          count++;
        }
        expect(count, 7200);
        expect(hash, data['hash']);
      });

      test('reports its swing and temperature support correctly', () {
        final base = AcState(power: true);
        final plain = encode(protocol, base);
        expect(
          encode(protocol, base.copyWith(swingVertical: true)),
          protocol.swingVertical ? isNot(plain) : plain,
        );
        expect(
          encode(protocol, base.copyWith(swingHorizontal: true)),
          protocol.swingHorizontal ? isNot(plain) : plain,
        );
        final minimum = protocol.minTemperature;
        final lowest = encode(protocol, base.copyWith(temperature: minimum));
        expect(encode(protocol, base.copyWith(temperature: 16)), lowest);
        expect(
          encode(protocol, base.copyWith(temperature: minimum + 1)),
          isNot(lowest),
        );
      });
    });
  }

  test('toggle-only swing is sent once, when it changes', () {
    for (final protocol in [
      AcProtocol.midea,
      AcProtocol.coolix,
      AcProtocol.lg6711a20083v,
    ]) {
      final off = AcState(power: true);
      final on = off.copyWith(swingVertical: true);
      final plain = encode(protocol, off);
      expect(encode(protocol, on).length, greaterThan(plain.length));
      expect(encode(protocol, on, previous: on), plain);
      expect(
        encode(protocol, off, previous: on).length,
        greaterThan(plain.length),
      );
    }
  });
}
