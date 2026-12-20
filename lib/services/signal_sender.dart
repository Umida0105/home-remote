import '../core/ir_encoder.dart';
import '../models/ir_signal.dart';
import 'ir_service.dart';

/// Sends one signal per key press.
///
/// Share one instance between screens that control the same device: some
/// devices ignore a second press when the toggle bit stays the same.
class SignalSender {
  SignalSender(this._irService);

  final IrService _irService;
  var _toggle = false;

  /// Returns false when the phone could not send [signal].
  Future<bool> send(IrSignal signal) {
    final IrTransmission(:frequency, :pattern) = encodeIrSignal(
      signal,
      toggle: _toggle,
    );
    _toggle = !_toggle;
    return _irService.transmit(frequency, pattern);
  }
}
