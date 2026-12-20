import 'ac_protocol.dart';
import 'brand.dart';
import 'device_category.dart';
import 'ir_profile.dart';

/// One set of codes that may fit the user's device.
sealed class PairingCandidate {
  const PairingCandidate();

  /// Everything worth trying for [brand], most likely first.
  static List<PairingCandidate> of(Brand brand, DeviceCategory category) => [
    if (category == DeviceCategory.ac)
      for (final protocol in {
        ...brand.acProtocols,
        ...brand.suggestedAcProtocols,
      })
        AcCandidate(protocol),
    for (final profile in brand.profilesIn(category)) ProfileCandidate(profile),
  ];
}

class AcCandidate extends PairingCandidate {
  const AcCandidate(this.protocol);

  final AcProtocol protocol;
}

class ProfileCandidate extends PairingCandidate {
  const ProfileCandidate(this.profile);

  final IrProfile profile;
}
