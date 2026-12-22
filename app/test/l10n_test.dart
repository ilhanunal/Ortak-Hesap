import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/core/money.dart';
import 'package:ortak_hesap/data/local/state_store.dart';
import 'package:ortak_hesap/data/rates/rates_repository.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:ortak_hesap/l10n/loc.dart';
import 'package:ortak_hesap/l10n/tr.dart';
import 'package:ortak_hesap/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

const _answer = '{"amount":1.0,"base":"TRY","date":"2026-12-11",'
    '"rates":{"EUR":0.018,"GBP":0.015,"USD":0.02}}';

RatesRepository _rates({bool online = true}) => RatesRepository(
      client: online
          ? MockClient((_) async => http.Response(_answer, 200))
          : MockClient((_) async => throw http.ClientException('offline')),
      cache: MemoryStateStore(),
    );

Future<SettingsController> _pump(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  bool online = true,
  FakeNotifier? notifier,
}) async {
  // A tall screen, so the whole settings list is built.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final settings = await SettingsController.load();
  await tester.pumpWidget(OrtakHesapApp(
    repository: LocalRepository(signedIn: true),
    settings: settings,
    rates: _rates(online: online),
    notifier: notifier ?? FakeNotifier(),
  ));
  await tester.pumpAndSettle();
  return settings;
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.text('Profile').last);
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String current, String wanted) async {
  await tester.tap(find.text(current));
  await tester.pumpAndSettle();
  await tester.tap(find.text(wanted).last);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Loc', () {
    test('numbers follow the language', () {
      const tr = Loc(lang: 'tr');
      const en = Loc();
      expect(tr.money(125050), '₺1.250,50');
      expect(en.money(125050), '₺1,250.50');
      expect(tr.money(-8000), '-₺80,00');
      expect(en.moneySigned(12000), '+ ₺120.00');
      expect(en.moneySigned(-8000), '− ₺80.00');
      expect(tr.moneySigned(0), '₺0,00');
    });

    test('another currency is converted with the rate and back', () {
      const usd = Loc(currency: 'USD', rate: 0.02);
      expect(usd.money(100000), r'$20.00'); // 1000 TRY
      expect(usd.toTry(usd.fromTry(123456)), closeTo(123456, 30));
      expect(usd.toTry(1000), 50000); // $10.00 = 500 TRY
      const eur = Loc(lang: 'tr', currency: 'EUR', rate: 0.018);
      expect(eur.money(100000), '€18,00');
    });

    test('typed amounts are read the way the language writes them', () {
      const tr = Loc(lang: 'tr');
      const en = Loc();
      expect(tr.parse('1.250'), 125000);
      expect(tr.parse('12,5'), 1250);
      expect(en.parse('1,250'), 125000);
      expect(en.parse('1,250.50'), 125050);
      expect(en.parse('12,50'), 1250);
      expect(en.parse('12.5'), 1250);
      expect(en.parse('abc'), isNull);
    });

    test('scaled shares always add up to the new total', () {
      final shares = {'a': 3333, 'b': 3333, 'c': 3334};
      for (final total in [1, 99, 10000, 50001, 123457]) {
        final scaled = scaleShares(shares, total);
        expect(scaled.values.fold<int>(0, (a, b) => a + b), total);
        expect(scaled.values.every((v) => v >= 0), isTrue);
      }
      expect(scaleShares({'a': 100, 'b': 100}, 100), {'a': 50, 'b': 50});
    });

    test('every text used in the code has a Turkish translation', () {
      final pattern = RegExp(
          r'''(?:\.t|\.tr|Msg|AuthException|GroupException)\(\s*(['"])((?:\\.|(?!\1).)*)\1''',
          dotAll: true);
      final missing = <String>{};
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => !f.path.endsWith('tr.dart'))) {
        final text = file.readAsStringSync();
        for (final m in pattern.allMatches(text)) {
          final key = m.group(2)!.replaceAll(r"\'", "'").replaceAll(r'\"', '"');
          if (!turkish.containsKey(key)) missing.add(key);
        }
      }
      expect(missing, isEmpty);
    });

    test('Turkish texts keep the same placeholders as English', () {
      final placeholder = RegExp(r'\{(\w+)\}');
      turkish.forEach((en, tr) {
        expect(
          placeholder.allMatches(tr).map((m) => m.group(1)).toSet(),
          placeholder.allMatches(en).map((m) => m.group(1)).toSet(),
          reason: en,
        );
      });
    });
  });

  group('settings', () {
    test('language and currency are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = await SettingsController.load();
      settings.attachRates(_rates());
      await settings.setLanguage('tr');
      expect(await settings.setCurrency('USD'), isTrue);
      expect(settings.loc.currency, 'USD');

      final again = await SettingsController.load();
      expect(again.language, 'tr');
      expect(again.currency, 'USD');
      expect(again.loc.currency, 'TRY', reason: 'rates are not loaded yet');
    });

    test('a currency cannot be chosen without any exchange rate', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = await SettingsController.load();
      settings.attachRates(_rates(online: false));
      expect(await settings.setCurrency('EUR'), isFalse);
      expect(settings.currency, 'TRY');
      expect(await settings.setCurrency('TRY'), isTrue);
    });

    test('an unknown language is ignored', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = await SettingsController.load();
      await settings.setLanguage('tr');
      await settings.setLanguage('de');
      expect(settings.language, 'tr');
    });
  });

  group('screens', () {
    testWidgets('the whole app switches to Turkish', (tester) async {
      await _pump(tester);
      expect(find.text('My Groups'), findsOneWidget);
      await _openProfile(tester);
      await _pick(tester, 'English', 'Türkçe');
      expect(find.text('Dil'), findsOneWidget);
      expect(find.text('Bildirimler'), findsOneWidget);
      expect(find.text('Çıkış yap'), findsOneWidget);

      await tester.tap(find.text('Gruplar').last);
      await tester.pumpAndSettle();
      expect(find.text('Gruplarım'), findsOneWidget);
      expect(find.textContaining('120,00'), findsOneWidget);
      expect(find.text('4 üye'), findsOneWidget);
    });

    testWidgets('Turkish is used from the start on a Turkish phone',
        (tester) async {
      await _pump(tester, prefs: {'language': 'tr'});
      expect(find.text('Gruplarım'), findsOneWidget);
    });

    testWidgets('the chosen currency changes every amount', (tester) async {
      await _pump(tester);
      expect(find.textContaining('120.00'), findsOneWidget);
      await _openProfile(tester);
      await _pick(tester, '₺ Turkish lira', r'$ US dollar');
      await tester.tap(find.text('Groups').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('120.00'), findsNothing);
      expect(find.textContaining(r'$2.40'), findsOneWidget); // 120 TRY
      expect(find.textContaining(r'$1.00'), findsWidgets); // trip: 50 TRY
    });

    testWidgets('a currency without exchange rates is refused',
        (tester) async {
      final settings = await _pump(tester, online: false);
      await _openProfile(tester);
      await _pick(tester, '₺ Turkish lira', '€ Euro');
      expect(settings.currency, 'TRY');
      expect(find.text('Exchange rates are unavailable. Check your connection.'),
          findsOneWidget);
    });

    testWidgets('an expense typed in dollars is stored in lira',
        (tester) async {
      final settings = await _pump(tester);
      await settings.setCurrency('USD');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Flat 4B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add expense'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '10.00');
      await tester.enterText(find.byType(TextField).at(1), 'Taxi');
      await tester.scrollUntilVisible(find.text('Save expense'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Save expense'));
      await tester.pumpAndSettle();

      expect(find.text('Taxi'), findsOneWidget);
      expect(find.text(r'$10.00'), findsOneWidget);
      final repo = tester
          .widget<OrtakHesapApp>(find.byType(OrtakHesapApp))
          .repository;
      final taxi = repo.expensesOf('flat').firstWhere((e) => e.title == 'Taxi');
      expect(taxi.amountMinor, 50000); // $10 at 0.02 = 500 TRY
      expect(taxi.shares.values.fold<int>(0, (a, b) => a + b), 50000);
    });
  });
}
