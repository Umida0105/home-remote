import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/services/ir_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = IrService();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  void mockChannel(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(IrService.channel, (call) async {
      calls.add(call);
      return handler(call);
    });
  }

  setUp(() => calls = []);
  tearDown(() => messenger.setMockMethodCallHandler(IrService.channel, null));

  test('hasIrEmitter returns the platform value', () async {
    mockChannel((_) => true);
    expect(await service.hasIrEmitter(), isTrue);
    expect(calls.single.method, 'hasIrEmitter');
  });

  test('missing platform implementation means no IR', () async {
    expect(await service.hasIrEmitter(), isFalse);
    expect(await service.getCarrierFrequencies(), isEmpty);
    expect(await service.transmit(38000, [9000, 4500]), isFalse);
  });

  test('getCarrierFrequencies pairs min and max values', () async {
    mockChannel((_) => Int32List.fromList([30000, 30000, 36000, 40000]));
    expect(await service.getCarrierFrequencies(), const [
      IrFrequencyRange(30000, 30000),
      IrFrequencyRange(36000, 40000),
    ]);
  });

  test('transmit sends frequency and an Int32List pattern', () async {
    mockChannel((_) => true);
    expect(await service.transmit(38000, [9000, 4500, 560]), isTrue);
    expect(calls.single.method, 'transmit');
    final arguments = calls.single.arguments as Map<Object?, Object?>;
    expect(arguments['frequency'], 38000);
    expect(arguments['pattern'], isA<Int32List>());
    expect(arguments['pattern'], [9000, 4500, 560]);
  });

  test('transmit accepts a pattern of exactly two seconds', () async {
    mockChannel((_) => true);
    expect(await service.transmit(38000, [1000000, 1000000]), isTrue);
  });

  final invalid = <String, (int, List<int>)>{
    'zero frequency': (0, [560]),
    'negative frequency': (-38000, [560]),
    'frequency beyond 32 bits': (0x80000000, [560]),
    'empty pattern': (38000, []),
    'zero duration': (38000, [560, 0]),
    'negative duration': (38000, [560, -1]),
    'pattern longer than two seconds': (38000, [1000000, 1000001]),
  };
  for (final MapEntry(key: name, value: (frequency, pattern))
      in invalid.entries) {
    test('transmit rejects $name without calling the platform', () async {
      mockChannel((_) => true);
      expect(await service.transmit(frequency, pattern), isFalse);
      expect(calls, isEmpty);
    });
  }

  test('transmit returns false when the platform fails', () async {
    mockChannel((_) => false);
    expect(await service.transmit(38000, [560]), isFalse);
    mockChannel((_) => throw PlatformException(code: 'error'));
    expect(await service.transmit(38000, [560]), isFalse);
  });
}
