import 'ac_state.dart';

enum AcProtocol {
  gree('Gree YAW1F'),
  greeYbofb('Gree YBOFB'),
  midea('Midea', minTemperature: 17, swingHorizontal: false),
  coolix('Midea Coolix', minTemperature: 17, swingHorizontal: false),
  lgAkb74955603('LG AKB74955603', swingHorizontal: false),
  lgAkb73757604('LG AKB73757604', swingVertical: false),
  lg6711a20083v('LG 6711A20083V', swingHorizontal: false),
  samsung('Samsung'),
  daikin('Daikin ARC433 / ARC466'),
  mitsubishi('Mitsubishi Electric'),
  vestel('Vestel', minTemperature: 18, swingHorizontal: false);

  const AcProtocol(
    this.label, {
    this.minTemperature = AcState.minTemperature,
    this.swingVertical = true,
    this.swingHorizontal = true,
  });

  final String label;

  /// Lower temperatures are sent as this one.
  final int minTemperature;

  /// Whether the protocol can control each swing direction.
  final bool swingVertical;
  final bool swingHorizontal;
}
