import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';

/// The language chosen in the app, or null to follow the phone.
///
/// The choice is only stored on the phone.
class LocaleService extends ValueNotifier<Locale?> {
  LocaleService() : super(null);

  static const channel = MethodChannel('io.github.homeremote/settings');

  /// Reads the stored choice. Languages that are no longer offered are ignored.
  Future<void> load() async {
    final code = await _invoke('getLanguage');
    for (final locale in AppLocalizations.supportedLocales) {
      if (locale.languageCode == code) value = locale;
    }
  }

  Future<void> select(Locale? locale) async {
    value = locale;
    await _invoke('setLanguage', locale?.languageCode);
  }

  Future<String?> _invoke(String method, [String? argument]) async {
    try {
      return await channel.invokeMethod<String>(method, argument);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
