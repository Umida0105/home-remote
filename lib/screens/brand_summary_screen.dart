import 'package:material_ui/material_ui.dart';

import '../models/brand_option.dart';
import '../models/device_category.dart';
import '../widgets/device_category_ui.dart';

/// Placeholder until the remote control screens exist.
class BrandSummaryScreen extends StatelessWidget {
  const BrandSummaryScreen({
    super.key,
    required this.category,
    required this.brandName,
    required this.availability,
  });

  final DeviceCategory category;
  final String brandName;
  final BrandAvailability availability;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = switch (availability) {
      BrandAvailability.available =>
        'Bu marka destekleniyor. Kumandası yakında burada açılacak.',
      BrandAvailability.suggested =>
        'Bu marka için önerilen kodları yakında buradan deneyebileceksiniz.',
      BrandAvailability.missing => 'Bu marka henüz eklenmedi.',
    };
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
                Text(category.label, style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 24),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, height: 1.4),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Başka marka seç'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
