import 'package:material_ui/material_ui.dart';

import '../core/key_labels.dart';
import '../core/remote_keys.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/ir_signal.dart';
import '../services/haptics_service.dart';
import 'remote_button.dart';

/// Shows [signals] as equally sized keys.
class SignalGrid extends StatelessWidget {
  const SignalGrid({
    super.key,
    required this.signals,
    required this.onPressed,
    required this.haptics,
  });

  final List<IrSignal> signals;
  final ValueChanged<IrSignal> onPressed;
  final HapticsService haptics;

  static final _powerNames = {
    ...RemoteKey.power.aliases,
    ...RemoteKey.powerOn.aliases,
    ...RemoteKey.powerOff.aliases,
  };

  static bool isPower(IrSignal signal) =>
      _powerNames.contains(normalizeKeyName(signal.name));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: scale > 1.3 ? 2 : 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 40 + 40 * scale,
      ),
      itemCount: signals.length,
      itemBuilder: (_, index) {
        final signal = signals[index];
        final power = isPower(signal);
        return RemoteButton(
          label: keyLabel(l10n, signal.name),
          icon: power ? Icons.power_settings_new : null,
          background: power ? powerKeyColor : null,
          foreground: power ? Colors.white : null,
          haptics: haptics,
          onPressed: () => onPressed(signal),
        );
      },
    );
  }
}
