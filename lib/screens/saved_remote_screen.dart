import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/device_category.dart';
import '../models/pairing_candidate.dart';
import '../models/saved_remote.dart';
import '../services/haptics_service.dart';
import '../services/remote_store.dart';
import '../services/signal_sender.dart';
import 'ac_remote_screen.dart';
import 'generic_remote_screen.dart';
import 'tv_remote_screen.dart';

/// The remote control screen that fits [candidate], under the name of [remote].
class SavedRemoteScreen extends StatelessWidget {
  const SavedRemoteScreen({
    super.key,
    required this.remote,
    required this.candidate,
    required this.store,
    required this.sender,
    this.hapticsService = const HapticsService(),
  });

  final SavedRemote remote;
  final PairingCandidate candidate;
  final RemoteStore store;
  final SignalSender sender;
  final HapticsService hapticsService;

  @override
  Widget build(BuildContext context) {
    final title = remote.displayName(AppLocalizations.of(context));
    return switch (candidate) {
      AcCandidate(:final protocol) => AcRemoteScreen(
        brandName: remote.brandName,
        title: title,
        protocol: protocol,
        sender: sender,
        initialState: remote.acState,
        lastSent: remote.poweredAcState,
        onChanged: (state, lastSent) =>
            store.setAcState(remote.id, state, lastSent),
        hapticsService: hapticsService,
      ),
      ProfileCandidate(:final profile)
          when profile.category == DeviceCategory.tv =>
        TvRemoteScreen(
          brandName: remote.brandName,
          title: title,
          profile: profile,
          sender: sender,
          hapticsService: hapticsService,
        ),
      ProfileCandidate(:final profile) => GenericRemoteScreen(
        brandName: remote.brandName,
        title: title,
        profile: profile,
        sender: sender,
        hapticsService: hapticsService,
      ),
    };
  }
}
