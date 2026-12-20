import 'package:material_ui/material_ui.dart';

import '../core/key_labels.dart';
import '../core/remote_keys.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/ac_state.dart';
import '../models/brand.dart';
import '../models/device_category.dart';
import '../models/pairing_candidate.dart';
import '../services/ac_encoder_service.dart';
import '../services/haptics_service.dart';
import '../services/ir_service.dart';
import '../services/signal_sender.dart';
import '../widgets/device_category_ui.dart';
import '../widgets/remote_button.dart';
import 'ac_remote_screen.dart';
import 'generic_remote_screen.dart';
import 'tv_remote_screen.dart';

/// Tries the codes of a brand one by one until the device reacts.
class PairingWizardScreen extends StatefulWidget {
  const PairingWizardScreen({
    super.key,
    required this.category,
    required this.brand,
    this.irService = const IrService(),
    this.hapticsService = const HapticsService(),
  });

  final DeviceCategory category;
  final Brand brand;
  final IrService irService;
  final HapticsService hapticsService;

  @override
  State<PairingWizardScreen> createState() => _PairingWizardScreenState();
}

class _PairingWizardScreenState extends State<PairingWizardScreen> {
  static const _acEncoder = AcEncoderService();

  late final _sender = SignalSender(widget.irService);
  late final _candidates = PairingCandidate.of(widget.brand, widget.category);
  var _index = 0;

  /// Test presses for the current candidate.
  var _presses = 0;
  AcState? _lastAcState;
  var _sendFailed = false;

  Future<void> _test(PairingCandidate candidate) async {
    final press = _presses++;
    final bool sent;
    switch (candidate) {
      case AcCandidate(:final protocol):
        final state = AcState(power: press.isEven);
        final previous = _lastAcState;
        _lastAcState = state;
        sent = await _sender.send(
          _acEncoder.encode(protocol, state, previous: previous),
        );
      case ProfileCandidate(:final profile):
        final signals = RemoteKeyMap(profile).test;
        sent = await _sender.send(signals[press % signals.length]);
    }
    if (mounted) setState(() => _sendFailed = !sent);
  }

  void _goTo(int index) => setState(() {
    _index = index;
    _presses = 0;
    _lastAcState = null;
  });

  void _openRemote(PairingCandidate candidate) {
    final brandName = widget.brand.name;
    final haptics = widget.hapticsService;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => switch (candidate) {
          AcCandidate(:final protocol) => AcRemoteScreen(
            brandName: brandName,
            protocol: protocol,
            sender: _sender,
            lastSent: _lastAcState,
            hapticsService: haptics,
          ),
          ProfileCandidate(:final profile)
              when profile.category == DeviceCategory.tv =>
            TvRemoteScreen(
              brandName: brandName,
              profile: profile,
              sender: _sender,
              hapticsService: haptics,
            ),
          ProfileCandidate(:final profile) => GenericRemoteScreen(
            brandName: brandName,
            profile: profile,
            sender: _sender,
            hapticsService: haptics,
          ),
        },
      ),
    );
  }

  static String _testLabel(AppLocalizations l10n, PairingCandidate candidate) {
    if (candidate case ProfileCandidate(:final profile)) {
      final keys = RemoteKeyMap(profile);
      if (keys.power.isEmpty) {
        return l10n.testKey(keyLabel(l10n, keys.test.first.name));
      }
    }
    return l10n.testPower;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.deviceTitle(widget.brand.name, widget.category.label(l10n)),
        ),
      ),
      body: RemoteBody(
        children: _index < _candidates.length
            ? _buildTest(context, _candidates[_index])
            : _buildNothingLeft(context),
      ),
    );
  }

  List<Widget> _buildTest(BuildContext context, PairingCandidate candidate) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final haptics = widget.hapticsService;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return [
      Text(
        l10n.pointPhone,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, height: 1.35),
      ),
      SizedBox(
        height: 220,
        child: RemoteButton(
          label: _testLabel(l10n, candidate),
          icon: Icons.power_settings_new,
          iconSize: 88,
          fontSize: 28,
          background: colors.primary,
          foreground: colors.onPrimary,
          haptics: haptics,
          onPressed: () => _test(candidate),
        ),
      ),
      if (_sendFailed)
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.sendFailed,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.error,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      if (_candidates.length > 1)
        Text(
          l10n.attempt(_index + 1, _candidates.length),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 18),
        ),
      Semantics(
        header: true,
        child: Text(
          l10n.didItWork,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
      ),
      SizedBox(
        height: 52 + 28 * scale,
        child: RemoteButton(
          label: l10n.itWorked,
          icon: Icons.check,
          fontSize: 22,
          background: const Color(0xFF1B6E32),
          foreground: Colors.white,
          haptics: haptics,
          onPressed: () => _openRemote(candidate),
        ),
      ),
      SizedBox(
        height: 32 + 52 * scale,
        child: RemoteButton(
          label: l10n.itDidNotWork,
          fontSize: 20,
          haptics: haptics,
          onPressed: () => _goTo(_index + 1),
        ),
      ),
    ];
  }

  List<Widget> _buildNothingLeft(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return [
      const SizedBox(height: 16),
      Icon(widget.category.icon, size: 96, color: colors.primary),
      Text(
        l10n.nothingLeft,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
      Text(
        l10n.nothingLeftHint,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, height: 1.4),
      ),
      SizedBox(
        height: 80,
        child: RemoteButton(
          label: l10n.startAgain,
          fontSize: 22,
          background: colors.primary,
          foreground: colors.onPrimary,
          haptics: widget.hapticsService,
          onPressed: () => _goTo(0),
        ),
      ),
      SizedBox(
        height: 80,
        child: RemoteButton(
          label: l10n.chooseOtherBrand,
          fontSize: 22,
          haptics: widget.hapticsService,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    ];
  }
}
