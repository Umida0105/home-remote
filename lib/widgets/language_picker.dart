import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../services/haptics_service.dart';
import '../services/locale_service.dart';

/// A globe that opens the list of languages.
class LanguageButton extends StatelessWidget {
  const LanguageButton({
    super.key,
    required this.localeService,
    required this.haptics,
  });

  final LocaleService localeService;
  final HapticsService haptics;

  void _open(BuildContext context) {
    haptics.tap();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 484),
      builder: (_) =>
          _LanguageList(localeService: localeService, haptics: haptics),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => _open(context),
      tooltip: AppLocalizations.of(context).language,
      color: Theme.of(context).colorScheme.onSurface,
      icon: const Icon(Icons.language, size: 30),
    );
  }
}

class _LanguageList extends StatelessWidget {
  const _LanguageList({required this.localeService, required this.haptics});

  final LocaleService localeService;
  final HapticsService haptics;

  static final _languages = [
    for (final locale in AppLocalizations.supportedLocales)
      (locale: locale, name: lookupAppLocalizations(locale).languageName),
  ]..sort((a, b) => a.name.compareTo(b.name));

  @override
  Widget build(BuildContext context) {
    final selected = localeService.value;

    Widget tile(Locale? locale, String name) => ListTile(
      minTileHeight: 60,
      selected: locale == selected,
      leading: locale == null ? const Icon(Icons.smartphone, size: 28) : null,
      title: Text(
        name,
        locale: locale,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      ),
      trailing: locale == selected ? const Icon(Icons.check, size: 28) : null,
      onTap: () {
        haptics.tap();
        localeService.select(locale);
        Navigator.of(context).pop();
      },
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          tile(null, AppLocalizations.of(context).phoneLanguage),
          const Divider(height: 1),
          for (final (:locale, :name) in _languages) tile(locale, name),
        ],
      ),
    );
  }
}
