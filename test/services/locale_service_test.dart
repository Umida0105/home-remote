import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/services/locale_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  String? stored;

  setUp(() {
    stored = null;
    messenger.setMockMethodCallHandler(LocaleService.channel, (call) async {
      switch (call.method) {
        case 'getLanguage':
          return stored;
        case 'setLanguage':
          stored = call.arguments as String?;
      }
      return null;
    });
  });
  tearDown(
    () => messenger.setMockMethodCallHandler(LocaleService.channel, null),
  );

  test('follows the phone until a language is chosen', () async {
    final service = LocaleService();
    await service.load();
    expect(service.value, isNull);
  });

  test('a choice is kept for the next start', () async {
    await LocaleService().select(const Locale('fa'));
    expect(stored, 'fa');
    final restarted = LocaleService();
    await restarted.load();
    expect(restarted.value, const Locale('fa'));

    await restarted.select(null);
    expect(stored, isNull);
  });

  test('ignores a stored language that is not offered', () async {
    stored = 'xx';
    final service = LocaleService();
    await service.load();
    expect(service.value, isNull);
  });

  test('works when nothing can be stored', () async {
    messenger.setMockMethodCallHandler(LocaleService.channel, (_) async {
      throw PlatformException(code: 'error');
    });
    final service = LocaleService();
    await service.load();
    await service.select(const Locale('de'));
    expect(service.value, const Locale('de'));
  });
}
