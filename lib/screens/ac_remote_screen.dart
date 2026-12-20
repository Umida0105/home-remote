import 'package:material_ui/material_ui.dart';

import '../models/ac_protocol.dart';
import '../models/ac_state.dart';
import '../services/ac_encoder_service.dart';
import '../services/haptics_service.dart';
import '../services/signal_sender.dart';
import '../widgets/ac_display.dart';
import '../widgets/ac_state_ui.dart';
import '../widgets/remote_button.dart';

class AcRemoteScreen extends StatefulWidget {
  const AcRemoteScreen({
    super.key,
    required this.brandName,
    required this.protocol,
    required this.sender,
    this.lastSent,
    this.encoder = const AcEncoderService(),
    this.hapticsService = const HapticsService(),
  });

  final String brandName;
  final AcProtocol protocol;
  final SignalSender sender;

  /// The state that the air conditioner was last set to, if known.
  final AcState? lastSent;
  final AcEncoderService encoder;
  final HapticsService hapticsService;

  @override
  State<AcRemoteScreen> createState() => _AcRemoteScreenState();
}

class _AcRemoteScreenState extends State<AcRemoteScreen> {
  late var _state = widget.lastSent ?? AcState();

  /// See [AcEncoderService.encode].
  late var _lastPoweredState = widget.lastSent;

  void _change(AcState state) {
    setState(() => _state = state);
    widget.sender.send(
      widget.encoder.encode(
        widget.protocol,
        state,
        previous: _lastPoweredState,
      ),
    );
    if (state.power) _lastPoweredState = state;
  }

  VoidCallback? _changeTemperature(int step) {
    final temperature = _state.temperature + step;
    if (temperature < widget.protocol.minTemperature ||
        temperature > AcState.maxTemperature) {
      return null;
    }
    return () => _change(_state.copyWith(temperature: temperature));
  }

  static T _next<T extends Enum>(List<T> values, T current) =>
      values[(current.index + 1) % values.length];

  @override
  Widget build(BuildContext context) {
    final haptics = widget.hapticsService;
    final protocol = widget.protocol;
    final state = _state;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;

    Widget row(double height, List<Widget> children) => SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [for (final child in children) Expanded(child: child)],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text('${widget.brandName} Klima')),
      body: RemoteBody(
        children: [
          AcDisplay(state: state),
          row(112, [
            RemoteButton(
              label: 'Dereceyi azalt',
              icon: Icons.remove,
              iconOnly: true,
              iconSize: 60,
              haptics: haptics,
              onPressed: _changeTemperature(-1),
            ),
            RemoteButton(
              label: 'Aç / Kapat',
              icon: Icons.power_settings_new,
              iconSize: 48,
              background: powerKeyColor,
              foreground: Colors.white,
              haptics: haptics,
              onPressed: () => _change(state.copyWith(power: !state.power)),
            ),
            RemoteButton(
              label: 'Dereceyi artır',
              icon: Icons.add,
              iconOnly: true,
              iconSize: 60,
              haptics: haptics,
              onPressed: _changeTemperature(1),
            ),
          ]),
          row(50 + 68 * scale, [
            RemoteButton(
              label: 'Yukarı/Aşağı Üfleme',
              value: state.swingVertical ? 'Açık' : 'Kapalı',
              icon: Icons.swap_vert,
              haptics: haptics,
              onPressed: protocol.swingVertical
                  ? () => _change(
                      state.copyWith(swingVertical: !state.swingVertical),
                    )
                  : null,
            ),
            RemoteButton(
              label: 'Sağ/Sol Üfleme',
              value: state.swingHorizontal ? 'Açık' : 'Kapalı',
              icon: Icons.swap_horiz,
              haptics: haptics,
              onPressed: protocol.swingHorizontal
                  ? () => _change(
                      state.copyWith(swingHorizontal: !state.swingHorizontal),
                    )
                  : null,
            ),
          ]),
          row(50 + 48 * scale, [
            RemoteButton(
              label: 'Mod',
              value: state.mode.label,
              icon: state.mode.icon,
              haptics: haptics,
              onPressed: () => _change(
                state.copyWith(mode: _next(AcMode.values, state.mode)),
              ),
            ),
            RemoteButton(
              label: 'Fan Hızı',
              value: state.fanSpeed.label,
              icon: Icons.air,
              haptics: haptics,
              onPressed: () => _change(
                state.copyWith(
                  fanSpeed: _next(AcFanSpeed.values, state.fanSpeed),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
