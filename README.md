# Home Remote

An offline infrared (IR) remote control for home appliances, built with Flutter for
Android. No internet connection, no ads, no account.

**Status:** version 0.1.0, before the first public release. The IR encoders are
covered by automated tests, but the app has not yet been verified against real
appliances.

Source code: <https://github.com/Umida0105/home-remote>

## Phone requirements

Home Remote sends commands through the phone's built-in IR blaster.

| Phone | Controls appliances? |
|---|---|
| Android 7.0 (API 24) or newer **with** an IR blaster (found on many Xiaomi, Redmi and POCO models, among others) | Yes |
| Android **without** an IR blaster (for example Google Pixel and most recent Samsung Galaxy phones) | No. The app opens and says the phone has no infrared. |
| iPhone and iPad | No. There is no iOS version, and these devices have no IR blaster. |

Check your phone's specifications for "infrared" or "IR blaster". External IR
dongles are not supported.

## Supported home devices

TVs, air conditioners, sound systems, projectors, fans and LED lights.

The bundled database holds 130 recorded remotes with 2,695 keys:

| Device type | Brands | Remotes |
|---|---:|---:|
| TV | 22 | 27 |
| Sound system | 28 | 43 |
| Projector | 14 | 19 |
| Air conditioner (recorded keys) | 15 | 17 |
| LED lights | 12 | 13 |
| Fan | 11 | 11 |

Air conditioners can also be driven by full-state protocols, where every key
press sends the complete setting (power, mode, temperature, fan, airflow):

| Protocol | Brands it is offered for |
|---|---|
| Gree (YAW1F, YBOFB) | Amana, Cooper & Hunter, EKOKAI, Gree, Green, RusClimate, Soleus Air, Ultimate, Vaillant |
| Midea | Comfee, Kaysun, Keystone, Lennox, Midea, MrCool, Pioneer, Trotec |
| Midea Coolix | Airwell, Beko, Bosch, Comfee, Fisher, Kastron, Kaysun, Midea, Tokio, Toshiba |
| LG (three variants) | LG |
| Samsung | Samsung |
| Daikin (ARC433 / ARC466) | Daikin |
| Mitsubishi Electric | Mitsubishi |
| Vestel | Vestel |

For Arçelik, Altus and Regal air conditioners the app suggests protocols of
related brands. These are not confirmed by any source.

Coverage is limited by what can be redistributed legally. For example, there are
no recorded TV remotes for Vestel, Arçelik or Beko yet. A listed brand does not
guarantee that every model of that brand responds.

Cars, garage doors, alarm systems and locks are out of scope and will not be
added.

## Features

- Brand search that tolerates typos and Turkish spelling
- Pairing wizard that tries a brand's codes one at a time until the appliance
  reacts
- Dedicated screens for air conditioners and TVs, and a key grid for other devices
- Saved remotes on the home screen, which can be renamed and deleted
- Air conditioner settings are remembered per saved remote
- A message and vibration when the phone cannot send a command
- Light and dark themes, large text and screen reader support
- A licence screen, opened from the bottom of the home screen

## Languages

The app follows the phone's language, falls back to English, and lets you choose
another language from the home screen. It includes 20 languages:

Arabic, Chinese (Simplified), Dutch, English, French, German, Hindi, Indonesian,
Italian, Japanese, Korean, Persian, Polish, Portuguese, Russian, Spanish, Thai,
Turkish, Ukrainian and Vietnamese.

Arabic and Persian are laid out from right to left. Number, direction, volume,
channel and temperature keys keep the positions they have on a physical remote.

## Privacy and permissions

| Permission | Why |
|---|---|
| `TRANSMIT_IR` | Send infrared commands |
| `VIBRATE` | Key press feedback |

The release build does **not** request `INTERNET`, so it cannot send anything off
the phone. (Flutter debug and profile builds add `INTERNET` for development
tools.)

There is no analytics, tracking or advertising code. Saved remotes and the chosen
language are stored in the app's private storage and are excluded from Android
cloud backup. Uninstalling the app deletes them.

## Building from source

Requirements: Flutter 3.50 (Dart 3.14) and Android SDK 36.

```sh
git clone https://github.com/Umida0105/home-remote.git
cd home-remote
flutter pub get
flutter analyze
flutter test
flutter run
```

Release APKs, one per processor architecture:

```sh
flutter build apk --release --split-per-abi
```

The files are written to `build/app/outputs/flutter-apk/`:

| File | For |
|---|---|
| `app-arm64-v8a-release.apk` | Most phones from recent years |
| `app-armeabi-v7a-release.apk` | Older 32-bit phones |
| `app-x86_64-release.apk` | Emulators and x86 devices |

Release builds are currently signed with the Android **debug key**. That is fine
for testing on your own phone, but not for distribution.

## IR data

`assets/data/ir_db.json` is generated; do not edit it by hand. To rebuild it, or
to check the air conditioner encoders against their source library, clone the two
references into `references/` (ignored by git):

```sh
git clone https://github.com/crankyoldgit/IRremoteESP8266.git references/IRremoteESP8266
git -C references/IRremoteESP8266 checkout 1e2f0f3ef0a93cbf2a8ddb2e95130f8f4c584b3f
git clone https://github.com/Lucaslhm/Flipper-IRDB.git references/Flipper-IRDB
git -C references/Flipper-IRDB checkout 677dcea60a8bcfb4071062bbb6bf518768505628
python tools/build_ir_db.py
```

`tools/generate_ac_reference.cpp` explains how to regenerate
`test/fixtures/ac_reference.json`.

## Roadmap

**v1.0**

- Release signing key and an app bundle for Google Play
- Verification on real phones and appliances
- Key repeat while a key is held down
- Wider brand coverage from freely licensed sources
- Native-speaker review of the translations

**v2.0**

- Wi-Fi and Bluetooth control for appliances that support it. These need extra
  permissions, so they must stay optional and the IR remote must keep working
  without them.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and the
[Code of Conduct](CODE_OF_CONDUCT.md). Report security problems as described in
[SECURITY.md](SECURITY.md). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## License

Copyright (C) 2026 Home Remote contributors.

This program is free software: you can redistribute it and/or modify it under the
terms of the GNU General Public License as published by the Free Software
Foundation, either version 3 of the License, or (at your option) any later
version. It comes with no warranty. See [LICENSE](LICENSE).

`SPDX-License-Identifier: GPL-3.0-or-later`

The air conditioner encoders are adapted from IRremoteESP8266, which is licensed
under LGPL-2.1. Section 3 of the LGPL-2.1 allows that code to be distributed
under the GPL; it does not allow a permissive licence such as MIT. Third-party
sources are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
