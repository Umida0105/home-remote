# Third-Party Notices

Home Remote is licensed under GPL-3.0-or-later (see [LICENSE](LICENSE)). It uses
or adapts the third-party work listed here.

## Adapted code: IRremoteESP8266

- Source: <https://github.com/crankyoldgit/IRremoteESP8266>
- Commit reviewed: `1e2f0f3ef0a93cbf2a8ddb2e95130f8f4c584b3f`
- License: LGPL-2.1
  ([LICENSE.txt](https://github.com/crankyoldgit/IRremoteESP8266/blob/1e2f0f3ef0a93cbf2a8ddb2e95130f8f4c584b3f/LICENSE.txt))
- Copyright: Ken Shirriff, David Conran, Mark Szabo and other contributors
- Used for: air conditioner protocols

These files were rewritten in Dart from the C++ sources. Each keeps the original
copyright notices at the top.

| File | Adapted from (`src/`) |
|---|---|
| `lib/core/ac/gree_ac.dart` | `ir_Gree.cpp`, `ir_Gree.h`, `ir_Kelvinator.cpp` (checksum) |
| `lib/core/ac/midea_ac.dart` | `ir_Midea.cpp`, `ir_Midea.h`, `ir_Coolix.cpp`, `ir_Coolix.h` |
| `lib/core/ac/lg_ac.dart` | `ir_LG.cpp`, `ir_LG.h` |
| `lib/core/ac/samsung_ac.dart` | `ir_Samsung.cpp`, `ir_Samsung.h` |
| `lib/core/ac/daikin_ac.dart` | `ir_Daikin.cpp`, `ir_Daikin.h` |
| `lib/core/ac/mitsubishi_ac.dart` | `ir_Mitsubishi.cpp`, `ir_Mitsubishi.h` |
| `lib/core/ac/vestel_ac.dart` | `ir_Vestel.cpp`, `ir_Vestel.h` |

The brand mapping in `lib/data/ac_brand_protocols.dart` is based on the
"Supports" lists in the same sources. `test/fixtures/ac_reference.json` is output
of the original library, produced by `tools/generate_ac_reference.cpp`.

Changes: only the parts needed for sending were taken, and they were rewritten in
Dart in 2026. The adapted code is distributed under GPL-3.0-or-later, as section 3
of the LGPL-2.1 allows.

## IR data: Flipper-IRDB

- Source: <https://github.com/Lucaslhm/Flipper-IRDB>
- Commit used: `677dcea60a8bcfb4071062bbb6bf518768505628`
- License: CC0-1.0
  ([LICENSE](https://github.com/Lucaslhm/Flipper-IRDB/blob/677dcea60a8bcfb4071062bbb6bf518768505628/LICENSE))
- Used for: recorded IR codes of TVs and other home appliances
- Generated file: `assets/data/ir_db.json`, by `tools/build_ir_db.py`

The upstream README states that commits before
`2319685f2cbf0cd3f809609622cade14d24fb819` are not covered by CC0. Its
`_Converted_` folder was converted from other databases such as probonopd/irdb and
irplus. Neither group is included unless its rights are verified. The build script
leaves out both, along with individual files of unclear origin.

Brand and model names are used only to identify compatible appliances. They are
trademarks of their owners, who do not endorse this project.

## Libraries in the app

The released app also contains the following. **View licenses** at the bottom of
the home screen shows the licence texts: the Flutter build collects those of the
Dart and Flutter components, and `lib/core/app_licenses.dart` adds the rest.

| Component | License |
|---|---|
| [Flutter](https://github.com/flutter/flutter) framework, engine and `flutter_localizations` | BSD-3-Clause |
| Libraries inside the Flutter engine (Skia, ICU, BoringSSL, HarfBuzz and others) | Their own permissive licences, listed in the APK |
| [Dart](https://github.com/dart-lang/sdk) SDK and runtime | BSD-3-Clause |
| Dart packages `material_ui`, `cupertino_ui`, `listen`, `intl`, `characters`, `collection`, `meta`, `vector_math` | BSD-3-Clause |
| Dart package `material_color_utilities` | Apache-2.0 |
| [Material Icons](https://github.com/google/material-design-icons) font | Apache-2.0 |
| [AndroidX](https://developer.android.com/jetpack/androidx) libraries | Apache-2.0 |
| [Kotlin](https://github.com/JetBrains/kotlin) standard library, [kotlinx.coroutines](https://github.com/Kotlin/kotlinx.coroutines) and JetBrains annotations | Apache-2.0 |
| [ReLinker](https://github.com/KeepSafe/ReLinker), Guava `listenablefuture`, [JSpecify](https://github.com/jspecify/jspecify) | Apache-2.0 |

The Apache License 2.0 is included in
[assets/licenses/apache-2.0.txt](assets/licenses/apache-2.0.txt) and is also
available at <https://www.apache.org/licenses/LICENSE-2.0>.

## Documentation

`CODE_OF_CONDUCT.md` is adapted from the
[Contributor Covenant](https://www.contributor-covenant.org) 2.1, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
