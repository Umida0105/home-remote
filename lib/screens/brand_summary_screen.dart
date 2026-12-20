import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/device_category.dart';
import '../services/haptics_service.dart';
import '../widgets/device_category_ui.dart';

/// Shown for a brand that the app has no codes for yet.
class BrandSummaryScreen extends StatelessWidget {
  const BrandSummaryScreen({
    super.key,
    required this.category,
    required this.brandName,
    this.hapticsService = const HapticsService(),
  });

  final DeviceCategory category;
  final String brandName;
  final HapticsService hapticsService;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(category.icon, size: 96, color: colors.primary),
                const SizedBox(height: 16),
                Text(
                  brandName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  category.label(l10n),
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.brandNotAdded,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, height: 1.4),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () {
                    hapticsService.tap();
                    Navigator.of(context).pop();
                  },
                  child: Text(l10n.chooseOtherBrand),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
