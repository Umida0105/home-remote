import '../core/ac/daikin_ac.dart';
import '../core/ac/gree_ac.dart';
import '../core/ac/lg_ac.dart';
import '../core/ac/midea_ac.dart';
import '../core/ac/mitsubishi_ac.dart';
import '../core/ac/samsung_ac.dart';
import '../core/ac/vestel_ac.dart';
import '../models/ac_protocol.dart';
import '../models/ac_state.dart';
import '../models/ir_signal.dart';

class AcEncoderService {
  const AcEncoderService();

  static const frequency = 38000;

  /// Encodes the complete [state] as one transmission.
  ///
  /// Midea, Coolix and LG have separate swing messages, which are only added
  /// when the swing changes. [previous] must be the last state that was sent
  /// with the power on. Without it, a swing that can only be toggled is assumed
  /// to be off.
  IrSignal encode(AcProtocol protocol, AcState state, {AcState? previous}) {
    final toggleSwing =
        state.power &&
        state.swingVertical != (previous?.swingVertical ?? false);
    return RawIrSignal(
      protocol.label,
      frequency: frequency,
      pattern: switch (protocol) {
        AcProtocol.gree => encodeGree(state, yaw1f: true),
        AcProtocol.greeYbofb => encodeGree(state, yaw1f: false),
        AcProtocol.midea => encodeMidea(state, toggleSwing: toggleSwing),
        AcProtocol.coolix => encodeCoolix(state, toggleSwing: toggleSwing),
        AcProtocol.lgAkb74955603 => encodeLgAkb74955603(
          state,
          sendSwing: state.swingVertical != previous?.swingVertical,
        ),
        AcProtocol.lgAkb73757604 => encodeLgAkb73757604(
          state,
          sendSwing: state.swingHorizontal != previous?.swingHorizontal,
        ),
        AcProtocol.lg6711a20083v => encodeLg6711a20083v(
          state,
          toggleSwing: toggleSwing,
        ),
        AcProtocol.samsung => encodeSamsung(state),
        AcProtocol.daikin => encodeDaikin(state),
        AcProtocol.mitsubishi => encodeMitsubishi(state),
        AcProtocol.vestel => encodeVestel(state),
      },
    );
  }
}
