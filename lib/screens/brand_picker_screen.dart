import 'package:material_ui/material_ui.dart';

import '../data/ir_database_service.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/brand_option.dart';
import '../models/device_category.dart';
import '../services/haptics_service.dart';
import '../services/ir_service.dart';
import '../services/remote_store.dart';
import '../widgets/device_category_ui.dart';
import 'brand_summary_screen.dart';
import 'pairing_wizard_screen.dart';

class BrandPickerScreen extends StatefulWidget {
  const BrandPickerScreen({
    super.key,
    required this.category,
    required this.databaseService,
    required this.remoteStore,
    this.irService = const IrService(),
    this.hapticsService = const HapticsService(),
  });

  final DeviceCategory category;
  final IrDatabaseService databaseService;
  final RemoteStore remoteStore;
  final IrService irService;
  final HapticsService hapticsService;

  @override
  State<BrandPickerScreen> createState() => _BrandPickerScreenState();
}

class _BrandPickerScreenState extends State<BrandPickerScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  var _query = '';
  List<BrandOption>? _options;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    _query = query;
    final options = await widget.databaseService.brandOptions(
      widget.category,
      query: query,
    );
    if (!mounted || query != _query) return;
    setState(() => _options = options);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _clear() {
    _controller.clear();
    _search('');
  }

  void _openBrand(BrandOption option) {
    widget.hapticsService.tap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => option.availability == BrandAvailability.missing
            ? BrandSummaryScreen(
                category: widget.category,
                brandName: option.brand.name,
                hapticsService: widget.hapticsService,
              )
            : PairingWizardScreen(
                category: widget.category,
                brand: option.brand,
                remoteStore: widget.remoteStore,
                irService: widget.irService,
                hapticsService: widget.hapticsService,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = _options;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.label(l10n))),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                controller: _controller,
                onChanged: _search,
                textInputAction: TextInputAction.search,
                textCapitalization: TextCapitalization.words,
                autocorrect: false,
                style: const TextStyle(fontSize: 20),
                decoration: InputDecoration(
                  hintText: widget.category.searchHint(l10n),
                  hintMaxLines: 3,
                  maintainHintSize: false,
                  prefixIcon: const Icon(Icons.search, size: 28),
                  suffixIcon: ValueListenableBuilder(
                    valueListenable: _controller,
                    builder: (_, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            onPressed: _clear,
                            tooltip: l10n.clearText,
                            icon: const Icon(Icons.close, size: 28),
                          ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: switch (options) {
                null => const Center(child: CircularProgressIndicator()),
                [] => const _NoMatch(),
                _ => _BrandList(
                  options: options,
                  grouped: _query.trim().isEmpty,
                  controller: _scrollController,
                  onSelected: _openBrand,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandList extends StatelessWidget {
  const _BrandList({
    required this.options,
    required this.grouped,
    required this.controller,
    required this.onSelected,
  });

  final List<BrandOption> options;
  final bool grouped;
  final ScrollController controller;
  final ValueChanged<BrandOption> onSelected;

  static String _groupOf(AppLocalizations l10n, BrandOption option) =>
      switch (option) {
        (availability: BrandAvailability.available, popular: true, brand: _) =>
          l10n.popularBrands,
        (availability: BrandAvailability.available, popular: false, brand: _) =>
          l10n.otherBrands,
        (availability: BrandAvailability.suggested, popular: _, brand: _) =>
          l10n.suggestedBrands,
        (availability: BrandAvailability.missing, popular: _, brand: _) =>
          l10n.upcomingBrands,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = <Widget>[];
    String? group;
    for (final option in options) {
      if (grouped && _groupOf(l10n, option) != group) {
        group = _groupOf(l10n, option);
        items.add(_GroupTitle(group));
      }
      items.add(_BrandTile(option: option, onTap: () => onSelected(option)));
    }
    return ListView.builder(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: items.length,
      itemBuilder: (_, index) => items[index],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile({required this.option, required this.onTap});

  final BrandOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final note = switch (option.availability) {
      BrandAvailability.available => null,
      BrandAvailability.suggested => l10n.trySuggested,
      BrandAvailability.missing => l10n.notAddedYet,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          minTileHeight: 68,
          title: Text(
            option.brand.name,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: note == null
              ? null
              : Text(
                  note,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 16,
                  ),
                ),
          trailing: Icon(
            Icons.chevron_right,
            size: 32,
            color: colors.onSurface,
          ),
        ),
      ),
    );
  }
}

class _NoMatch extends StatelessWidget {
  const _NoMatch();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Text(
        AppLocalizations.of(context).brandNotFound,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, height: 1.4),
      ),
    );
  }
}
