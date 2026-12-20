import 'package:material_ui/material_ui.dart';

import '../data/ir_database_service.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/device_category.dart';
import '../services/haptics_service.dart';
import '../services/ir_service.dart';
import '../services/locale_service.dart';
import '../widgets/device_category_ui.dart';
import '../widgets/language_picker.dart';
import 'brand_picker_screen.dart';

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
    this.irService = const IrService(),
    this.hapticsService = const HapticsService(),
  });

  final IrDatabaseService databaseService;
  final LocaleService localeService;
  final IrService irService;
  final HapticsService hapticsService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _hasEmitter = true;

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
          irService: widget.irService,
          hapticsService: widget.hapticsService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 20),
              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Semantics(
                          header: true,
                          child: Text(
                            AppLocalizations.of(context).homeQuestion,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 28,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    LanguageButton(
                      localeService: widget.localeService,
                      haptics: widget.hapticsService,
                    ),
                  ],
                ),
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
