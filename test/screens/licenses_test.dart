import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/app_licenses.dart';
import 'package:home_remote/main.dart';
import 'package:home_remote/services/locale_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  registerAppLicenses();

  test(
    'the licence page has the entries that the build does not add',
    () async {
      final texts = <String, String>{};
      await for (final entry in LicenseRegistry.licenses) {
        final text = entry.paragraphs.map((p) => p.text).join('\n');
        for (final package in entry.packages) {
          texts[package] = '${texts[package] ?? ''}$text';
        }
      }

      // The GPL text is not checked here: the test binding leaves out the
      // licences that the build collects.
      expect(texts['IRremoteESP8266'], contains('GPL-3.0-or-later'));
      expect(texts['Flipper-IRDB'], contains('CC0-1.0'));
      for (final component in ['AndroidX', 'Kotlin', 'ReLinker']) {
        expect(texts[component], contains('Apache License'));
        expect(texts[component], contains('END OF TERMS AND CONDITIONS'));
      }
    },
  );

  testWidgets('the home screen opens the licence page', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MainApp(
        databaseService: fileDatabaseService(),
        localeService: LocaleService()..value = const Locale('en'),
        remoteStore: RemoteStore(),
        irService: const FakeIrService(hasEmitter: true),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.text('View licenses');
    await tester.scrollUntilVisible(button, 200);
    await tester.tap(button);
    // The page shows a spinner until the licences are read, so it never
    // settles under the test clock.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text(appLegalese), findsOneWidget);
  });
}
