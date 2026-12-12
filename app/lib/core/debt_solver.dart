import '../data/models/models.dart';

/// Balance of every member of a group, in minor units.
///
/// balance = what the member paid - their shares
///           + settlements they received - settlements they paid.
/// A positive balance means the member is owed money; a negative balance means
/// they owe money. Balances of a group always add up to zero.
Map<String, int> computeBalances({
  required List<String> memberIds,
  required List<Expense> expenses,
  List<Settlement> settlements = const [],
}) {
  final balances = {for (final id in memberIds) id: 0};
  for (final e in expenses) {
    balances[e.paidBy] = (balances[e.paidBy] ?? 0) + e.amountMinor;
    e.shares.forEach((id, share) {
      balances[id] = (balances[id] ?? 0) - share;
    });
  }
  for (final s in settlements) {
    // The payer gave money away (their debt shrinks), the receiver got it.
    balances[s.from] = (balances[s.from] ?? 0) + s.amountMinor;
    balances[s.to] = (balances[s.to] ?? 0) - s.amountMinor;
  }
  return balances;
}

/// Simplifies debts with a greedy algorithm (at most n-1 payments):
///
/// repeatedly match the largest creditor with the largest debtor and let the
/// debtor pay the smaller of the two amounts. Ties are broken by member id so
/// the result is deterministic.
List<Payment> simplifyDebts(Map<String, int> balances) {
  final creditors = <String, int>{
    for (final e in balances.entries)
      if (e.value > 0) e.key: e.value,
  };
  final debtors = <String, int>{
    for (final e in balances.entries)
      if (e.value < 0) e.key: -e.value,
  };

  String largest(Map<String, int> m) {
    final ids = m.keys.toList()..sort();
    var best = ids.first;
    for (final id in ids) {
      if (m[id]! > m[best]!) best = id;
    }
    return best;
  }

  final payments = <Payment>[];
  while (creditors.isNotEmpty && debtors.isNotEmpty) {
    final c = largest(creditors);
    final d = largest(debtors);
    final pay = creditors[c]! < debtors[d]! ? creditors[c]! : debtors[d]!;
    payments.add(Payment(from: d, to: c, amountMinor: pay));
    creditors[c] = creditors[c]! - pay;
    debtors[d] = debtors[d]! - pay;
    if (creditors[c] == 0) creditors.remove(c);
    if (debtors[d] == 0) debtors.remove(d);
  }
  return payments;
}
