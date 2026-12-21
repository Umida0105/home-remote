import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/main.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/screens/brand_picker_screen.dart';
import 'package:home_remote/services/locale_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:home_remote/widgets/device_category_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

const _note = 'Üzgünüz, bu telefonda kızılötesi yok.';

void main() {
  final l10n = lookupAppLocalizations(const Locale('tr'));

  Future<void> pump(WidgetTester tester, {bool hasEmitter = true}) async {
    await tester.pumpWidget(
      MainApp(
        databaseService: fileDatabaseService(),
        localeService: LocaleService()..value = const Locale('tr'),
        remoteStore: RemoteStore(),
        irService: FakeIrService(hasEmitter: hasEmitter),
      ),
    );
    await tester.pumpAndSettle();
  }

  void usePhone(WidgetTester tester, {double textScale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets('shows every category on one phone screen', (tester) async {
    usePhone(tester);
    await pump(tester);
    for (final category in DeviceCategory.values) {
      final card = find.widgetWithText(Card, category.label(l10n));
      expect(card.hitTestable(), findsOneWidget);
      expect(tester.getSize(card).shortestSide, greaterThan(120));
    }
    expect(find.text(_note), findsNothing);
  });

  testWidgets('a phone without IR shows one line and stays usable', (
    tester,
  ) async {
    usePhone(tester);
    await pump(tester, hasEmitter: false);
    expect(find.text(_note), findsOneWidget);
    await tester.tap(find.text('Klima'));
    await tester.pumpAndSettle();
    expect(find.byType(BrandPickerScreen), findsOneWidget);
  });

  testWidgets('large text does not overflow', (tester) async {
    usePhone(tester, textScale: 2);
    await pump(tester, hasEmitter: false);
    await tester.scrollUntilVisible(find.text('LED Aydınlatma'), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('follows the system theme', (tester) async {
    Brightness current() =>
        Theme.of(tester.element(find.byType(Scaffold))).brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await pump(tester);
    expect(current(), Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(current(), Brightness.dark);
  });

  testWidgets('meets contrast and tap target guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await pump(tester, hasEmitter: false);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    semantics.dispose();
  });
}
