import '../data/models/models.dart';

/// Pure calculations behind the Insights screen (spending chart and budget
/// forecast). No Flutter code here, so they are easy to unit test.

/// Expenses dated in the same calendar month as [now].
List<Expense> expensesInMonth(List<Expense> expenses, DateTime now) => [
      for (final e in expenses)
        if (e.date.year == now.year && e.date.month == now.month) e,
    ];

int totalOf(List<Expense> expenses) =>
    expenses.fold(0, (sum, e) => sum + e.amountMinor);

class DayTotal {
  const DayTotal(this.day, this.minor);
  final DateTime day;
  final int minor;
}

/// Spending of each of the last [days] days, oldest first, ending today.
List<DayTotal> dailyTotals(List<Expense> expenses, DateTime now,
    {int days = 7}) {
  return [
    for (var back = days - 1; back >= 0; back--)
      () {
        final day = DateTime(now.year, now.month, now.day - back);
        final sum = expenses
            .where((e) =>
                e.date.year == day.year &&
                e.date.month == day.month &&
                e.date.day == day.day)
            .fold<int>(0, (s, e) => s + e.amountMinor);
        return DayTotal(day, sum);
      }(),
  ];
}

/// memberId -> how much that member paid.
Map<String, int> paidByMember(List<String> memberIds, List<Expense> expenses) {
  final paid = {for (final id in memberIds) id: 0};
  for (final e in expenses) {
    paid[e.paidBy] = (paid[e.paidBy] ?? 0) + e.amountMinor;
  }
  return paid;
}

/// Month-end estimate if spending continues at the average daily pace so far:
/// spent / days passed * days in the month.
int forecastMonthEnd(int spentMinor, DateTime now) {
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
  return (spentMinor * daysInMonth / now.day).round();
}
