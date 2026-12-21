import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Shown at the top of the licence page.
const appLegalese =
    'Copyright (C) 2026 Home Remote contributors\n'
    'GPL-3.0-or-later. This app comes with no warranty.\n'
    'https://github.com/Umida0105/home-remote';

const _apachePath = 'assets/licenses/apache-2.0.txt';

/// What the APK contains under the Apache License 2.0 apart from Dart packages.
const _apacheComponents = [
  'AndroidX',
  'Guava ListenableFuture',
  'JSpecify',
  'JetBrains annotations',
  'Kotlin',
  'Material Icons',
  'ReLinker',
  'kotlinx.coroutines',
];

/// Adds to the licence page what the Flutter build cannot find on its own: the
/// adapted code, the IR data and the Apache-2.0 components.
void registerAppLicenses() => LicenseRegistry.addLicense(_licenses);

Stream<LicenseEntry> _licenses() async* {
  yield const LicenseEntryWithLineBreaks(
    ['IRremoteESP8266'],
    'The air conditioner encoders are adapted from IRremoteESP8266 '
    '(https://github.com/crankyoldgit/IRremoteESP8266), which is licensed '
    'under LGPL-2.1.\n\n'
    'Copyright Ken Shirriff, David Conran, Mark Szabo and other '
    'contributors.\n\n'
    'Only the parts needed for sending were taken, and they were rewritten in '
    'Dart in 2026. The adapted code is distributed under GPL-3.0-or-later, as '
    'section 3 of the LGPL-2.1 allows.',
  );
  yield const LicenseEntryWithLineBreaks(
    ['Flipper-IRDB'],
    'The recorded IR codes come from Flipper-IRDB '
    '(https://github.com/Lucaslhm/Flipper-IRDB) and are dedicated to the '
    'public domain under CC0-1.0.\n\n'
    'Brand and model names are trademarks of their owners, who do not endorse '
    'this app.',
  );
  final apache = await rootBundle.loadString(_apachePath);
  yield LicenseEntryWithLineBreaks(
    _apacheComponents,
    // A checkout on Windows may have changed the line endings.
    apache.replaceAll('\r\n', '\n'),
  );
}
