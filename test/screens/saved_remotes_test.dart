import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/main.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/pairing_candidate.dart';
import 'package:home_remote/screens/ac_remote_screen.dart';
import 'package:home_remote/screens/tv_remote_screen.dart';
import 'package:home_remote/services/ac_encoder_service.dart';
import 'package:home_remote/services/locale_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:home_remote/widgets/saved_remote_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_storage.dart';
import '../support/fakes.dart';
import '../support/remote_harness.dart';

const _section = 'Kayıtlı Kumandalarım';

void main() {
  late RecordingIrService ir;
  late RemoteStore store;

  setUp(() {
    fakeStorage();
    ir = RecordingIrService();
  });

  /// Starts the app as after a fresh launch.
  Future<void> startApp(WidgetTester tester, {String language = 'tr'}) async {
    store = RemoteStore();
    await store.load();
    await tester.pumpWidget(
      MainApp(
        key: UniqueKey(),
        databaseService: fileDatabaseService(),
        localeService: LocaleService()..value = Locale(language),
        remoteStore: store,
        irService: ir,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tile(String name) => find.widgetWithText(SavedRemoteTile, name);

  Future<void> openMenu(WidgetTester tester, String name) => tapAndSettle(
    tester,
    find.descendant(of: tile(name), matching: find.byIcon(Icons.more_vert)),
  );

  void addAc() => store.add(
    category: DeviceCategory.ac,
    brandName: 'LG',
    candidate: const AcCandidate(AcProtocol.lgAkb74955603),
  );

  Future<void> back(WidgetTester tester) async {
    // pageBack only knows the back button of the Flutter material library.
    await tapAndSettle(tester, find.byType(BackButton));
  }

  testWidgets('a remote that worked is saved and keeps its settings', (
    tester,
  ) async {
    usePhone(tester);
    await startApp(tester);
    expect(find.text(_section), findsNothing);

    await tapAndSettle(tester, find.text('Klima'));
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'LG'));
    await tapKey(tester, 'Aç / Kapat Test Et');
    await tapKey(tester, 'Çalıştı');
    await tapKey(tester, 'Dereceyi artır');
    await tapKey(tester, 'Mod');
    await tapKey(tester, 'Fan Hızı');
    await tapKey(tester, 'Yukarı/Aşağı Üfleme');
    final set = AcState(
      power: true,
      temperature: 25,
      mode: AcMode.heat,
      fanSpeed: AcFanSpeed.low,
      swingVertical: true,
    );
    expect(store.value.single.acState, set);

    await startApp(tester);
    expect(find.text(_section), findsOneWidget);
    await tapAndSettle(tester, tile('LG Klima'));
    expect(find.widgetWithText(AppBar, 'LG Klima'), findsOneWidget);
    final remote = tester.widget<AcRemoteScreen>(find.byType(AcRemoteScreen));
    expect(remote.protocol, AcProtocol.lgAkb74955603);
    expect(remote.initialState, set);

    // The next key press goes on from the saved settings.
    await tapKey(tester, 'Dereceyi artır');
    expect(
      ir.sent.last,
      patternOf(
        const AcEncoderService().encode(
          remote.protocol,
          set.copyWith(temperature: 26),
          previous: set,
        ),
      ),
    );
  });

  testWidgets('settings changed while off survive a restart', (tester) async {
    usePhone(tester);
    await startApp(tester);
    store.add(
      category: DeviceCategory.ac,
      brandName: 'Midea',
      candidate: const AcCandidate(AcProtocol.coolix),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, tile('Midea Klima'));
    await tapKey(tester, 'Yukarı/Aşağı Üfleme');

    await startApp(tester);
    await tapAndSettle(tester, tile('Midea Klima'));
    await tapKey(tester, 'Aç / Kapat');
    // The swing was never sent with the power on, so it still has to be.
    expect(
      ir.sent.last,
      patternOf(
        const AcEncoderService().encode(
          AcProtocol.coolix,
          AcState(power: true, swingVertical: true),
        ),
      ),
    );
  });

  testWidgets('opens a recorded remote again', (tester) async {
    usePhone(tester);
    await startApp(tester);
    await tapAndSettle(tester, find.text('Televizyon'));
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Samsung'));
    await tapKey(tester, 'Çalıştı');
    final model = tester
        .widget<TvRemoteScreen>(find.byType(TvRemoteScreen))
        .profile
        .model;

    await startApp(tester);
    await tapAndSettle(tester, tile('Samsung Televizyon'));
    final remote = tester.widget<TvRemoteScreen>(find.byType(TvRemoteScreen));
    expect(remote.profile.model, model);
    await back(tester);
    expect(find.text(_section), findsOneWidget);
  });

  testWidgets('renames from the three dots', (tester) async {
    usePhone(tester);
    await startApp(tester);
    addAc();
    await tester.pumpAndSettle();

    await openMenu(tester, 'LG Klima');
    await tapAndSettle(tester, find.text('Yeniden Adlandır'));
    await tester.enterText(find.byType(TextField), '  Salon Kliması ');
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(tile('Salon Kliması'), findsOneWidget);
    expect(tile('LG Klima'), findsNothing);

    await startApp(tester);
    await tapAndSettle(tester, tile('Salon Kliması'));
    expect(find.widgetWithText(AppBar, 'Salon Kliması'), findsOneWidget);
  });

  testWidgets('cancelling or emptying the name', (tester) async {
    usePhone(tester);
    await startApp(tester);
    addAc();
    await tester.pumpAndSettle();

    Future<void> rename(String name, String button) async {
      await openMenu(tester, store.value.single.customName ?? 'LG Klima');
      await tapAndSettle(tester, find.text('Yeniden Adlandır'));
      await tester.enterText(find.byType(TextField), name);
      await tapAndSettle(tester, find.text(button));
    }

    await rename('Salon', 'İptal');
    expect(tile('LG Klima'), findsOneWidget);
    await rename('Salon', 'Kaydet');
    await rename('', 'Kaydet');
    expect(tile('LG Klima'), findsOneWidget);
    expect(store.value.single.customName, isNull);
  });

  testWidgets('saving the default name unchanged keeps it translated', (
    tester,
  ) async {
    usePhone(tester);
    await startApp(tester);
    addAc();
    await tester.pumpAndSettle();
    await openMenu(tester, 'LG Klima');
    await tapAndSettle(tester, find.text('Yeniden Adlandır'));
    await tapAndSettle(tester, find.text('Kaydet'));

    await startApp(tester, language: 'en');
    expect(tile('LG Air Conditioner'), findsOneWidget);
  });

  testWidgets('deletes only after a confirmation, from a long press', (
    tester,
  ) async {
    usePhone(tester);
    await startApp(tester);
    addAc();
    await tester.pumpAndSettle();

    Future<void> delete(String answer) async {
      await tester.longPress(tile('LG Klima'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Sil'));
      expect(find.text('“LG Klima” silinsin mi?'), findsOneWidget);
      await tapAndSettle(tester, find.widgetWithText(TextButton, answer));
    }

    await delete('İptal');
    expect(tile('LG Klima'), findsOneWidget);
    await delete('Sil');
    expect(find.byType(SavedRemoteTile), findsNothing);
    expect(find.text(_section), findsNothing);

    await startApp(tester);
    expect(find.text(_section), findsNothing);
  });

  testWidgets('tells when the codes are gone', (tester) async {
    usePhone(tester);
    await startApp(tester);
    store.add(
      category: DeviceCategory.tv,
      brandName: 'Samsung',
      candidate: const ProfileCandidate(
        IrProfile(category: DeviceCategory.tv, model: 'gone', signals: []),
      ),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, tile('Samsung Televizyon'));
    expect(find.textContaining('artık kullanılamıyor'), findsOneWidget);
    expect(find.byType(TvRemoteScreen), findsNothing);
  });

  testWidgets('the saved remotes are accessible', (tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    usePhone(tester);
    await startApp(tester);
    addAc();
    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    semantics.dispose();
  });
}
