import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/ac_protocol.dart';
import '../models/ac_state.dart';
import '../services/ac_encoder_service.dart';
import '../services/haptics_service.dart';
import '../services/signal_sender.dart';
import '../widgets/ac_display.dart';
import '../widgets/ac_state_ui.dart';
import '../widgets/remote_button.dart';
import '../widgets/send_feedback.dart';

class AcRemoteScreen extends StatefulWidget {
  const AcRemoteScreen({
    super.key,
    required this.brandName,
    required this.protocol,
    required this.sender,
    this.lastSent,
    this.initialState,
    this.onChanged,
    this.title,
    this.encoder = const AcEncoderService(),
    this.hapticsService = const HapticsService(),
  });

  final String brandName;
  final AcProtocol protocol;
  final SignalSender sender;

  /// The last state that was sent with the power on, if known.
  final AcState? lastSent;

  /// What to show at first, [lastSent] by default.
  final AcState? initialState;

  /// Called after each key press with the shown state and the new [lastSent].
  final void Function(AcState state, AcState? lastSent)? onChanged;

  /// The name of a saved remote.
  final String? title;
  final AcEncoderService encoder;
  final HapticsService hapticsService;

  @override
  State<AcRemoteScreen> createState() => _AcRemoteScreenState();
}

class _AcRemoteScreenState extends State<AcRemoteScreen> {
  late var _state = widget.initialState ?? widget.lastSent ?? AcState();

  /// See [AcEncoderService.encode].
  late var _lastPoweredState = widget.lastSent;

  void _change(AcState state) {
    setState(() => _state = state);
    sendWithFeedback(
      context,
      widget.encoder.encode(
        widget.protocol,
        state,
        previous: _lastPoweredState,
      ),
      sender: widget.sender,
      haptics: widget.hapticsService,
    );
    if (state.power) _lastPoweredState = state;
    widget.onChanged?.call(state, _lastPoweredState);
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
    final l10n = AppLocalizations.of(context);
    final haptics = widget.hapticsService;
    final protocol = widget.protocol;
    final state = _state;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;

    Widget row(
      double height,
      List<Widget> children, {
      TextDirection? direction,
    }) => SizedBox(
      height: height,
      child: Row(
        textDirection: direction,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [for (final child in children) Expanded(child: child)],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? l10n.deviceTitle(widget.brandName, l10n.deviceAc),
        ),
      ),
      body: RemoteBody(
        children: [
          AcDisplay(state: state),
          // Minus is on the left in every language, as on real remotes.
          row(112, direction: TextDirection.ltr, [
            RemoteButton(
              label: l10n.temperatureDown,
              icon: Icons.remove,
              iconOnly: true,
              iconSize: 60,
              haptics: haptics,
              onPressed: _changeTemperature(-1),
            ),
            RemoteButton(
              label: l10n.powerToggle,
              icon: Icons.power_settings_new,
              iconSize: 48,
              background: powerKeyColor,
              foreground: Colors.white,
              haptics: haptics,
              onPressed: () => _change(state.copyWith(power: !state.power)),
            ),
            RemoteButton(
              label: l10n.temperatureUp,
              icon: Icons.add,
              iconOnly: true,
              iconSize: 60,
              haptics: haptics,
              onPressed: _changeTemperature(1),
            ),
          ]),
          row(50 + 68 * scale, [
            RemoteButton(
              label: l10n.swingVertical,
              value: state.swingVertical ? l10n.stateOn : l10n.stateOff,
              icon: Icons.swap_vert,
              haptics: haptics,
              onPressed: protocol.swingVertical
                  ? () => _change(
                      state.copyWith(swingVertical: !state.swingVertical),
                    )
                  : null,
            ),
            RemoteButton(
              label: l10n.swingHorizontal,
              value: state.swingHorizontal ? l10n.stateOn : l10n.stateOff,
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
              label: l10n.mode,
              value: state.mode.label(l10n),
              icon: state.mode.icon,
              haptics: haptics,
              onPressed: () => _change(
                state.copyWith(mode: _next(AcMode.values, state.mode)),
              ),
            ),
            RemoteButton(
              label: l10n.fanSpeed,
              value: state.fanSpeed.label(l10n),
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
