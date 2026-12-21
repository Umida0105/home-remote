import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/models/ac_protocol.dart';
import 'package:home_remote/models/ac_state.dart';
import 'package:home_remote/models/brand.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/pairing_candidate.dart';
import 'package:home_remote/models/saved_remote.dart';
import 'package:home_remote/services/remote_store.dart';

import '../support/fake_storage.dart';

const _profile = IrProfile(
  category: DeviceCategory.tv,
  model: 'MODEL-A',
  signals: [],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('tr'));
  late Map<String, String> stored;

  setUp(() => stored = fakeStorage());

  SavedRemote addAc(
    RemoteStore store, {
    AcProtocol protocol = AcProtocol.lgAkb74955603,
    AcState? state,
  }) => store.add(
    category: DeviceCategory.ac,
    brandName: 'LG',
    candidate: AcCandidate(protocol),
    acState: state,
  );

  SavedRemote addTv(RemoteStore store) => store.add(
    category: DeviceCategory.tv,
    brandName: 'Sony',
    candidate: const ProfileCandidate(_profile),
  );

  Future<RemoteStore> restarted() async {
    final store = RemoteStore();
    await store.load();
    return store;
  }

  List<String> names(RemoteStore store) => [
    for (final remote in store.value) remote.displayName(l10n),
  ];

  test('keeps a remote for the next start', () async {
    final state = AcState(
      power: true,
      mode: AcMode.heat,
      temperature: 27,
      fanSpeed: AcFanSpeed.high,
      swingVertical: true,
    );
    final store = RemoteStore();
    addAc(store, state: state);
    addTv(store);

    final again = await restarted();
    expect(names(again), ['LG Klima', 'Sony Televizyon']);
    final [ac, tv] = again.value;
    expect(ac.protocol, AcProtocol.lgAkb74955603);
    expect(ac.acState, state);
    expect(ac.poweredAcState, state);
    expect(tv.model, 'MODEL-A');
    expect(tv.acState, isNull);
  });

  test('keeps what the air conditioner was last set to', () async {
    final store = RemoteStore();
    final id = addAc(store).id;
    final on = AcState(power: true, temperature: 19, swingVertical: true);
    final off = on.copyWith(power: false, temperature: 21);
    await store.setAcState(id, off, on);

    final remote = (await restarted()).value.single;
    expect(remote.acState, off);
    expect(remote.poweredAcState, on);
  });

  test('testing the same codes again adds nothing', () {
    final store = RemoteStore();
    final first = addAc(store);
    final again = addAc(store, state: AcState(temperature: 22));
    expect(again.id, first.id);
    expect(store.value.single.acState, AcState(temperature: 22));
  });

  test('numbers remotes that would have the same name', () async {
    final store = RemoteStore();
    addAc(store);
    final second = addAc(store, protocol: AcProtocol.lgAkb73757604);
    expect(names(store), ['LG Klima', 'LG Klima 2']);

    // A named remote frees its number for the next one.
    await store.rename(second.id, 'Salon Kliması');
    addAc(store, protocol: AcProtocol.lg6711a20083v);
    expect(names(store), ['LG Klima', 'Salon Kliması', 'LG Klima 2']);

    // Going back to the default name does not repeat one.
    await store.rename(second.id, null);
    expect(names(store), ['LG Klima', 'LG Klima 3', 'LG Klima 2']);
  });

  test('a named remote is not replaced by the next test', () async {
    final store = RemoteStore();
    await store.rename(addAc(store).id, 'Salon Kliması');
    addAc(store);
    expect(names(store), ['Salon Kliması', 'LG Klima']);
  });

  test('keeps a new name', () async {
    final store = RemoteStore();
    await store.rename(addAc(store).id, 'Salon Kliması');
    expect(names(await restarted()), ['Salon Kliması']);
  });

  test('forgets a deleted remote', () async {
    final store = RemoteStore();
    final ac = addAc(store);
    addTv(store);
    await store.remove(ac.id);
    expect(names(await restarted()), ['Sony Televizyon']);
    // A late key press of the deleted remote does nothing.
    await store.setAcState(ac.id, AcState(), null);
    expect(store.value, hasLength(1));
  });

  test('leaves out what it cannot read', () async {
    final store = RemoteStore();
    addTv(store);
    stored['Remotes'] = jsonEncode([
      {'id': 7, 'category': 'ac', 'brand': 'X', 'protocol': 'gone'},
      store.value.single.toJson(),
    ]);
    expect(names(await restarted()), ['Sony Televizyon']);

    stored['Remotes'] = 'not JSON';
    expect((await restarted()).value, isEmpty);
  });

  test('works when nothing can be stored', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(RemoteStore.channel, (_) async {
          throw PlatformException(code: 'error');
        });
    final store = RemoteStore();
    await store.load();
    addTv(store);
    expect(store.value, hasLength(1));
  });

  test('finds its codes again', () {
    final store = RemoteStore();
    const sony = Brand(name: 'Sony', profiles: [_profile]);
    final tv = addTv(store);
    final found = tv.candidateIn(const [sony]);
    expect((found as ProfileCandidate).profile, _profile);
    expect(tv.candidateIn(const [Brand(name: 'Sony')]), isNull);

    final ac = addAc(store);
    expect(
      (ac.candidateIn(const []) as AcCandidate).protocol,
      AcProtocol.lgAkb74955603,
    );
  });
}
