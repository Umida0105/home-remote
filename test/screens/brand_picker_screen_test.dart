import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/app_theme.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/screens/ac_remote_screen.dart';
import 'package:home_remote/screens/brand_picker_screen.dart';
import 'package:home_remote/screens/brand_summary_screen.dart';
import 'package:home_remote/screens/pairing_wizard_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/remote_harness.dart';

void main() {
  Future<void> pump(WidgetTester tester, DeviceCategory category) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BrandPickerScreen(
          category: category,
          databaseService: fileDatabaseService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  Finder tile(String brand) => find.widgetWithText(ListTile, brand);

  testWidgets('the search bar always guides the user', (tester) async {
    await pump(tester, DeviceCategory.ac);
    expect(
      find.text('Klimanızın markası nedir? Örn: LG, Vestel, Daikin...'),
      findsOneWidget,
    );
    expect(find.text('Sık aranan markalar'), findsOneWidget);
    expect(tile('Vestel'), findsOneWidget);
  });

  testWidgets('brands without codes are listed last', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 8000);
    addTearDown(tester.view.reset);
    await pump(tester, DeviceCategory.ac);

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final positions = [
      top(find.text('Sık aranan markalar')),
      top(tile('Vestel')),
      top(find.text('Diğer markalar')),
      top(tile('Lennox')),
      top(find.text('Deneyebileceğiniz markalar')),
      top(tile('Arçelik')),
      top(find.text('Yakında eklenecek markalar')),
      top(tile('Fujitsu')),
    ];
    expect(positions, [...positions]..sort());
  });

  testWidgets('finds misspelled names and labels suggestions', (tester) async {
    await pump(tester, DeviceCategory.ac);
    await search(tester, 'arclik');
    expect(find.byType(ListTile), findsOneWidget);
    expect(
      find.descendant(
        of: tile('Arçelik'),
        matching: find.text('Önerilen kodları dene'),
      ),
      findsOneWidget,
    );

    await search(tester, 'vestl');
    expect(tile('Vestel'), findsOneWidget);
    expect(find.text('Önerilen kodları dene'), findsNothing);
    expect(find.text('Henüz eklenmedi'), findsNothing);
  });

  testWidgets('labels a brand without codes for the category', (tester) async {
    await pump(tester, DeviceCategory.tv);
    await search(tester, 'vestel');
    expect(
      find.descendant(
        of: tile('Vestel'),
        matching: find.text('Henüz eklenmedi'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('explains an unknown brand and can be cleared', (tester) async {
    await pump(tester, DeviceCategory.tv);
    await search(tester, 'qqqqqq');
    expect(find.textContaining('Bu markayı bulamadık'), findsOneWidget);
    await tester.tap(find.byTooltip('Yazıyı sil'));
    await tester.pumpAndSettle();
    expect(tile('Samsung'), findsOneWidget);
  });

  testWidgets('leads from the brand to the test and the remote', (
    tester,
  ) async {
    await pump(tester, DeviceCategory.ac);
    await tester.tap(tile('Vestel'));
    await tester.pumpAndSettle();
    expect(find.byType(PairingWizardScreen), findsOneWidget);
    await tapKey(tester, 'Çalıştı');
    expect(find.byType(AcRemoteScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(BrandPickerScreen), findsOneWidget);
  });

  testWidgets('suggested brands can be tested too', (tester) async {
    await pump(tester, DeviceCategory.ac);
    await search(tester, 'arçelik');
    await tester.tap(tile('Arçelik'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme 1 / 2'), findsOneWidget);
  });

  testWidgets('a brand without codes returns to the list', (tester) async {
    await pump(tester, DeviceCategory.tv);
    await search(tester, 'vestel');
    await tester.tap(tile('Vestel'));
    await tester.pumpAndSettle();
    expect(find.byType(BrandSummaryScreen), findsOneWidget);
    expect(find.text('Bu marka henüz eklenmedi.'), findsOneWidget);
    await tester.tap(find.text('Başka marka seç'));
    await tester.pumpAndSettle();
    expect(find.byType(BrandPickerScreen), findsOneWidget);
  });

  testWidgets('large text does not overflow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final category in DeviceCategory.values) {
      await pump(tester, category);
      expect(tester.takeException(), isNull);
    }
    await search(tester, 'arclik');
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
