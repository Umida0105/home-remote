import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'data/ir_database_service.dart';
import 'screens/home_screen.dart';
import 'services/ir_service.dart';

void main() {
  runApp(MainApp(databaseService: IrDatabaseService()));
}

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    required this.databaseService,
    this.irService = const IrService(),
  });

  final IrDatabaseService databaseService;
  final IrService irService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ev Kumandası',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeScreen(databaseService: databaseService, irService: irService),
    );
  }
}
