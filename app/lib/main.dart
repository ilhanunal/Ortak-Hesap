import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/settings.dart';
import 'app/theme.dart';
import 'data/local/state_store.dart';
import 'data/rates/rates_repository.dart';
import 'data/repositories/app_repository.dart';
import 'data/repositories/firebase_repository.dart';
import 'data/repositories/local_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsController.load();
  final repository = await _openRepository();
  runApp(OrtakHesapApp(repository: repository, settings: settings));
}

/// Firebase (accounts, cloud data, offline cache) when it can be started;
/// otherwise the on-device repository, so the app always opens.
Future<AppRepository> _openRepository() async {
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    // Phones keep an offline cache. In browsers (especially Safari on iPhone)
    // the cache and streaming connection can stall, so the web version uses
    // long polling without a cache.
    FirebaseFirestore.instance.settings = kIsWeb
        ? const Settings(
            persistenceEnabled: false, webExperimentalForceLongPolling: true)
        : const Settings(persistenceEnabled: true);
    // Wait for the saved session so a signed-in user skips sign-in.
    await FirebaseAuth.instance
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 5), onTimeout: () => null);
    return FirebaseRepository();
  } catch (e) {
    debugPrint('Firebase is not available, using local data: $e');
    return LocalRepository.open(store: SharedPrefsStateStore());
  }
}

/// Root widget: provides the repository and the settings to every screen.
class OrtakHesapApp extends StatefulWidget {
  const OrtakHesapApp({
    super.key,
    required this.repository,
    required this.settings,
    this.rates,
  });

  final AppRepository repository;
  final SettingsController settings;

  /// Exchange rate source; tests pass a fake one.
  final RatesRepository? rates;

  @override
  State<OrtakHesapApp> createState() => _OrtakHesapAppState();
}

class _OrtakHesapAppState extends State<OrtakHesapApp> {
  late final GoRouter _router = buildRouter(widget.repository);
  late final RatesRepository _rates = widget.rates ??
      RatesRepository(
        client: http.Client(),
        cache: SharedPrefsStateStore(key: 'ortak_hesap_rates_v1'),
      );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<RatesRepository>.value(value: _rates),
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
