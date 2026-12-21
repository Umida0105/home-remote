import 'package:material_ui/material_ui.dart';

import 'core/app_licenses.dart';
import 'core/app_theme.dart';
import 'data/ir_database_service.dart';
import 'l10n/generated/app_localizations.dart';
import 'screens/home_screen.dart';
import 'services/ir_service.dart';
import 'services/locale_service.dart';
import 'services/remote_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAppLicenses();
  final localeService = LocaleService();
  final remoteStore = RemoteStore();
  // Before the first frame, so that the app never opens in another language or
  // without the saved remotes.
  await Future.wait([localeService.load(), remoteStore.load()]);
  runApp(
    MainApp(
      databaseService: IrDatabaseService(),
      localeService: localeService,
      remoteStore: remoteStore,
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    required this.databaseService,
    required this.localeService,
    required this.remoteStore,
    this.irService = const IrService(),
  });

  final IrDatabaseService databaseService;
  final LocaleService localeService;
  final RemoteStore remoteStore;
  final IrService irService;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: localeService,
      builder: (_, locale, _) => MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: HomeScreen(
          databaseService: databaseService,
          localeService: localeService,
          remoteStore: remoteStore,
          irService: irService,
        ),
      ),
    );
  }
}
