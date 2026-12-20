import 'package:material_ui/material_ui.dart';

import '../models/ir_profile.dart';
import '../services/haptics_service.dart';
import '../services/signal_sender.dart';
import '../widgets/device_category_ui.dart';
import '../widgets/remote_button.dart';
import '../widgets/signal_grid.dart';

/// Shows every key of a recorded remote, the power keys first.
class GenericRemoteScreen extends StatelessWidget {
  const GenericRemoteScreen({
    super.key,
    required this.brandName,
    required this.profile,
    required this.sender,
    this.hapticsService = const HapticsService(),
  });

  final String brandName;
  final IrProfile profile;
  final SignalSender sender;
  final HapticsService hapticsService;

  @override
  Widget build(BuildContext context) {
    final signals = profile.signals;
    return Scaffold(
      appBar: AppBar(title: Text('$brandName ${profile.category.label}')),
      body: RemoteBody(
        children: [
          SignalGrid(
            signals: [
              ...signals.where(SignalGrid.isPower),
              ...signals.where((signal) => !SignalGrid.isPower(signal)),
            ],
            onPressed: sender.send,
            haptics: hapticsService,
          ),
        ],
      ),
    );
  }
}
