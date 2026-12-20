enum IrProtocol {
  nec('NEC'),
  necExt('NECext'),
  nec42('NEC42'),
  samsung32('Samsung32'),
  rc5('RC5'),
  rc5x('RC5X'),
  rc6('RC6'),
  sirc('SIRC'),
  sirc15('SIRC15'),
  sirc20('SIRC20'),
  kaseikyo('Kaseikyo'),
  pioneer('Pioneer');

  const IrProtocol(this.id);

  final String id;

  static IrProtocol fromId(String id) =>
      values.firstWhere((protocol) => protocol.id == id);
}

sealed class IrSignal {
  const IrSignal(this.name);

  /// Accepts `[name, protocol, address, command]` or
  /// `[name, frequency, pattern]`.
  factory IrSignal.fromJson(List<dynamic> json) => switch (json) {
    [String name, String protocol, int address, int command] => ParsedIrSignal(
      name,
      protocol: IrProtocol.fromId(protocol),
      address: address,
      command: command,
    ),
    [String name, int frequency, List<dynamic> pattern] => RawIrSignal(
      name,
      frequency: frequency,
      pattern: pattern.cast<int>(),
    ),
    _ => throw const FormatException('Invalid IR signal'),
  };

  final String name;
}

class ParsedIrSignal extends IrSignal {
  const ParsedIrSignal(
    super.name, {
    required this.protocol,
    required this.address,
    required this.command,
  });

  final IrProtocol protocol;
  final int address;
  final int command;
}

class RawIrSignal extends IrSignal {
  const RawIrSignal(
    super.name, {
    required this.frequency,
    required this.pattern,
  });

  final int frequency;
  final List<int> pattern;
}
