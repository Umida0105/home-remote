import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/ir_encoder.dart';
import 'package:home_remote/core/text_search.dart';
import 'package:home_remote/data/ac_brand_protocols.dart';
import 'package:home_remote/data/ir_database_service.dart';
import 'package:home_remote/data/popular_brands.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/brand_option.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/services/ir_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = IrDatabaseService();

  Future<List<String>> search(
    String query, {
    DeviceCategory? category,
  }) async => [
    for (final brand in await service.searchBrands(query, category: category))
      brand.name,
  ];

  test('loads brands once', () async {
    final brands = await service.loadBrands();
    expect(brands, isNotEmpty);
    expect(await service.loadBrands(), same(brands));
  });

  test('every category has brands that support it', () async {
    for (final category in DeviceCategory.values) {
      final brands = await service.brandsIn(category);
      expect(brands, isNotEmpty, reason: category.name);
      for (final brand in brands) {
        expect(brand.supports(category), isTrue);
      }
    }
  });

  test('every bundled signal can be transmitted', () async {
    for (final brand in await service.loadBrands()) {
      for (final profile in brand.profiles) {
        expect(profile.signals, isNotEmpty);
        for (final signal in profile.signals) {
          final result = encodeIrSignal(signal, toggle: true);
          expect(
            IrService.isValidTransmission(result.frequency, result.pattern),
            isTrue,
            reason: '${brand.name} ${profile.model} ${signal.name}',
          );
        }
      }
    }
  });

  final queries = {
    'arclik': 'Arçelik',
    'ARÇELİK': 'Arçelik',
    'arcelik': 'Arçelik',
    'samsng': 'Samsung',
    'smasung': 'Samsung',
    'sams': 'Samsung',
    'vestl': 'Vestel',
    'philps': 'Philips',
    'PHİLİPS': 'Philips',
    'panasonik': 'Panasonic',
    'mitsubshi': 'Mitsubishi',
    'harman-kardon': 'Harman Kardon',
    'sonnenkonig': 'Sonnenkönig',
    'lg': 'LG',
  };
  for (final MapEntry(key: query, value: expected) in queries.entries) {
    test('"$query" finds $expected first', () async {
      expect((await search(query)).first, expected);
    });
  }

  test('exact matches hide typo matches', () async {
    expect(await search('sony'), ['Sony']);
  });

  test('brands without codes are found but marked as empty', () async {
    final brand = (await service.searchBrands('arclik')).first;
    expect(brand.hasProfiles, isFalse);
    expect(brand.acProtocols, isEmpty);
    expect(brand.suggestedAcProtocols, contains(AcProtocol.coolix));
  });

  test('brands with an AC protocol are supported AC brands', () async {
    final names = [
      for (final brand in await service.brandsIn(DeviceCategory.ac)) brand.name,
    ];
    expect(names, containsAll(acBrandProtocols.keys));
    expect(names, isNot(contains('Arçelik')));

    final vestel = (await service.searchBrands(
      'vestl',
      category: DeviceCategory.ac,
    )).single;
    expect(vestel.hasProfiles, isTrue);
    expect(vestel.acProtocols, [AcProtocol.vestel]);
  });

  test('AC brands are not duplicated under another spelling', () async {
    final names = [for (final brand in await service.loadBrands()) brand.name];
    expect(names.map(normalizeForSearch).toSet(), hasLength(names.length));
  });

  test('search can be limited to a category', () async {
    expect(await search('samsng', category: DeviceCategory.tv), ['Samsung']);
    expect(await search('samsung', category: DeviceCategory.fan), isEmpty);
  });

  test('empty query lists all, unrelated query finds nothing', () async {
    expect(await search(' '), hasLength((await service.loadBrands()).length));
    expect(await search('qqqqqq'), isEmpty);
    expect(await search('!?'), isEmpty);
  });

  test('popular brands exist and are listed once per category', () async {
    final known = {for (final b in await service.loadBrands()) b.name};
    for (final category in DeviceCategory.values) {
      final popular = popularBrands[category]!;
      expect(known, containsAll(popular));
      final names = [
        for (final option in await service.brandOptions(category))
          option.brand.name,
      ];
      expect(names, containsAll(popular));
      expect(names.toSet(), hasLength(names.length));
    }
  });

  test('brand options go from available to missing', () async {
    for (final category in DeviceCategory.values) {
      final order = [
        for (final option in await service.brandOptions(category))
          option.availability.index,
      ];
      expect(order, [...order]..sort());
    }
  });

  test('an unusual brand is only offered when it is searched for', () async {
    final all = await service.brandOptions(DeviceCategory.tv);
    expect(all.map((option) => option.brand.name), isNot(contains('Dyson')));
    final found = await service.brandOptions(DeviceCategory.tv, query: 'dyson');
    expect(found.single.brand.name, 'Dyson');
    expect(found.single.availability, BrandAvailability.missing);
  });
}
