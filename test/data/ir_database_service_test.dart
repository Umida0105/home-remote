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
    DeviceCategory category = DeviceCategory.tv,
  }) async => [
    for (final option in await service.brandOptions(category, query: query))
      option.brand.name,
  ];

  test('loads brands once', () async {
    final brands = await service.loadBrands();
    expect(brands, isNotEmpty);
    expect(await service.loadBrands(), same(brands));
  });

  test('every category has brands that support it', () async {
    final brands = await service.loadBrands();
    for (final category in DeviceCategory.values) {
      expect(
        brands.where((brand) => brand.supports(category)),
        isNotEmpty,
        reason: category.name,
      );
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

  const ac = DeviceCategory.ac;
  const tv = DeviceCategory.tv;
  const audio = DeviceCategory.audio;
  const fan = DeviceCategory.fan;
  final queries = {
    'arclik': (ac, 'Arçelik'),
    'ARÇELİK': (ac, 'Arçelik'),
    'arcelik': (ac, 'Arçelik'),
    'samsng': (tv, 'Samsung'),
    'smasung': (tv, 'Samsung'),
    'sams': (tv, 'Samsung'),
    'vestl': (ac, 'Vestel'),
    'philps': (tv, 'Philips'),
    'PHİLİPS': (tv, 'Philips'),
    'panasonik': (audio, 'Panasonic'),
    'mitsubshi': (ac, 'Mitsubishi'),
    'harman-kardon': (audio, 'Harman Kardon'),
    'sonnenkonig': (fan, 'Sonnenkönig'),
    'lg': (tv, 'LG'),
  };
  for (final MapEntry(key: query, value: (category, expected))
      in queries.entries) {
    test('"$query" finds $expected first', () async {
      expect((await search(query, category: category)).first, expected);
    });
  }

  test('exact matches hide typo matches', () async {
    expect(await search('sony'), ['Sony']);
  });

  test('brands without confirmed codes are offered as suggestions', () async {
    final option = (await service.brandOptions(ac, query: 'arclik')).first;
    expect(option.availability, BrandAvailability.suggested);
    expect(option.brand.profiles, isEmpty);
    expect(option.brand.acProtocols, isEmpty);
    expect(option.brand.suggestedAcProtocols, contains(AcProtocol.coolix));
  });

  test('brands with an AC protocol are supported AC brands', () async {
    final names = [
      for (final option in await service.brandOptions(ac))
        if (option.availability == BrandAvailability.available)
          option.brand.name,
    ];
    expect(names, containsAll(acBrandProtocols.keys));
    expect(names, isNot(contains('Arçelik')));

    final vestel = (await service.brandOptions(ac, query: 'vestl')).single;
    expect(vestel.availability, BrandAvailability.available);
    expect(vestel.brand.acProtocols, [AcProtocol.vestel]);
  });

  test('AC brands are not duplicated under another spelling', () async {
    final names = [for (final brand in await service.loadBrands()) brand.name];
    expect(names.map(normalizeForSearch).toSet(), hasLength(names.length));
  });

  test('a brand of another category is marked as missing', () async {
    final option = (await service.brandOptions(fan, query: 'samsung')).single;
    expect(option.availability, BrandAvailability.missing);
  });

  test('empty query lists brands, unrelated query finds nothing', () async {
    expect(await search(' '), isNotEmpty);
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
