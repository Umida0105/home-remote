import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/main.dart';
import 'package:home_remote/services/locale_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/remote_harness.dart';

void main() {
  late LocaleService localeService;

  Future<void> pumpOn(WidgetTester tester, List<Locale> phone) async {
    usePhone(tester);
    tester.platformDispatcher.localesTestValue = phone;
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    localeService = LocaleService();
    await tester.pumpWidget(
      MainApp(
        databaseService: fileDatabaseService(),
        localeService: localeService,
        remoteStore: RemoteStore(),
        irService: const FakeIrService(hasEmitter: true),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String language) async {
    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(language));
    await tester.pumpAndSettle();
    await tester.tap(find.text(language));
    await tester.pumpAndSettle();
  }

  testWidgets('starts in the language of the phone', (tester) async {
    await pumpOn(tester, const [Locale('es', 'MX')]);
    expect(find.text('¿Qué aparato quiere usar?'), findsOneWidget);
  });

  testWidgets('uses the next language of the phone, then English', (
    tester,
  ) async {
    await pumpOn(tester, const [Locale('el'), Locale('de', 'AT')]);
    expect(find.text('Fernseher'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = const [Locale('el')];
    await tester.pumpAndSettle();
    expect(find.text('Which device do you want to use?'), findsOneWidget);
  });

  testWidgets('lists every language by its own name', (tester) async {
    await pumpOn(tester, const [Locale('tr')]);
    await tester.tap(find.byTooltip('Dil'));
    await tester.pumpAndSettle();
    for (final locale in AppLocalizations.supportedLocales) {
      final name = lookupAppLocalizations(locale).languageName;
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Türkçe'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
  });

  testWidgets('a choice applies at once and can be undone', (tester) async {
    await pumpOn(tester, const [Locale('tr')]);
    final globe = find.byIcon(Icons.language);
    expect(tester.getCenter(globe).dx, greaterThan(180));

    await choose(tester, 'العربية');
    expect(localeService.value, const Locale('ar'));
    expect(find.text('تلفزيون'), findsOneWidget);
    expect(tester.getCenter(globe).dx, lessThan(180));

    await choose(tester, 'مثل لغة الهاتف');
    expect(localeService.value, isNull);
    expect(find.text('Televizyon'), findsOneWidget);
  });
}
