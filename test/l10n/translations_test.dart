import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/l10n/generated/app_localizations.dart';

const _languages = {
  'ar', 'de', 'en', 'es', 'fa', 'fr', 'hi', 'id', 'it', 'ja', //
  'ko', 'nl', 'pl', 'pt', 'ru', 'th', 'tr', 'uk', 'vi', 'zh',
};

Map<String, String> _messages(String language) {
  final json = jsonDecode(
    File('lib/l10n/app_$language.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

Set<String> _placeholders(String message) => {
  for (final match in RegExp(r'\{(\w+)\}').allMatches(message)) match[1]!,
};

void main() {
  final template = _messages('en');

  test('all languages are offered, English first', () {
    final offered = [
      for (final locale in AppLocalizations.supportedLocales)
        locale.languageCode,
    ];
    expect(offered, unorderedEquals(_languages));
    // Flutter falls back to the first one.
    expect(offered.first, 'en');
  });

  for (final language in _languages) {
    test('$language has every text', () {
      expect(AppLocalizations.delegate.isSupported(Locale(language)), isTrue);
      final messages = _messages(language);
      final missing = template.keys.toSet().difference(messages.keys.toSet());
      final unknown = messages.keys.toSet().difference(template.keys.toSet());
      expect(missing, isEmpty);
      expect(unknown, isEmpty);
      messages.forEach((key, message) {
        expect(message.trim(), isNotEmpty, reason: key);
        expect(
          _placeholders(message),
          _placeholders(template[key]!),
          reason: key,
        );
      });
    });
  }

  test('the launcher shows the name of the app in every language', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="@string/app_name"'));
    for (final language in _languages) {
      final folder = switch (language) {
        'en' => 'values',
        // Android still looks up Indonesian under its old code.
        'id' => 'values-in',
        _ => 'values-$language',
      };
      final xml = File('android/app/src/main/res/$folder/strings.xml')
          .readAsStringSync();
      final name = RegExp('<string name="app_name">(.*)</string>')
          .firstMatch(xml)![1];
      expect(name, _messages(language)['appTitle'], reason: language);
    }
  });

  test('no language is a copy of English', () {
    for (final language in _languages.difference({'en'})) {
      final messages = _messages(language);
      final same = template.keys.where((key) => messages[key] == template[key]);
      expect(same.length, lessThan(template.length / 4), reason: language);
    }
  });
}
