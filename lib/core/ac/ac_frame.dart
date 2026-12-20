Iterable<bool> lsbFirst(int value, int bits) =>
    Iterable.generate(bits, (i) => (value >> i) & 1 == 1);

Iterable<bool> msbFirst(int value, int bits) =>
    Iterable.generate(bits, (i) => (value >> (bits - 1 - i)) & 1 == 1);

Iterable<bool> bytesLsbFirst(Iterable<int> bytes) =>
    bytes.expand((byte) => lsbFirst(byte, 8));

int bitCount(int value) {
  var count = 0;
  for (var rest = value; rest != 0; rest >>= 1) {
    count += rest & 1;
  }
  return count;
}

int sumOf(Iterable<int> values) => values.fold(0, (sum, value) => sum + value);

/// Timings of one pulse-distance coded frame, in microseconds.
class AcTiming {
  const AcTiming({
    required this.header,
    required this.mark,
    required this.zero,
    required this.one,
    int? footer,
  }) : footer = footer ?? mark;

  final List<int> header;
  final int mark;
  final int zero;
  final int one;
  final int footer;

  /// Starts and ends with a mark.
  List<int> frame(Iterable<bool> bits) => [...header, ...data(bits), footer];

  List<int> data(Iterable<bool> bits) => [
    for (final bit in bits) ...[mark, bit ? one : zero],
  ];
}
