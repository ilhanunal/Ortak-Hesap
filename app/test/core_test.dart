import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ortak_hesap/core/debt_solver.dart';
import 'package:ortak_hesap/core/money.dart';
import 'package:ortak_hesap/data/models/models.dart';

void main() {
  group('splitEqually', () {
    test('gives the extra kurus to the first members (PDF example)', () {
      final s = splitEqually(8690, ['you', 'ayse', 'mert', 'can']);
      expect(s.values.toList(), [2173, 2173, 2172, 2172]);
      expect(s.values.reduce((a, b) => a + b), 8690);
    });

    test('12450 between 4 -> 3113, 3113, 3112, 3112', () {
      final s = splitEqually(12450, ['a', 'b', 'c', 'd']);
      expect(s.values.toList(), [3113, 3113, 3112, 3112]);
    });

    test('exact division has no remainder', () {
      final s = splitEqually(35000, ['a', 'b', 'c', 'd']);
      expect(s.values.toSet(), {8750});
    });

    test('shares always sum to the total (property)', () {
      final rnd = Random(42);
      for (var i = 0; i < 500; i++) {
        final n = 1 + rnd.nextInt(9);
        final total = rnd.nextInt(2000000);
        final ids = List.generate(n, (k) => 'm$k');
        final s = splitEqually(total, ids);
        expect(s.values.fold<int>(0, (a, b) => a + b), total);
        final min = s.values.reduce(min2);
        final max = s.values.reduce(max2);
        expect(max - min <= 1, isTrue);
      }
    });

    test('rejects an empty group', () {
      expect(() => splitEqually(100, []), throwsArgumentError);
    });
  });

  group('splitByPercent', () {
    test('rounds down and hands leftovers to the first members', () {
      final s = splitByPercent(1000, {'a': 33, 'b': 33, 'c': 34});
      expect(s.values.fold<int>(0, (a, b) => a + b), 1000);
    });

    test('requires 100 percent', () {
      expect(() => splitByPercent(1000, {'a': 50, 'b': 40}), throwsArgumentError);
    });
  });

  group('formatting and parsing', () {
    test('formats Turkish lira', () {
      expect(formatTry(125050), contains('1.250,50'));
      expect(formatTry(125050), contains('₺'));
      expect(formatAmount(8690), '86,90');
      expect(formatAmount(5), '0,05');
    });

    test('signed amounts carry a sign, zero has none', () {
      expect(formatSigned(12000), startsWith('+ '));
      expect(formatSigned(-8000), startsWith('− '));
      expect(formatSigned(0), isNot(contains('+')));
    });

    test('parses user input', () {
      expect(parseAmount('86,90'), 8690);
      expect(parseAmount('86.90'), 8690);
      expect(parseAmount('1.250,50'), 125050);
      expect(parseAmount('1,250.50'), 125050);
      expect(parseAmount('1.250'), 125000);
      expect(parseAmount('86'), 8600);
      expect(parseAmount('₺ 12,5'), 1250);
      expect(parseAmount(''), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount('12,345'), isNull);
    });
  });

  group('Expense validation (decision D4)', () {
    test('custom shares that do not match the total are invalid', () {
      final e = Expense(
        id: '1',
        groupId: 'g',
        title: 'Groceries',
        amountMinor: 8690,
        paidBy: 'you',
        shares: {'you': 4000, 'ayse': 2000, 'mert': 1240, 'can': 1000},
        date: DateTime(2026, 11, 12),
        splitType: SplitType.custom,
      );
      expect(e.remainingMinor, 450); // matches the "₺4,50 left" banner (S6b)
      expect(e.isValid, isFalse);
    });

    test('equal expense is valid', () {
      final e = Expense.equal(
        id: '1',
        groupId: 'g',
        title: 'Groceries',
        amountMinor: 8690,
        paidBy: 'you',
        memberIds: ['you', 'ayse', 'mert', 'can'],
        date: DateTime(2026, 11, 12),
      );
      expect(e.isValid, isTrue);
    });
  });

  group('balances and debt simplification', () {
    final members = ['you', 'ayse', 'mert', 'can'];

    Expense expense(String id, int amount, String payer) => Expense.equal(
          id: id,
          groupId: 'flat',
          title: id,
          amountMinor: amount,
          paidBy: payer,
          memberIds: members,
          date: DateTime(2026, 11, 12),
        );

    test('balances of a group add up to zero', () {
      final b = computeBalances(memberIds: members, expenses: [
        expense('groceries', 8690, 'you'),
        expense('internet', 35000, 'mert'),
        expense('cleaning', 12450, 'you'),
        expense('pizza', 26000, 'ayse'),
      ]);
      expect(b.values.fold<int>(0, (a, c) => a + c), 0);
    });

    test('Flat 4B example from the PDF: two payments settle everything', () {
      final b = {'you': 12000, 'ayse': -8000, 'mert': -4000, 'can': 0};
      final p = simplifyDebts(b);
      expect(p.length, 2);
      expect(p, contains(const Payment(from: 'ayse', to: 'you', amountMinor: 8000)));
      expect(p, contains(const Payment(from: 'mert', to: 'you', amountMinor: 4000)));
    });

    test('a settlement reduces the debt', () {
      final base = computeBalances(memberIds: members, expenses: [
        expense('pizza', 26000, 'ayse'),
      ]);
      // you owe ayse 6500; paying it back clears both balances.
      final after = computeBalances(
        memberIds: members,
        expenses: [expense('pizza', 26000, 'ayse')],
        settlements: [
          Settlement(
            id: 's',
            groupId: 'flat',
            from: 'you',
            to: 'ayse',
            amountMinor: 6500,
            date: DateTime(2026, 11, 13),
          ),
        ],
      );
      expect(base['you'], -6500);
      expect(after['you'], 0);
      expect(after.values.fold<int>(0, (a, c) => a + c), 0);
    });

    test('simplified payments clear every balance, at most n-1 payments', () {
      final rnd = Random(7);
      for (var i = 0; i < 300; i++) {
        final n = 2 + rnd.nextInt(7);
        final ids = List.generate(n, (k) => 'm$k');
        final expenses = <Expense>[
          for (var k = 0; k < 1 + rnd.nextInt(8); k++)
            Expense.equal(
              id: 'e$k',
              groupId: 'g',
              title: 'e$k',
              amountMinor: 1 + rnd.nextInt(100000),
              paidBy: ids[rnd.nextInt(n)],
              memberIds: ids,
              date: DateTime(2026, 11, 12),
            ),
        ];
        final balances = computeBalances(memberIds: ids, expenses: expenses);
        final payments = simplifyDebts(balances);
        expect(payments.length <= n - 1, isTrue);

        final cleared = Map<String, int>.from(balances);
        for (final p in payments) {
          expect(p.amountMinor > 0, isTrue);
          cleared[p.from] = cleared[p.from]! + p.amountMinor;
          cleared[p.to] = cleared[p.to]! - p.amountMinor;
        }
        expect(cleared.values.every((v) => v == 0), isTrue);
      }
    });
  });

  test('Member initials are Turkish-aware', () {
    expect(const Member(id: '1', name: 'ilhan ünal').initials, 'İÜ');
    expect(const Member(id: '2', name: 'Ayşe Yılmaz').initials, 'AY');
  });
}

int min2(int a, int b) => a < b ? a : b;
int max2(int a, int b) => a > b ? a : b;
