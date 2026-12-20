import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/app_theme.dart';
import 'package:home_remote/core/ir_encoder.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/services/haptics_service.dart';
import 'package:home_remote/services/ir_service.dart';
import 'package:home_remote/widgets/remote_button.dart';
import 'package:material_ui/material_ui.dart';

/// Records what would have been sent.
class RecordingIrService extends IrService {
  RecordingIrService({this.succeeds = true});

  final bool succeeds;
  final sent = <List<int>>[];

  @override
  Future<bool> transmit(int frequency, List<int> pattern) async {
    sent.add(pattern);
    return succeeds;
  }
}

class CountingHaptics extends HapticsService {
  var taps = 0;

  @override
  Future<void> tap() async => taps++;
}

List<int> patternOf(IrSignal signal, {bool toggle = false}) =>
    encodeIrSignal(signal, toggle: toggle).pattern;

/// The key that a screen reader calls [label].
Finder remoteKey(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is RemoteKeySurface &&
      (widget.label == label || widget.label.startsWith('$label: ')),
  description: 'remote key "$label"',
);

bool isEnabled(WidgetTester tester, String label) =>
    tester.widget<RemoteKeySurface>(remoteKey(label)).onPressed != null;

Future<void> tapKey(WidgetTester tester, String label) async {
  await tester.ensureVisible(remoteKey(label));
  await tester.tap(remoteKey(label));
  await tester.pumpAndSettle();
}

void usePhone(WidgetTester tester, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 740);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  ThemeData? theme,
  Locale locale = const Locale('tr'),
}) async {
  await tester.pumpWidget(
    // A new key also closes what the previous screen had opened.
    MaterialApp(
      key: UniqueKey(),
      theme: theme ?? AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}

/// Checks a screen in both themes, and that large text fits.
Future<void> expectAccessible(
  WidgetTester tester,
  Widget Function() build,
) async {
  final semantics = tester.ensureSemantics();
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    await pumpScreen(tester, build(), theme: theme);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }
  semantics.dispose();
  usePhone(tester, textScale: 2);
  await pumpScreen(tester, build());
  expect(tester.takeException(), isNull);
}
