import 'package:flutter/foundation.dart';

import '../l10n/generated/app_localizations.dart';
import '../widgets/device_category_ui.dart';
import 'ac_protocol.dart';
import 'ac_state.dart';
import 'brand.dart';
import 'device_category.dart';
import 'pairing_candidate.dart';

/// A remote that worked for the user, kept on the phone.
///
/// It points to the codes by [protocol] or [model] instead of storing them.
@immutable
class SavedRemote {
  const SavedRemote({
    required this.id,
    required this.category,
    required this.brandName,
    this.protocol,
    this.model,
    this.customName,
    this.number = 1,
    this.acState,
    this.poweredAcState,
  }) : assert((protocol == null) != (model == null));

  /// Throws when [json] cannot be read, for example after the app has dropped
  /// a protocol.
  factory SavedRemote.fromJson(Map<String, dynamic> json) {
    AcState? state(String key) => switch (json[key]) {
      final Map<String, dynamic> value => AcState.fromJson(value),
      _ => null,
    };

    final protocol = json['protocol'] as String?;
    final model = json['model'] as String?;
    if ((protocol == null) == (model == null)) {
      throw const FormatException('Invalid saved remote');
    }
    return SavedRemote(
      id: json['id'] as int,
      category: DeviceCategory.fromId(json['category'] as String),
      brandName: json['brand'] as String,
      protocol: protocol == null ? null : AcProtocol.values.byName(protocol),
      model: model,
      customName: json['name'] as String?,
      number: json['number'] as int,
      acState: state('state'),
      poweredAcState: state('powered'),
    );
  }

  final int id;
  final DeviceCategory category;
  final String brandName;

  /// Set for an air conditioner protocol, otherwise [model] is set.
  final AcProtocol? protocol;

  /// The recorded remote of the brand.
  final String? model;

  /// The name that the user chose, or null for the name in the current
  /// language.
  final String? customName;

  /// Tells apart remotes that would have the same default name.
  final int number;

  /// What the air conditioner was last set to, and the last such state with the
  /// power on. See `AcRemoteScreen`.
  final AcState? acState;
  final AcState? poweredAcState;

  /// Such as "LG Air Conditioner".
  String defaultName(AppLocalizations l10n) {
    final name = l10n.deviceTitle(brandName, category.label(l10n));
    return number == 1 ? name : '$name $number';
  }

  String displayName(AppLocalizations l10n) => customName ?? defaultName(l10n);

  /// Whether this remote sends the codes of [candidate].
  bool uses(PairingCandidate candidate) => switch (candidate) {
    AcCandidate() => protocol == candidate.protocol,
    ProfileCandidate() => model == candidate.profile.model,
  };

  /// The codes of this remote, or null when [brands] no longer has them.
  PairingCandidate? candidateIn(List<Brand> brands) {
    if (protocol case final protocol?) return AcCandidate(protocol);
    for (final brand in brands) {
      if (brand.name != brandName) continue;
      for (final profile in brand.profilesIn(category)) {
        if (profile.model == model) return ProfileCandidate(profile);
      }
    }
    return null;
  }

  SavedRemote withName(String? customName, {required int number}) => _copy(
    customName: customName,
    number: number,
    acState: acState,
    poweredAcState: poweredAcState,
  );

  SavedRemote withAcState(AcState? acState, AcState? poweredAcState) => _copy(
    customName: customName,
    number: number,
    acState: acState,
    poweredAcState: poweredAcState,
  );

  SavedRemote _copy({
    required String? customName,
    required int number,
    required AcState? acState,
    required AcState? poweredAcState,
  }) => SavedRemote(
    id: id,
    category: category,
    brandName: brandName,
    protocol: protocol,
    model: model,
    customName: customName,
    number: number,
    acState: acState,
    poweredAcState: poweredAcState,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.name,
    'brand': brandName,
    'protocol': ?protocol?.name,
    'model': ?model,
    'name': ?customName,
    'number': number,
    'state': ?acState?.toJson(),
    'powered': ?poweredAcState?.toJson(),
  };
}
