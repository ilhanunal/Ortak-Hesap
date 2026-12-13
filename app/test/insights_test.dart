import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/core/insights.dart';
import 'package:ortak_hesap/data/local/state_store.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/rates/rates_repository.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:ortak_hesap/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _answer = '{"amount":1.0,"base":"TRY","date":"2026-12-11",'
    '"rates":{"EUR":0.018,"GBP":0.015,"USD":0.02}}';

http.Client _online() => MockClient((_) async => http.Response(_answer, 200));
http.Client _offline() =>
    MockClient((_) async => throw http.ClientException('no network'));

Expense _expense(int amount, DateTime date, {String payer = 'me'}) =>
    Expense.equal(
      id: '$amount-$date',
      groupId: 'g',
      title: 't',
      amountMinor: amount,
      paidBy: payer,
      memberIds: ['me', 'can'],
      date: date,
    );

void main() {
  group('calculations', () {
    final now = DateTime(2026, 12, 10, 15);
    final expenses = [
      _expense(10000, DateTime(2026, 12, 10, 9)),
      _expense(5000, DateTime(2026, 12, 8, 20), payer: 'can'),
      _expense(7000, DateTime(2026, 11, 30, 12)),
    ];

    test('only this month is counted', () {
      expect(totalOf(expensesInMonth(expenses, now)), 15000);
    });

    test('daily totals cover seven days ending today', () {
      final days = dailyTotals(expenses, now);
      expect(days.length, 7);
      expect(days.last.minor, 10000);
      expect(days[4].minor, 5000);
      expect(days.first.day, DateTime(2026, 12, 4));
    });

    test('daily totals cross a month boundary', () {
      final days = dailyTotals(expenses, DateTime(2026, 12, 2));
      expect(days.fold<int>(0, (s, d) => s + d.minor), 7000);
    });

    test('paid by member', () {
      final paid = paidByMember(['me', 'can'], expensesInMonth(expenses, now));
      expect(paid, {'me': 10000, 'can': 5000});
    });

    test('forecast extends the daily average to the whole month', () {
      // 150,00 in 10 days of a 31 day month -> 465,00.
      expect(forecastMonthEnd(15000, now), 46500);
      expect(forecastMonthEnd(0, now), 0);
    });
  });

  group('exchange rates', () {
    test('fresh rates are converted and saved', () async {
      final cache = MemoryStateStore();
      final repo = RatesRepository(client: _online(), cache: cache);
      final result = await repo.fetch();
      expect(result.fromCache, isFalse);
      expect(result.rates.convert(10000, 'USD'), closeTo(2.0, 1e-9));
      expect(cache.value, contains('2026-12-11'));
    });

    test('offline falls back to the saved rates', () async {
      final cache = MemoryStateStore();
      await RatesRepository(client: _online(), cache: cache).fetch();
      final result =
          await RatesRepository(client: _offline(), cache: cache).fetch();
      expect(result.fromCache, isTrue);
      expect(result.rates.date, '2026-12-11');
    });

    test('offline without a saved copy is a readable error', () async {
      final repo =
          RatesRepository(client: _offline(), cache: MemoryStateStore());
      expect(repo.fetch(), throwsA(isA<RatesException>()));
    });

    test('a server error or bad answer also uses the error path', () async {
      for (final body in ['oops', '{"date":"x","rates":{}}']) {
        final repo = RatesRepository(
          client: MockClient((_) async => http.Response(body, 200)),
          cache: MemoryStateStore(),
        );
        await expectLater(repo.fetch(), throwsA(isA<RatesException>()));
      }
      final repo = RatesRepository(
        client: MockClient((_) async => http.Response('no', 500)),
        cache: MemoryStateStore(),
      );
      await expectLater(repo.fetch(), throwsA(isA<RatesException>()));
    });

    test('asks the API for Turkish lira over HTTPS', () {
      expect(RatesRepository.endpoint.scheme, 'https');
      expect(RatesRepository.endpoint.queryParameters['base'], 'TRY');
    });
  });

  testWidgets('insights screen shows forecast, chart and converted totals',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = await SettingsController.load();
    await tester.pumpWidget(OrtakHesapApp(
      repository: LocalRepository(signedIn: true),
      settings: settings,
      rates: RatesRepository(client: _online(), cache: MemoryStateStore()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flat 4B'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Insights'));
    await tester.pumpAndSettle();

    expect(find.text('Flat 4B insights'), findsOneWidget);
    expect(find.textContaining('At this pace'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('USD'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('2026-12-11'), findsOneWidget);
  });
}
