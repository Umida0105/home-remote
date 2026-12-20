import 'ac_protocol.dart';
import 'brand_option.dart';
import 'device_category.dart';
import 'ir_profile.dart';

class Brand {
  const Brand({
    required this.name,
    this.profiles = const [],
    this.acProtocols = const [],
    this.suggestedAcProtocols = const [],
  });

  final String name;

  /// Recorded remotes with one signal per button.
  final List<IrProfile> profiles;

  /// Air conditioner protocols that are documented for this brand.
  final List<AcProtocol> acProtocols;

  /// Unconfirmed air conditioner protocols that the user may try.
  final List<AcProtocol> suggestedAcProtocols;

  /// False for well-known brands that the app has no confirmed codes for yet.
  bool get hasProfiles => profiles.isNotEmpty || acProtocols.isNotEmpty;

  bool supports(DeviceCategory category) =>
      profiles.any((profile) => profile.category == category) ||
      (category == DeviceCategory.ac && acProtocols.isNotEmpty);

  BrandAvailability availabilityIn(DeviceCategory category) {
    if (supports(category)) return BrandAvailability.available;
    if (category == DeviceCategory.ac && suggestedAcProtocols.isNotEmpty) {
      return BrandAvailability.suggested;
    }
    return BrandAvailability.missing;
  }

  List<IrProfile> profilesIn(DeviceCategory category) => [
    for (final profile in profiles)
      if (profile.category == category) profile,
  ];
}
