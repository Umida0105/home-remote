import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/text_search.dart';
import '../models/brand.dart';
import '../models/brand_option.dart';
import '../models/device_category.dart';
import '../models/ir_profile.dart';
import 'ac_brand_protocols.dart';
import 'popular_brands.dart';

class IrDatabaseService {
  IrDatabaseService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const assetPath = 'assets/data/ir_db.json';

  final AssetBundle _bundle;
  Future<List<Brand>>? _brands;

  /// All brands, sorted by name. The asset is read only once.
  Future<List<Brand>> loadBrands() => _brands ??= _load();

  Future<List<Brand>> brandsIn(DeviceCategory category) async => [
    for (final brand in await loadBrands())
      if (brand.supports(category)) brand,
  ];

  /// Finds brands by name, ignoring case, Turkish letters and small typos.
  ///
  /// Without a [category] the result can include brands that have no profiles.
  Future<List<Brand>> searchBrands(
    String query, {
    DeviceCategory? category,
  }) async {
    final brands = category == null
        ? await loadBrands()
        : await brandsIn(category);
    return _match(query, brands);
  }

  /// Brands to offer for [category], the ones with codes first, then the ones
  /// that can only be tried, then the ones without codes.
  ///
  /// With an empty [query], popular brands come first in each group. A brand
  /// that is unusual for [category] is only returned when nothing else matches.
  Future<List<BrandOption>> brandOptions(
    DeviceCategory category, {
    String query = '',
  }) async {
    final popular = popularBrands[category] ?? const [];
    final all = await loadBrands();
    final usual = [
      for (final brand in all)
        if (brand.availabilityIn(category) != BrandAvailability.missing ||
            popular.contains(brand.name))
          brand,
    ];
    var matches = _match(query, usual);
    if (matches.isEmpty) matches = _match(query, all);
    if (query.trim().isEmpty) {
      matches = [
        for (final name in popular)
          ...matches.where((brand) => brand.name == name),
        ...matches.where((brand) => !popular.contains(brand.name)),
      ];
    }
    return [
      for (final availability in BrandAvailability.values)
        for (final brand in matches)
          if (brand.availabilityIn(category) == availability)
            (
              brand: brand,
              availability: availability,
              popular: popular.contains(brand.name),
            ),
    ];
  }

  List<Brand> _match(String query, List<Brand> brands) {
    final normalizedQuery = normalizeForSearch(query);
    if (normalizedQuery.isEmpty) {
      return query.trim().isEmpty ? brands : const [];
    }

    final matches = <({Brand brand, String name, int rank})>[];
    for (final brand in brands) {
      final name = normalizeForSearch(brand.name);
      final rank = searchRank(normalizedQuery, name);
      if (rank != null) matches.add((brand: brand, name: name, rank: rank));
    }
    if (matches.any((match) => match.rank < 10)) {
      matches.removeWhere((match) => match.rank >= 10);
    }
    matches.sort((a, b) {
      final byRank = a.rank.compareTo(b.rank);
      return byRank != 0 ? byRank : a.name.compareTo(b.name);
    });
    return [for (final match in matches) match.brand];
  }

  Future<List<Brand>> _load() async {
    final json = jsonDecode(
      await _bundle.loadString(assetPath, cache: false),
    ) as Map<String, dynamic>;
    final profiles = {
      for (final name in [
        ...acBrandProtocols.keys,
        ...suggestedAcBrandProtocols.keys,
      ])
        name: const <IrProfile>[],
      for (final brand
          in (json['brands'] as List<dynamic>).cast<Map<String, dynamic>>())
        brand['name'] as String: [
          for (final profile in brand['profiles'] as List<dynamic>)
            IrProfile.fromJson(profile as Map<String, dynamic>),
        ],
    };
    final brands = [
      for (final MapEntry(key: name, value: profiles) in profiles.entries)
        Brand(
          name: name,
          profiles: profiles,
          acProtocols: acBrandProtocols[name] ?? const [],
          suggestedAcProtocols: suggestedAcBrandProtocols[name] ?? const [],
        ),
    ];
    return brands..sort(
      (a, b) =>
          normalizeForSearch(a.name).compareTo(normalizeForSearch(b.name)),
    );
  }
}
