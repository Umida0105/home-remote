import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/ir_encoder.dart';
import 'package:home_remote/models/ir_signal.dart';

IrTransmission encode(
  IrProtocol protocol,
  int address,
  int command, {
  bool toggle = false,
}) => encodeIrSignal(
  ParsedIrSignal('key', protocol: protocol, address: address, command: command),
  toggle: toggle,
);

/// Reads pulse-distance bits in transmission order, after a two-part header.
String spaceBits(List<int> pattern, int count, int threshold) =>
    [for (var i = 0; i < count; i++) pattern[3 + i * 2] > threshold ? '1' : '0']
        .join();

String bytesToBits(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(2).padLeft(8, '0')).join();

void main() {
  test('NEC matches the known LG power code 0x20DF10EF', () {
    final result = encode(IrProtocol.nec, 0x04, 0x08);
    expect(result.frequency, 38000);
    expect(result.pattern, hasLength(67));
    expect(result.pattern.take(4), [9000, 4500, 560, 560]);
    expect(result.pattern.last, 560);
    expect(
      spaceBits(result.pattern, 32, 1000),
      bytesToBits([0x20, 0xDF, 0x10, 0xEF]),
    );
  });

  test('NECext sends address and command without inverses', () {
    final result = encode(IrProtocol.necExt, 0x0080, 0x0001);
    expect(
      spaceBits(result.pattern, 32, 1000),
      bytesToBits([0x01, 0x00, 0x80, 0x00]),
    );
  });

  test('NEC42 sends 13-bit address and 8-bit command with inverses', () {
    final result = encode(IrProtocol.nec42, 1, 1);
    expect(result.pattern, hasLength(87));
    expect(
      spaceBits(result.pattern, 42, 1000),
      '1000000000000'
      '0111111111111'
      '10000000'
      '01111111',
    );
  });

  test('Samsung32 matches the known power code 0xE0E040BF', () {
    final result = encode(IrProtocol.samsung32, 0x07, 0x02);
    expect(result.frequency, 38000);
    expect(result.pattern.take(2), [4500, 4500]);
    expect(
      spaceBits(result.pattern, 32, 1000),
      bytesToBits([0xE0, 0xE0, 0x40, 0xBF]),
    );
  });

  test('Kaseikyo matches the known Panasonic power code 0x40040100BCBD', () {
    final result = encode(IrProtocol.kaseikyo, 0x200280, 0x3D0);
    expect(result.frequency, 37000);
    expect(
      spaceBits(result.pattern, 48, 800),
      bytesToBits([0x40, 0x04, 0x01, 0x00, 0xBC, 0xBD]),
    );
  });

  test('Pioneer sends the frame twice at 40 kHz', () {
    final result = encode(IrProtocol.pioneer, 0xA5, 0x1C);
    expect(result.frequency, 40000);
    expect(result.pattern, hasLength(67 * 2 + 1));
    expect(result.pattern.sublist(0, 67), result.pattern.sublist(68));
  });

  test('SIRC matches the known Sony power code 0xA90, sent three times', () {
    final result = encode(IrProtocol.sirc, 0x01, 0x15);
    expect(result.frequency, 40000);
    final frame = result.pattern.sublist(0, 25);
    expect(frame.first, 2400);
    expect(
      [for (var i = 2; i < 25; i += 2) frame[i] == 1200 ? '1' : '0'].join(),
      '101010010000',
    );
    expect(result.pattern, hasLength(25 * 3 + 2));
    expect(result.pattern.sublist(0, 26).reduce((a, b) => a + b), 45000);
    expect(result.pattern.sublist(52), frame);
  });

  test('SIRC15 and SIRC20 use longer addresses', () {
    expect(encode(IrProtocol.sirc15, 1, 1).pattern, hasLength(31 * 3 + 2));
    expect(encode(IrProtocol.sirc20, 1, 1).pattern, hasLength(41 * 3 + 2));
  });

  test('RC5 is Manchester coded', () {
    final result = encode(IrProtocol.rc5, 0, 0x0C);
    expect(result.frequency, 36000);
    expect(result.pattern, [
      889, 889, 1778, //
      for (var i = 0; i < 7; i++) ...[889, 889],
      1778, 889, 889, 1778, 889, 889,
    ]);
  });

  test('RC5 toggle and RC5X change the frame', () {
    final base = encode(IrProtocol.rc5, 5, 1).pattern;
    expect(encode(IrProtocol.rc5, 5, 1, toggle: true).pattern, isNot(base));
    expect(encode(IrProtocol.rc5x, 5, 1).pattern, isNot(base));
  });

  test('RC6 mode 0 has a double-width toggle bit', () {
    final result = encode(IrProtocol.rc6, 0, 0x0C);
    expect(result.frequency, 36000);
    expect(result.pattern, [
      2666, 889, 444, 888, //
      444, 444, 444, 444, 444, 888, 888,
      for (var i = 0; i < 11; i++) ...[444, 444],
      444, 888, 444, 444, 888, 444, 444, 444,
    ]);
  });

  test('raw signals are passed through', () {
    final result = encodeIrSignal(
      const RawIrSignal('key', frequency: 37900, pattern: [100, 200, 300]),
    );
    expect(result.frequency, 37900);
    expect(result.pattern, [100, 200, 300]);
  });
}
