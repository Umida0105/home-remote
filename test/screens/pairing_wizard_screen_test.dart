import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/models/brand.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/ir_signal.dart';
import 'package:home_remote/screens/ac_remote_screen.dart';
import 'package:home_remote/screens/generic_remote_screen.dart';
import 'package:home_remote/screens/pairing_wizard_screen.dart';
import 'package:home_remote/screens/tv_remote_screen.dart';
import 'package:home_remote/services/ac_encoder_service.dart';
import 'package:home_remote/services/remote_store.dart';
import 'package:material_ui/material_ui.dart';

import '../support/remote_harness.dart';

const _test = 'Aç / Kapat Test Et';
const _works = 'Çalıştı';
const _next = 'Çalışmadı, sıradakini dene';

IrSignal _signal(String name, int command) => ParsedIrSignal(
  name,
  protocol: IrProtocol.nec,
  address: 1,
  command: command,
);

IrProfile _profile(DeviceCategory category, String model, List<IrSignal> s) =>
    IrProfile(category: category, model: model, signals: s);

void main() {
  late RecordingIrService ir;
  late CountingHaptics haptics;

  setUp(() {
    ir = RecordingIrService();
    haptics = CountingHaptics();
  });

  Widget screen(Brand brand, DeviceCategory category) => PairingWizardScreen(
    key: UniqueKey(),
    category: category,
    brand: brand,
    remoteStore: RemoteStore(),
    irService: ir,
    hapticsService: haptics,
  );

  final tvs = Brand(
    name: 'Test',
    profiles: [
      _profile(DeviceCategory.tv, 'MODEL-A', [_signal('Power', 1)]),
      _profile(DeviceCategory.fan, 'MODEL-F', [_signal('Power', 9)]),
      _profile(DeviceCategory.tv, 'MODEL-B', [_signal('Power', 2)]),
    ],
  );

  testWidgets('tries the remotes in order and opens the one that works', (
    tester,
  ) async {
    await pumpScreen(tester, screen(tvs, DeviceCategory.tv));
    expect(find.text('Deneme 1 / 2'), findsOneWidget);
    expect(find.textContaining('MODEL'), findsNothing);
    await tapKey(tester, _test);
    expect(ir.sent.last, patternOf(_signal('', 1)));

    await tapKey(tester, _next);
    expect(find.text('Deneme 2 / 2'), findsOneWidget);
    await tapKey(tester, _test);
    expect(ir.sent.last, patternOf(_signal('', 2)));

    await tapKey(tester, _works);
    final remote = tester.widget<TvRemoteScreen>(find.byType(TvRemoteScreen));
    expect(remote.profile.model, 'MODEL-B');
    expect(haptics.taps, 4);
  });

  testWidgets('offers to start again after the last one', (tester) async {
    await pumpScreen(tester, screen(tvs, DeviceCategory.tv));
    await tapKey(tester, _next);
    await tapKey(tester, _next);
    expect(find.text('Bu marka için başka deneme kalmadı.'), findsOneWidget);
    await tapKey(tester, 'Baştan dene');
    expect(find.text('Deneme 1 / 2'), findsOneWidget);
  });

  testWidgets('tests suggested air conditioners one by one', (tester) async {
    const brand = Brand(
      name: 'Arçelik',
      suggestedAcProtocols: [AcProtocol.coolix, AcProtocol.midea],
    );
    List<int> encoded(AcProtocol protocol, {required bool power}) => patternOf(
      const AcEncoderService().encode(
        protocol,
        AcState(power: power),
        previous: power ? null : AcState(power: true),
      ),
    );
    await pumpScreen(tester, screen(brand, DeviceCategory.ac));
    await tapKey(tester, _test);
    await tapKey(tester, _test);
    await tapKey(tester, _next);
    await tapKey(tester, _test);
    expect(ir.sent, [
      encoded(AcProtocol.coolix, power: true),
      encoded(AcProtocol.coolix, power: false),
      encoded(AcProtocol.midea, power: true),
    ]);

    await tapKey(tester, _works);
    final remote = tester.widget<AcRemoteScreen>(find.byType(AcRemoteScreen));
    expect(remote.protocol, AcProtocol.midea);
    expect(remote.lastSent, AcState(power: true));
  });

  testWidgets('opens the simple remote for other devices', (tester) async {
    await pumpScreen(tester, screen(tvs, DeviceCategory.fan));
    expect(find.textContaining('Deneme'), findsNothing);
    await tapKey(tester, _works);
    expect(find.byType(GenericRemoteScreen), findsOneWidget);
  });

  testWidgets('switches between separate on and off keys', (tester) async {
    final brand = Brand(
      name: 'Test',
      profiles: [
        _profile(DeviceCategory.led, 'L', [
          _signal('Off', 1),
          _signal('On', 2),
        ]),
      ],
    );
    await pumpScreen(tester, screen(brand, DeviceCategory.led));
    await tapKey(tester, _test);
    await tapKey(tester, _test);
    expect(ir.sent, [patternOf(_signal('', 2)), patternOf(_signal('', 1))]);
  });

  testWidgets('names the key to test when there is no power key', (
    tester,
  ) async {
    final brand = Brand(
      name: 'Test',
      profiles: [
        _profile(DeviceCategory.audio, 'S', [_signal('Vol_up', 3)]),
      ],
    );
    await pumpScreen(tester, screen(brand, DeviceCategory.audio));
    await tapKey(tester, '“Ses +” Tuşunu Test Et');
    expect(ir.sent.single, patternOf(_signal('', 3)));
  });

  testWidgets('tells when the phone cannot send', (tester) async {
    ir = RecordingIrService(succeeds: false);
    await pumpScreen(tester, screen(tvs, DeviceCategory.tv));
    expect(find.textContaining('gönderemedi'), findsNothing);
    await tapKey(tester, _test);
    expect(find.textContaining('gönderemedi'), findsOneWidget);
    // The next set of codes has not been tried yet.
    await tapKey(tester, _next);
    expect(find.textContaining('gönderemedi'), findsNothing);
    await tapKey(tester, _works);
    expect(find.byType(TvRemoteScreen), findsOneWidget);
  });

  testWidgets('fits on one phone screen and is accessible', (tester) async {
    usePhone(tester);
    await pumpScreen(tester, screen(tvs, DeviceCategory.tv));
    for (final label in [_test, _works, _next]) {
      expect(remoteKey(label).hitTestable(), findsOneWidget, reason: label);
      expect(tester.getBottomLeft(remoteKey(label)).dy, lessThan(740));
    }
    await expectAccessible(tester, () => screen(tvs, DeviceCategory.tv));
  });
}
