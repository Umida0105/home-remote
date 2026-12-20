import 'brand.dart';

enum BrandAvailability { available, suggested, missing }

/// A brand as offered for one device category.
typedef BrandOption = ({
  Brand brand,
  BrandAvailability availability,
  bool popular,
});
