import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/core/key_labels.dart';
import 'package:home_remote/core/remote_keys.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';
import 'package:home_remote/models/device_category.dart';
import 'package:home_remote/models/ir_profile.dart';
import 'package:home_remote/models/ir_signal.dart';

import '../support/fakes.dart';

IrProfile _profile(List<String> names) => IrProfile(
  category: DeviceCategory.tv,
  model: '',
  signals: [
    for (final name in names)
      RawIrSignal(name, frequency: 38000, pattern: const [100]),
  ],
);

List<String> _names(List<IrSignal> signals) => [
  for (final signal in signals) signal.name,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('different spellings of a key are equal', () {
    for (final name in ['Vol_up', 'VOL+', '+ Vol', 'Vol Up', 'vol_plus']) {
      expect(normalizeKeyName(name), 'volup', reason: name);
    }
    for (final name in ['Vol_dn', 'VOL-', 'Vol_down', 'VOL_MINUS']) {
      expect(normalizeKeyName(name), 'voldn', reason: name);
    }
    expect(normalizeKeyName('Down'), 'down');
    expect(normalizeKeyName('Button_7'), '7');
    expect(normalizeKeyName('+10/+100'), '+10/+100');
  });

  test('separate on and off keys act as one power key', () {
    expect(_names(RemoteKeyMap(_profile(['Off', 'On'])).power), ['On', 'Off']);
    expect(_names(RemoteKeyMap(_profile(['Off', 'POWER'])).power), ['POWER']);
  });

  test('a remote without power is tested with another key', () {
    final keys = RemoteKeyMap(_profile(['Next', 'Vol+']));
    expect(keys.power, isEmpty);
    expect(_names(keys.test), ['Vol+']);
    expect(_names(RemoteKeyMap(_profile(['Next'])).test), ['Next']);
  });

  test('a menu key replaces a missing home key', () {
    final both = RemoteKeyMap(_profile(['Menu', 'Home']));
    expect(both[RemoteKey.home]!.name, 'Home');
    final menuOnly = RemoteKeyMap(_profile(['Menu']));
    expect(menuOnly[RemoteKey.home]!.name, 'Menu');
  });

  test('key names are shown in Turkish', () {
    const labels = {
      'Power': 'Aç / Kapat',
      'Bass_dn': 'Bas –',
      'TREBLE +': 'Tiz +',
      'Fan_high': 'Fan Yüksek',
      'Sleep_off': 'Uyku Kapat',
      'Cool_16_Fan1': 'Soğutma 16°C Fan 1',
      'Temp_heat_30c': 'Isıtma 30°C',
      'Cool_16_auto': 'Soğutma 16°C Fan Otomatik',
      'Input_aux': 'AUX',
      'CD_Play': 'CD Oynat',
      'Disney_Plus': 'Disney Plus',
      'HDMI_1': 'HDMI 1',
    };
    final l10n = lookupAppLocalizations(const Locale('tr'));
    labels.forEach((name, label) => expect(keyLabel(l10n, name), label));
  });

  test('key names are shown in the language of the app', () {
    final english = lookupAppLocalizations(const Locale('en'));
    final arabic = lookupAppLocalizations(const Locale('ar'));
    expect(keyLabel(english, 'Fan_high'), 'Fan: High');
    expect(keyLabel(english, 'Sleep_off'), 'Sleep: Off');
    expect(keyLabel(english, 'Vol_up'), 'Volume +');
    expect(keyLabel(english, 'Fix'), 'Air Direction: Hold');
    expect(keyLabel(english, 'Timer_15min'), '15 min');
    expect(keyLabel(arabic, 'Mute'), 'كتم الصوت');
    expect(keyLabel(arabic, 'Netflix'), 'Netflix');
  });

  test('every bundled remote can be tested and has readable keys', () async {
    final languages = [
      for (final locale in AppLocalizations.supportedLocales)
        lookupAppLocalizations(locale),
    ];
    for (final brand in await fileDatabaseService().loadBrands()) {
      for (final profile in brand.profiles) {
        final keys = RemoteKeyMap(profile);
        expect(keys.test, isNotEmpty);
        if (profile.category == DeviceCategory.tv) {
          expect(keys.power, isNotEmpty, reason: brand.name);
        }
        for (final signal in profile.signals) {
          for (final l10n in languages) {
            final label = keyLabel(l10n, signal.name);
            expect(label, isNotEmpty, reason: signal.name);
            expect(label, isNot(contains('_')), reason: signal.name);
          }
        }
      }
    }
  });
}
