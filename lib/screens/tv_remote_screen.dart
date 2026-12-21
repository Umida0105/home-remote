import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/remote_keys.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/ir_profile.dart';
import '../models/ir_signal.dart';
import '../services/haptics_service.dart';
import '../services/signal_sender.dart';
import '../widgets/direction_ring.dart';
import '../widgets/remote_button.dart';
import '../widgets/send_feedback.dart';
import '../widgets/signal_grid.dart';

class TvRemoteScreen extends StatefulWidget {
  const TvRemoteScreen({
    super.key,
    required this.brandName,
    required this.profile,
    required this.sender,
    this.title,
    this.hapticsService = const HapticsService(),
  });

  final String brandName;

  /// The name of a saved remote.
  final String? title;
  final IrProfile profile;
  final SignalSender sender;
  final HapticsService hapticsService;

  @override
  State<TvRemoteScreen> createState() => _TvRemoteScreenState();
}

class _TvRemoteScreenState extends State<TvRemoteScreen> {
  static const _mainKeys = [
    RemoteKey.mute,
    RemoteKey.up,
    RemoteKey.down,
    RemoteKey.left,
    RemoteKey.right,
    RemoteKey.ok,
    RemoteKey.volumeUp,
    RemoteKey.volumeDown,
    RemoteKey.channelUp,
    RemoteKey.channelDown,
    RemoteKey.back,
    RemoteKey.home,
    RemoteKey.source,
  ];

  late final _keys = RemoteKeyMap(widget.profile);
  late final _hasDigits = RemoteKey.digits.any((key) => _keys[key] != null);
  late final _otherSignals = _keys.except([
    ..._keys.power,
    for (final key in [..._mainKeys, ...RemoteKey.digits]) ?_keys[key],
  ]);
  var _powerPresses = 0;

  void _sendSignal(IrSignal signal) => sendWithFeedback(
    context,
    signal,
    sender: widget.sender,
    haptics: widget.hapticsService,
  );

  VoidCallback? _send(RemoteKey key) => switch (_keys[key]) {
    null => null,
    final signal => () => _sendSignal(signal),
  };

  void _togglePower() {
    final signals = _keys.power;
    _sendSignal(signals[_powerPresses++ % signals.length]);
  }

  void _openOtherKeys() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 484),
      builder: (_) => _OtherKeys(
        digits: _hasDigits
            ? [for (final key in RemoteKey.digits) _send(key)]
            : null,
        signals: _otherSignals,
        onPressed: _sendSignal,
        haptics: widget.hapticsService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const rockerWidth = 68.0;
    final haptics = widget.hapticsService;

    Widget key(String label, IconData icon, RemoteKey key) => Expanded(
      child: RemoteButton(
        label: label,
        icon: icon,
        haptics: haptics,
        onPressed: _send(key),
      ),
    );

    Widget rocker(String label, RemoteKey up, RemoteKey down) => SizedBox(
      width: rockerWidth,
      child: _Rocker(
        label: label,
        haptics: haptics,
        onUp: _send(up),
        onDown: _send(down),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? l10n.deviceTitle(widget.brandName, l10n.deviceTv),
        ),
      ),
      body: RemoteBody(
        children: [
          SizedBox(
            height: 92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(
                  child: RemoteButton(
                    label: l10n.power,
                    icon: Icons.power_settings_new,
                    iconSize: 38,
                    background: powerKeyColor,
                    foreground: Colors.white,
                    haptics: haptics,
                    onPressed: _keys.power.isEmpty ? null : _togglePower,
                  ),
                ),
                key(l10n.mute, Icons.volume_off, RemoteKey.mute),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (_, constraints) {
              final ring = (constraints.maxWidth - 2 * rockerWidth - 16).clamp(
                120.0,
                280.0,
              );
              return SizedBox(
                height: math.max(ring, 230),
                child: Row(
                  // Volume is on the left in every language, as on real remotes.
                  textDirection: TextDirection.ltr,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    rocker(
                      l10n.volume,
                      RemoteKey.volumeUp,
                      RemoteKey.volumeDown,
                    ),
                    Center(
                      child: DirectionRing(
                        size: ring,
                        haptics: haptics,
                        onUp: _send(RemoteKey.up),
                        onDown: _send(RemoteKey.down),
                        onLeft: _send(RemoteKey.left),
                        onRight: _send(RemoteKey.right),
                        onOk: _send(RemoteKey.ok),
                      ),
                    ),
                    rocker(
                      l10n.channel,
                      RemoteKey.channelUp,
                      RemoteKey.channelDown,
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(
            height: 84,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                key(l10n.back, Icons.arrow_back, RemoteKey.back),
                key(l10n.mainMenu, Icons.home, RemoteKey.home),
                key(l10n.source, Icons.input, RemoteKey.source),
              ],
            ),
          ),
          SizedBox(
            height: 76,
            child: RemoteButton(
              label: l10n.moreKeys,
              icon: Icons.dialpad,
              fontSize: 20,
              haptics: haptics,
              onPressed: _hasDigits || _otherSignals.isNotEmpty
                  ? _openOtherKeys
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// A vertical pair of keys that raise and lower one setting.
class _Rocker extends StatelessWidget {
  const _Rocker({
    required this.label,
    required this.haptics,
    required this.onUp,
    required this.onDown,
  });

  final String label;
  final HapticsService haptics;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context) {
    Widget key(String sign, IconData icon, VoidCallback? onPressed) => Expanded(
      child: RemoteButton(
        label: '$label $sign',
        icon: icon,
        iconOnly: true,
        iconSize: 40,
        haptics: haptics,
        onPressed: onPressed,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        key('+', Icons.add, onUp),
        SizedBox(
          height: 34,
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
        key('–', Icons.remove, onDown),
      ],
    );
  }
}

class _OtherKeys extends StatelessWidget {
  const _OtherKeys({
    required this.digits,
    required this.signals,
    required this.onPressed,
    required this.haptics,
  });

  /// The actions for 0 to 9, or null for a remote without number keys.
  final List<VoidCallback?>? digits;
  final List<IrSignal> signals;
  final ValueChanged<IrSignal> onPressed;
  final HapticsService haptics;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (digits case final digits?)
            for (final row in const [
              [1, 2, 3],
              [4, 5, 6],
              [7, 8, 9],
              [null, 0, null],
            ])
              SizedBox(
                height: 64,
                child: Row(
                  // Number keys run from left to right in every language.
                  textDirection: TextDirection.ltr,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    for (final number in row)
                      Expanded(
                        child: number == null
                            ? const SizedBox.shrink()
                            : RemoteButton(
                                label: '$number',
                                fontSize: 30,
                                haptics: haptics,
                                onPressed: digits[number],
                              ),
                      ),
                  ],
                ),
              ),
          SignalGrid(signals: signals, onPressed: onPressed, haptics: haptics),
        ],
      ),
    );
  }
}
