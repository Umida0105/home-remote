import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/screens/generic_remote_screen.dart';
import 'package:home_remote/services/signal_sender.dart';
import 'package:home_remote/widgets/remote_button.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/remote_harness.dart';

const _speed = ParsedIrSignal(
  'Speed_up',
  protocol: IrProtocol.rc5,
  address: 1,
  command: 2,
);
const _power = ParsedIrSignal(
  'Power',
  protocol: IrProtocol.rc5,
  address: 1,
  command: 1,
);
const _fan = IrProfile(
  category: DeviceCategory.fan,
  model: 'M',
  signals: [_speed, _power],
);

void main() {
  late RecordingIrService ir;
  late CountingHaptics haptics;

  setUp(() {
    ir = RecordingIrService();
    haptics = CountingHaptics();
  });

  Widget screen(IrProfile profile) => GenericRemoteScreen(
    key: UniqueKey(),
    brandName: 'Test',
    profile: profile,
    sender: SignalSender(ir),
    hapticsService: haptics,
  );

  testWidgets('shows the keys of the remote, power first', (tester) async {
    await pumpScreen(tester, screen(_fan));
    expect(find.text('Test Vantilatör'), findsOneWidget);
    final labels = [
      for (final key in tester.widgetList<RemoteButton>(
        find.byType(RemoteButton),
      ))
        key.label,
    ];
    expect(labels, ['Aç / Kapat', 'Hız +']);
  });

  testWidgets('tells when the phone cannot send', (tester) async {
    ir = RecordingIrService(succeeds: false);
    await pumpScreen(tester, screen(_fan));
    expect(find.byType(SnackBar), findsNothing);
    await tapKey(tester, 'Aç / Kapat');
    expect(find.textContaining('gönderemedi'), findsOneWidget);
  });

  testWidgets('repeated presses are told apart', (tester) async {
    await pumpScreen(tester, screen(_fan));
    await tapKey(tester, 'Hız +');
    await tapKey(tester, 'Hız +');
    expect(ir.sent, [patternOf(_speed), patternOf(_speed, toggle: true)]);
    expect(ir.sent.first, isNot(ir.sent.last));
    expect(haptics.taps, 2);
  });

  testWidgets('is accessible', (tester) async {
    await expectAccessible(tester, () => screen(_fan));
  });

  testWidgets('every bundled remote opens', (tester) async {
    usePhone(tester, textScale: 1.5);
    for (final brand in await fileDatabaseService().loadBrands()) {
      for (final profile in brand.profiles) {
        await pumpScreen(tester, screen(profile));
        expect(tester.takeException(), isNull, reason: brand.name);
      }
    }
  });
}
