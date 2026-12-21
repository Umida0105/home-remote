import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/screens/tv_remote_screen.dart';
import 'package:home_remote/services/signal_sender.dart';
import 'package:home_remote/widgets/direction_ring.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import '../support/remote_harness.dart';

const _names = [
  'Power', 'Mute', 'Up', 'Down', 'Left', 'Right', 'Ok', 'Vol_up', 'Vol_dn', //
  'Ch_next', 'Ch_prev', 'Back', 'Home', 'Source', '0', '1', '2', '3', '4',
  '5', '6', '7', '8', 'Subtitle', 'Netflix',
];

IrSignal _signal(String name) => ParsedIrSignal(
  name,
  protocol: IrProtocol.nec,
  address: 1,
  command: _names.indexOf(name) + 1,
);

IrProfile _profile(List<String> names) => IrProfile(
  category: DeviceCategory.tv,
  model: 'GIZLI-MODEL',
  signals: [for (final name in names) _signal(name)],
);

void main() {
  late RecordingIrService ir;
  late CountingHaptics haptics;

  setUp(() {
    ir = RecordingIrService();
    haptics = CountingHaptics();
  });

  Widget screen(IrProfile profile) => TvRemoteScreen(
    key: UniqueKey(),
    brandName: 'Test',
    profile: profile,
    sender: SignalSender(ir),
    hapticsService: haptics,
  );

  testWidgets('main keys send their own code', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(_profile(_names)));
    const keys = {
      'Güç': 'Power',
      'Sessiz': 'Mute',
      'Tamam': 'Ok',
      'Ses +': 'Vol_up',
      'Ses –': 'Vol_dn',
      'Kanal +': 'Ch_next',
      'Kanal –': 'Ch_prev',
      'Geri': 'Back',
      'Ana Menü': 'Home',
      'Kaynak': 'Source',
    };
    for (final MapEntry(key: label, value: name) in keys.entries) {
      expect(remoteKey(label).hitTestable(), findsOneWidget, reason: label);
      await tapKey(tester, label);
      expect(ir.sent.last, patternOf(_signal(name)), reason: label);
    }
    expect(haptics.taps, keys.length);
    expect(find.textContaining('GIZLI-MODEL'), findsNothing);
  });

  testWidgets('each part of the ring is its own key', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(_profile(_names)));
    final ring = find.byType(DirectionRing);
    final reach = tester.getSize(ring).width * 0.36;
    for (final (direction, name) in const [
      (Offset(0, -1), 'Up'),
      (Offset(0, 1), 'Down'),
      (Offset(-1, 0), 'Left'),
      (Offset(1, 0), 'Right'),
    ]) {
      await tester.tapAt(tester.getCenter(ring) + direction * reach);
      await tester.pumpAndSettle();
      expect(ir.sent.last, patternOf(_signal(name)), reason: name);
    }
    expect(ir.sent, hasLength(4));
  });

  testWidgets('one tap opens the numbers and other keys', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(_profile(_names)));
    expect(remoteKey('5'), findsNothing);
    await tapKey(tester, 'Diğer Tuşlar');
    await tapKey(tester, '5');
    expect(ir.sent.last, patternOf(_signal('5')));
    expect(isEnabled(tester, '9'), isFalse);
    await tapKey(tester, 'Altyazı');
    expect(ir.sent.last, patternOf(_signal('Subtitle')));
    expect(remoteKey('Netflix'), findsOneWidget);
    // Only on the main screen, not repeated among the other keys.
    expect(remoteKey('Geri'), findsOneWidget);
  });

  testWidgets('fades keys that the remote does not have', (tester) async {
    await pumpScreen(tester, screen(_profile(['Power', 'Vol_up'])));
    expect(isEnabled(tester, 'Güç'), isTrue);
    expect(isEnabled(tester, 'Ses +'), isTrue);
    for (final label in [
      'Sessiz',
      'Tamam',
      'Yukarı',
      'Ses –',
      'Kanal +',
      'Geri',
      'Diğer Tuşlar', //
    ]) {
      expect(isEnabled(tester, label), isFalse, reason: label);
    }
    await tester.tap(remoteKey('Sessiz'));
    await tester.pumpAndSettle();
    expect(ir.sent, isEmpty);
    expect(haptics.taps, 0);
  });

  testWidgets('a key reacts visibly while it is pressed', (tester) async {
    await pumpScreen(tester, screen(_profile(_names)));
    Color? color() => tester
        .widget<Material>(
          find.descendant(
            of: remoteKey('Güç'),
            matching: find.byType(Material),
          ),
        )
        .color;
    final idle = color();
    final gesture = await tester.startGesture(
      tester.getCenter(remoteKey('Güç')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(color(), isNot(idle));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(color(), idle);
  });

  testWidgets('is accessible', (tester) async {
    await expectAccessible(tester, () => screen(_profile(_names)));
  });

  testWidgets('every bundled television remote opens', (tester) async {
    usePhone(tester, textScale: 1.5);
    final brands = await fileDatabaseService().loadBrands();
    for (final brand in brands) {
      for (final profile in brand.profilesIn(DeviceCategory.tv)) {
        await pumpScreen(tester, screen(profile));
        expect(isEnabled(tester, 'Güç'), isTrue);
        if (isEnabled(tester, 'Diğer Tuşlar')) {
          await tapKey(tester, 'Diğer Tuşlar');
        }
        expect(tester.takeException(), isNull, reason: brand.name);
      }
    }
  });
}
