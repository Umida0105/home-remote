import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/screens/ac_remote_screen.dart';
import 'package:home_remote/services/ac_encoder_service.dart';
import 'package:home_remote/services/signal_sender.dart';
import 'package:home_remote/widgets/ac_display.dart';
import 'package:material_ui/material_ui.dart';

import '../support/remote_harness.dart';

void main() {
  late RecordingIrService ir;
  late CountingHaptics haptics;

  setUp(() {
    ir = RecordingIrService();
    haptics = CountingHaptics();
  });

  Widget screen(AcProtocol protocol, {AcState? lastSent}) => AcRemoteScreen(
    key: UniqueKey(),
    brandName: 'Test',
    protocol: protocol,
    sender: SignalSender(ir),
    lastSent: lastSent,
    hapticsService: haptics,
  );

  List<int> encoded(AcProtocol protocol, AcState state, {AcState? previous}) =>
      patternOf(
        const AcEncoderService().encode(protocol, state, previous: previous),
      );

  Finder onDisplay(String text) =>
      find.descendant(of: find.byType(AcDisplay), matching: find.text(text));

  testWidgets('every change is shown and sent at once', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(AcProtocol.samsung));
    expect(onDisplay('24°C'), findsOneWidget);
    expect(onDisplay('Kapalı'), findsOneWidget);

    var state = AcState();
    AcState? previous;
    Future<void> press(String key, AcState next) async {
      await tapKey(tester, key);
      expect(
        ir.sent.last,
        encoded(AcProtocol.samsung, next, previous: previous),
        reason: key,
      );
      state = next;
      previous = next;
    }

    await press('Aç / Kapat', state.copyWith(power: true));
    expect(onDisplay('Açık'), findsOneWidget);
    await press('Dereceyi artır', state.copyWith(temperature: 25));
    expect(onDisplay('25°C'), findsOneWidget);
    await press('Dereceyi azalt', state.copyWith(temperature: 24));
    await press('Mod', state.copyWith(mode: AcMode.heat));
    expect(onDisplay('Isıtma'), findsOneWidget);
    await press('Fan Hızı', state.copyWith(fanSpeed: AcFanSpeed.low));
    expect(onDisplay('Düşük'), findsOneWidget);
    await press('Yukarı/Aşağı Üfleme', state.copyWith(swingVertical: true));
    await press('Sağ/Sol Üfleme', state.copyWith(swingHorizontal: true));
    await press('Aç / Kapat', state.copyWith(power: false));
    expect(ir.sent, hasLength(8));
    expect(haptics.taps, 8);
  });

  testWidgets('swing that can only be toggled is sent once', (tester) async {
    final on = AcState(power: true);
    await pumpScreen(tester, screen(AcProtocol.midea, lastSent: on));
    await tapKey(tester, 'Yukarı/Aşağı Üfleme');
    final swinging = on.copyWith(swingVertical: true);
    expect(ir.sent.last, encoded(AcProtocol.midea, swinging, previous: on));
    await tapKey(tester, 'Dereceyi artır');
    expect(
      ir.sent.last,
      encoded(
        AcProtocol.midea,
        swinging.copyWith(temperature: 25),
        previous: swinging,
      ),
    );
    expect(ir.sent.last.length, lessThan(ir.sent.first.length));
  });

  testWidgets('stays within the temperatures of the device', (tester) async {
    await pumpScreen(
      tester,
      screen(
        AcProtocol.vestel,
        lastSent: AcState(power: true, temperature: 19),
      ),
    );
    await tapKey(tester, 'Dereceyi azalt');
    expect(onDisplay('18°C'), findsOneWidget);
    expect(isEnabled(tester, 'Dereceyi azalt'), isFalse);

    await pumpScreen(
      tester,
      screen(AcProtocol.gree, lastSent: AcState(temperature: 30)),
    );
    expect(isEnabled(tester, 'Dereceyi artır'), isFalse);
    expect(isEnabled(tester, 'Dereceyi azalt'), isTrue);
  });

  testWidgets('fades a swing that the device does not have', (tester) async {
    await pumpScreen(tester, screen(AcProtocol.vestel));
    expect(isEnabled(tester, 'Sağ/Sol Üfleme'), isFalse);
    expect(isEnabled(tester, 'Yukarı/Aşağı Üfleme'), isTrue);
  });

  testWidgets('works on a phone without infrared', (tester) async {
    ir = RecordingIrService(succeeds: false);
    await pumpScreen(tester, screen(AcProtocol.daikin));
    await tapKey(tester, 'Aç / Kapat');
    await tapKey(tester, 'Dereceyi artır');
    expect(onDisplay('25°C'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits on one phone screen', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(AcProtocol.gree));
    expect(remoteKey('Fan Hızı').hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(remoteKey('Fan Hızı')).dy,
      lessThanOrEqualTo(740),
    );
  });

  testWidgets('is accessible', (tester) async {
    await expectAccessible(
      tester,
      () => screen(AcProtocol.vestel, lastSent: AcState(power: true)),
    );
  });
}
