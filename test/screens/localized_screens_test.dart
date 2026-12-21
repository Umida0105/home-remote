import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/models/brand.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/models/pairing_candidate.dart';
import 'package:home_remote/screens/ac_remote_screen.dart';
import 'package:home_remote/screens/brand_picker_screen.dart';
import 'package:home_remote/screens/brand_summary_screen.dart';
import 'package:home_remote/screens/generic_remote_screen.dart';
import 'package:home_remote/screens/home_screen.dart';
import 'package:home_remote/screens/pairing_wizard_screen.dart';
import 'package:home_remote/screens/tv_remote_screen.dart';
import 'package:home_remote/services/locale_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:home_remote/services/signal_sender.dart';
import 'package:home_remote/widgets/ac_display.dart';
import 'package:home_remote/widgets/direction_ring.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/remote_harness.dart';

const _names = [
  'Power', 'Mute', 'Up', 'Down', 'Left', 'Right', 'Ok', 'Vol_up', 'Vol_dn', //
  'Ch_next', 'Ch_prev', 'Back', 'Home', 'Source', '0', '1', '2', '3',
  'Fan_high', 'Sleep_off', 'Asyn_jump',
];

IrSignal _signal(String name) => ParsedIrSignal(
  name,
  protocol: IrProtocol.nec,
  address: 1,
  command: _names.indexOf(name) + 1,
);

final _tv = IrProfile(
  category: DeviceCategory.tv,
  model: 'M',
  signals: [for (final name in _names) _signal(name)],
);

void main() {
  late RecordingIrService ir;
  setUp(() => ir = RecordingIrService());

  Widget tv() => TvRemoteScreen(
    key: UniqueKey(),
    brandName: 'Test',
    profile: _tv,
    sender: SignalSender(ir),
  );

  Widget ac() => AcRemoteScreen(
    key: UniqueKey(),
    brandName: 'Test',
    protocol: AcProtocol.samsung,
    sender: SignalSender(ir),
    lastSent: AcState(power: true, fanSpeed: AcFanSpeed.medium),
  );

  RemoteStore saved() => RemoteStore()
    ..add(
      category: DeviceCategory.ac,
      brandName: 'Mitsubishi',
      candidate: const AcCandidate(AcProtocol.mitsubishi),
    );

  Future<void> expectSavedRemoteDialogsFit(
    WidgetTester tester,
    AppLocalizations l10n,
    Locale locale,
  ) async {
    for (final action in [l10n.rename, l10n.delete]) {
      await pumpScreen(
        tester,
        HomeScreen(
          databaseService: fileDatabaseService(),
          localeService: LocaleService(),
          remoteStore: saved(),
          irService: const FakeIrService(hasEmitter: true),
        ),
        locale: locale,
      );
      // Long headings push the remote below the screen with large text.
      await tester.scrollUntilVisible(find.byIcon(Icons.more_vert), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull, reason: action);
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('every screen fits in $locale', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      final screens = <Widget Function()>[
        () => HomeScreen(
          databaseService: fileDatabaseService(),
          localeService: LocaleService(),
          remoteStore: RemoteStore(),
          irService: const FakeIrService(hasEmitter: false),
        ),
        () => HomeScreen(
          key: UniqueKey(),
          databaseService: fileDatabaseService(),
          localeService: LocaleService(),
          remoteStore: saved(),
          irService: const FakeIrService(hasEmitter: false),
        ),
        () => BrandPickerScreen(
          category: DeviceCategory.ac,
          databaseService: fileDatabaseService(),
          remoteStore: RemoteStore(),
        ),
        () => const BrandSummaryScreen(
          category: DeviceCategory.led,
          brandName: 'Test',
        ),
        () => PairingWizardScreen(
          category: DeviceCategory.tv,
          brand: Brand(name: 'Test', profiles: [_tv]),
          remoteStore: RemoteStore(),
          irService: ir,
        ),
        tv,
        ac,
        () => GenericRemoteScreen(
          brandName: 'Test',
          profile: _tv,
          sender: SignalSender(ir),
        ),
      ];
      for (final textScale in [1.0, 2.0]) {
        usePhone(tester, textScale: textScale);
        for (final screen in screens) {
          await pumpScreen(tester, screen(), locale: locale);
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen()} at $textScale',
          );
        }
        await pumpScreen(tester, tv(), locale: locale);
        await tapKey(tester, l10n.moreKeys);
        expect(tester.takeException(), isNull);
        await expectSavedRemoteDialogsFit(tester, l10n, locale);
      }
    });
  }

  for (final locale in const [Locale('ar'), Locale('fa')]) {
    final l10n = lookupAppLocalizations(locale);

    testWidgets('$locale reads from right to left', (tester) async {
      usePhone(tester);
      await pumpScreen(tester, ac(), locale: locale);
      final context = tester.element(find.byType(AcDisplay));
      expect(Directionality.of(context), TextDirection.rtl);

      double x(Finder finder) => tester.getCenter(finder).dx;
      Finder shown(String text) => find.descendant(
        of: find.byType(AcDisplay),
        matching: find.text(text),
      );
      // Text starts on the right.
      expect(x(shown(l10n.modeCool)), greaterThan(x(shown(l10n.stateOn))));
      expect(x(remoteKey(l10n.mode)), greaterThan(x(remoteKey(l10n.fanSpeed))));
      // Minus and plus stay where they are on a real remote.
      expect(
        x(remoteKey(l10n.temperatureDown)),
        lessThan(x(remoteKey(l10n.temperatureUp))),
      );
    });

    testWidgets('$locale keeps the keys of a television in place', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(tester, tv(), locale: locale);
      double x(String label) => tester.getCenter(remoteKey(label)).dx;
      expect(x('${l10n.volume} +'), lessThan(x('${l10n.channel} +')));
      expect(x(l10n.back), greaterThan(x(l10n.source)));

      final ring = find.byType(DirectionRing);
      final reach = tester.getSize(ring).width * 0.36;
      for (final (side, name) in const [(-1.0, 'Left'), (1.0, 'Right')]) {
        await tester.tapAt(tester.getCenter(ring) + Offset(side * reach, 0));
        await tester.pumpAndSettle();
        expect(ir.sent.last, patternOf(_signal(name)), reason: name);
      }

      await tapKey(tester, l10n.moreKeys);
      expect(x('1'), lessThan(x('2')));
      expect(x('2'), lessThan(x('3')));
    });
  }
}
