import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/settings.dart';
import 'app/theme.dart';
import 'data/local/state_store.dart';
import 'data/repositories/app_repository.dart';
import 'data/repositories/local_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsController.load();
  // Restores groups, expenses, settlements and the session saved on the
  // device, so nothing is lost when the app is closed.
  final repository = await LocalRepository.open(store: SharedPrefsStateStore());
  runApp(OrtakHesapApp(repository: repository, settings: settings));
}

/// Root widget: provides the repository and the settings to every screen.
class OrtakHesapApp extends StatefulWidget {
  const OrtakHesapApp({
    super.key,
    required this.repository,
    required this.settings,
  });

  final AppRepository repository;
  final SettingsController settings;

  @override
  State<OrtakHesapApp> createState() => _OrtakHesapAppState();
}

class _OrtakHesapAppState extends State<OrtakHesapApp> {
  late final GoRouter _router = buildRouter(widget.repository);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppRepository>.value(value: widget.repository),
        ChangeNotifierProvider<SettingsController>.value(
            value: widget.settings),
      ],
      child: Consumer<SettingsController>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'Ortak Hesap',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: settings.themeMode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
