import 'package:material_ui/material_ui.dart';

import '../data/ir_database_service.dart';
import '../models/brand_option.dart';
import '../models/device_category.dart';
import '../services/haptics_service.dart';
import '../services/ir_service.dart';
import '../widgets/device_category_ui.dart';
import 'brand_summary_screen.dart';
import 'pairing_wizard_screen.dart';

class BrandPickerScreen extends StatefulWidget {
  const BrandPickerScreen({
    super.key,
    required this.category,
    required this.databaseService,
    this.irService = const IrService(),
    this.hapticsService = const HapticsService(),
  });

  final DeviceCategory category;
  final IrDatabaseService databaseService;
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
                irService: widget.irService,
                hapticsService: widget.hapticsService,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.label)),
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
                  hintText: widget.category.searchHint,
                  hintMaxLines: 3,
                  maintainHintSize: false,
                  prefixIcon: const Icon(Icons.search, size: 28),
                  suffixIcon: ValueListenableBuilder(
                    valueListenable: _controller,
                    builder: (_, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            onPressed: _clear,
                            tooltip: 'Yazıyı sil',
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

  static String _groupOf(BrandOption option) => switch (option) {
    (availability: BrandAvailability.available, popular: true, brand: _) =>
      'Sık aranan markalar',
    (availability: BrandAvailability.available, popular: false, brand: _) =>
      'Diğer markalar',
    (availability: BrandAvailability.suggested, popular: _, brand: _) =>
      'Deneyebileceğiniz markalar',
    (availability: BrandAvailability.missing, popular: _, brand: _) =>
      'Yakında eklenecek markalar',
  };

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    String? group;
    for (final option in options) {
      if (grouped && _groupOf(option) != group) {
        group = _groupOf(option);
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
    final note = switch (option.availability) {
      BrandAvailability.available => null,
      BrandAvailability.suggested => 'Önerilen kodları dene',
      BrandAvailability.missing => 'Henüz eklenmedi',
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
    return const SingleChildScrollView(
      padding: EdgeInsets.all(24),
      child: Text(
        'Bu markayı bulamadık. Cihazın üzerinde yazan marka adını '
        'kontrol edip tekrar yazın.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, height: 1.4),
      ),
    );
  }
}
