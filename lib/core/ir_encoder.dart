import '../models/ir_signal.dart';

class IrTransmission {
  const IrTransmission(this.frequency, this.pattern);

  final int frequency;

  /// Alternating on/off durations in microseconds, starting with on.
  final List<int> pattern;
}

/// Converts [signal] to the form expected by `IrService.transmit`.
///
/// RC5 and RC6 receivers tell a new key press from a held key by [toggle], so
/// it should change on every press.
IrTransmission encodeIrSignal(IrSignal signal, {bool toggle = false}) {
  switch (signal) {
    case RawIrSignal(:final frequency, :final pattern):
      return IrTransmission(frequency, pattern);
    case ParsedIrSignal(:final protocol, :final address, :final command):
      return switch (protocol) {
        IrProtocol.nec => _nec(_withInverse(address, command), 32),
        IrProtocol.necExt => _nec(
          (address & 0xFFFF) | (command & 0xFFFF) << 16,
          32,
        ),
        IrProtocol.nec42 => _nec(
          (address & 0x1FFF) |
              (~address & 0x1FFF) << 13 |
              (command & 0xFF) << 26 |
              (~command & 0xFF) << 34,
          42,
        ),
        IrProtocol.samsung32 => IrTransmission(
          38000,
          _pulseDistance(
            (address & 0xFF) * 0x101 |
                (command & 0xFF) << 16 |
                (~command & 0xFF) << 24,
            32,
            header: const [4500, 4500],
            mark: 550,
            zero: 550,
            one: 1650,
          ),
        ),
        IrProtocol.pioneer => _pioneer(address, command),
        IrProtocol.kaseikyo => _kaseikyo(address, command),
        IrProtocol.sirc => _sirc(address, command, 5),
        IrProtocol.sirc15 => _sirc(address, command, 8),
        IrProtocol.sirc20 => _sirc(address, command, 13),
        IrProtocol.rc5 => _rc5(address, command, toggle, extended: false),
        IrProtocol.rc5x => _rc5(address, command, toggle, extended: true),
        IrProtocol.rc6 => _rc6(address, command, toggle),
      };
  }
}

int _withInverse(int address, int command) =>
    (address & 0xFF) |
    (~address & 0xFF) << 8 |
    (command & 0xFF) << 16 |
    (~command & 0xFF) << 24;

/// Encodes the lowest [bits] of [data], least significant bit first.
List<int> _pulseDistance(
  int data,
  int bits, {
  required List<int> header,
  required int mark,
  required int zero,
  required int one,
}) => [
  ...header,
  for (var i = 0; i < bits; i++) ...[mark, (data >> i) & 1 == 1 ? one : zero],
  mark,
];

IrTransmission _nec(int data, int bits) => IrTransmission(
  38000,
  _pulseDistance(
    data,
    bits,
    header: const [9000, 4500],
    mark: 560,
    zero: 560,
    one: 1690,
  ),
);

IrTransmission _pioneer(int address, int command) {
  final frame = _pulseDistance(
    _withInverse(address, command),
    32,
    header: const [8500, 4225],
    mark: 500,
    zero: 500,
    one: 1500,
  );
  return IrTransmission(40000, [...frame, 26000, ...frame]);
}

/// [address] packs id (2 bits), vendor (16), genre 1 (4) and genre 2 (4), as in
/// Flipper `.ir` files.
IrTransmission _kaseikyo(int address, int command) {
  final id = (address >> 24) & 0x3;
  final vendor = (address >> 8) & 0xFFFF;
  final genre1 = (address >> 4) & 0xF;
  final genre2 = address & 0xF;
  final vendorXor = (vendor & 0xFF) ^ (vendor >> 8);
  final vendorParity = (vendorXor & 0xF) ^ (vendorXor >> 4);

  final byte2 = vendorParity | genre1 << 4;
  final byte3 = genre2 | (command & 0xF) << 4;
  final byte4 = ((command >> 4) & 0x3F) | id << 6;
  final parity = byte2 ^ byte3 ^ byte4;

  return IrTransmission(
    37000,
    _pulseDistance(
      vendor | byte2 << 16 | byte3 << 24 | byte4 << 32 | parity << 40,
      48,
      header: const [3456, 1728],
      mark: 432,
      zero: 432,
      one: 1296,
    ),
  );
}

/// Sony receivers need at least three frames, one every 45 ms.
IrTransmission _sirc(int address, int command, int addressBits) {
  final data = (command & 0x7F) | address << 7;
  final frame = [
    2400,
    for (var i = 0; i < 7 + addressBits; i++) ...[
      600,
      (data >> i) & 1 == 1 ? 1200 : 600,
    ],
  ];
  final gap = 45000 - frame.reduce((a, b) => a + b);
  return IrTransmission(40000, [...frame, gap, ...frame, gap, ...frame]);
}

IrTransmission _rc5(
  int address,
  int command,
  bool toggle, {
  required bool extended,
}) {
  const halfBit = 889;
  final data =
      1 << 13 |
      (extended ? 0 : 1) << 12 |
      (toggle ? 1 : 0) << 11 |
      (address & 0x1F) << 6 |
      (command & 0x3F);
  final levels = _Levels();
  for (var i = 13; i >= 0; i--) {
    final bit = (data >> i) & 1 == 1;
    levels
      ..add(!bit, halfBit)
      ..add(bit, halfBit);
  }
  return IrTransmission(36000, levels.toPattern());
}

IrTransmission _rc6(int address, int command, bool toggle) {
  const halfBit = 444;
  final levels = _Levels()
    ..add(true, 2666)
    ..add(false, 889);
  void addBit(bool bit, int duration) => levels
    ..add(bit, duration)
    ..add(!bit, duration);

  addBit(true, halfBit);
  for (var i = 0; i < 3; i++) {
    addBit(false, halfBit);
  }
  addBit(toggle, halfBit * 2);
  final data = (address & 0xFF) << 8 | (command & 0xFF);
  for (var i = 15; i >= 0; i--) {
    addBit((data >> i) & 1 == 1, halfBit);
  }
  return IrTransmission(36000, levels.toPattern());
}

/// Merges consecutive equal levels into single durations.
class _Levels {
  final _durations = <int>[];
  var _last = false;

  void add(bool on, int duration) {
    if (_durations.isEmpty && !on) return;
    if (_durations.isNotEmpty && on == _last) {
      _durations.last += duration;
    } else {
      _durations.add(duration);
    }
    _last = on;
  }

  List<int> toPattern() =>
      _last ? _durations : _durations.sublist(0, _durations.length - 1);
}
