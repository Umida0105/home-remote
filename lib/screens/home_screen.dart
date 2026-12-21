import 'package:material_ui/material_ui.dart';

import '../core/app_licenses.dart';
import '../data/ir_database_service.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/device_category.dart';
import '../models/saved_remote.dart';
import '../services/haptics_service.dart';
import '../services/ir_service.dart';
import '../services/locale_service.dart';
import '../services/remote_store.dart';
import '../widgets/device_category_ui.dart';
import '../widgets/language_picker.dart';
import '../widgets/saved_remote_tile.dart';
import 'brand_picker_screen.dart';
import 'saved_remote_screen.dart';

const _categories = [
  DeviceCategory.tv,
  DeviceCategory.ac,
  DeviceCategory.audio,
  DeviceCategory.projector,
  DeviceCategory.fan,
  DeviceCategory.led,
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.databaseService,
    required this.localeService,
    required this.remoteStore,
    this.irService = const IrService(),
    this.hapticsService = const HapticsService(),
  });

  final IrDatabaseService databaseService;
  final LocaleService localeService;
  final RemoteStore remoteStore;
  final IrService irService;
  final HapticsService hapticsService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _hasEmitter = true;

  /// True while a saved remote is being read, so that it only opens once.
  var _opening = false;

  @override
  void initState() {
    super.initState();
    _checkEmitter();
  }

  Future<void> _checkEmitter() async {
    final hasEmitter = await widget.irService.hasIrEmitter();
    if (mounted) setState(() => _hasEmitter = hasEmitter);
  }

  void _openCategory(DeviceCategory category) {
    widget.hapticsService.tap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BrandPickerScreen(
          category: category,
          databaseService: widget.databaseService,
          remoteStore: widget.remoteStore,
          irService: widget.irService,
          hapticsService: widget.hapticsService,
        ),
      ),
    );
  }

  Future<void> _openRemote(SavedRemote remote) async {
    if (_opening) return;
    _opening = true;
    widget.hapticsService.tap();
    final candidate = remote.candidateIn(
      await widget.databaseService.loadBrands(),
    );
    _opening = false;
    if (!mounted) return;
    if (candidate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).remoteUnavailable)),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SavedRemoteScreen(
          remote: remote,
          candidate: candidate,
          store: widget.remoteStore,
          sender: widget.remoteStore.senderFor(remote.id, widget.irService),
          hapticsService: widget.hapticsService,
        ),
      ),
    );
  }

  Widget _heading(String text) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  /// The first heading of the screen, next to the language button.
  Widget _topBar(String text) => SliverPadding(
    padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 20),
    sliver: SliverToBoxAdapter(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _heading(text),
            ),
          ),
          LanguageButton(
            localeService: widget.localeService,
            haptics: widget.hapticsService,
          ),
        ],
      ),
    ),
  );

  void _openLicenses() {
    widget.hapticsService.tap();
    showLicensePage(
      context: context,
      applicationName: AppLocalizations.of(context).appTitle,
      applicationLegalese: appLegalese,
    );
  }

  List<Widget> _savedRemotes(List<SavedRemote> remotes) {
    final l10n = AppLocalizations.of(context);
    return [
      _topBar(l10n.savedRemotes),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: remotes.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, index) {
            final remote = remotes[index];
            return SavedRemoteTile(
              key: ValueKey(remote.id),
              remote: remote,
              store: widget.remoteStore,
              haptics: widget.hapticsService,
              onTap: () => _openRemote(remote),
            );
          },
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
        sliver: SliverToBoxAdapter(child: _heading(l10n.homeQuestion)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final columns = textScaler.scale(10) > 13
        ? 1
        : (size.width ~/ 180).clamp(2, 3);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            if (!_hasEmitter) const SliverToBoxAdapter(child: _NoEmitterNote()),
            ValueListenableBuilder(
              valueListenable: widget.remoteStore,
              builder: (context, remotes, _) => SliverMainAxisGroup(
                slivers: remotes.isEmpty
                    ? [_topBar(AppLocalizations.of(context).homeQuestion)]
                    : _savedRemotes(remotes),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 104 + textScaler.scale(56),
                ),
                itemCount: _categories.length,
                itemBuilder: (_, index) => _CategoryCard(
                  category: _categories[index],
                  onTap: () => _openCategory(_categories[index]),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: TextButton(
                    onPressed: _openLicenses,
                    child: Text(
                      MaterialLocalizations.of(context).viewLicensesButtonLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoEmitterNote extends StatelessWidget {
  const _NoEmitterNote();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      color: colors.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: colors.onSurface, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context).noInfrared,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final DeviceCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(category.icon, size: 56, color: colors.primary),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  category.label(AppLocalizations.of(context)),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
