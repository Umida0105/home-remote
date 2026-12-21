import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/ir_signal.dart';
import '../services/haptics_service.dart';
import '../services/signal_sender.dart';

/// Sends [signal] from a remote screen and says so when the phone could not.
Future<void> sendWithFeedback(
  BuildContext context,
  IrSignal signal, {
  required SignalSender sender,
  required HapticsService haptics,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).sendFailed;
  if (await sender.send(signal)) return;
  haptics.error();
  if (!messenger.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
