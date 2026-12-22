import '../../../core/debt_solver.dart';
import '../../../core/view_model.dart';
import '../../../data/models/models.dart';
import '../../../l10n/loc.dart';

/// S7 / S7b / S7c: who owes whom and recording payments.
/// Decision D5 "open debts?": no suggested payments -> "All settled up".
class BalancesViewModel extends RepoViewModel {
  BalancesViewModel(super.repo, this.groupId);

  final String groupId;

  Group get group => repo.groupById(groupId);
  String get meId => repo.currentUser.id;
  Map<String, int> get balances => repo.balancesOf(groupId);
  int get myBalance => balances[meId] ?? 0;
  List<Member> get members => repo.membersOf(groupId);

  /// The smallest set of payments that clears every debt.
  List<Payment> get payments => simplifyDebts(balances);
  bool get isSettled => payments.isEmpty;

  String nameOf(String id, Loc l) =>
      id == meId ? l.t('You') : repo.memberById(id).name.split(' ').first;

  /// "Ayşe pays you", "You pay Mert", "Can pays Deniz".
  String describe(Payment p, Loc l) {
    if (p.from == meId) {
      return l.t('You pay {name}', {'name': nameOf(p.to, l)});
    }
    if (p.to == meId) {
      return l.t('{name} pays you', {'name': nameOf(p.from, l)});
    }
    return l.t('{from} pays {to}',
        {'from': nameOf(p.from, l), 'to': nameOf(p.to, l)});
  }

  String summaryLabel(Loc l) {
    final name = group.name;
    if (myBalance > 0) return l.t('{name} · you are owed', {'name': name});
    if (myBalance < 0) return l.t('{name} · you owe', {'name': name});
    return l.t('{name} · you are settled up', {'name': name});
  }

  String paymentsLabel(Loc l) {
    final n = payments.length;
    return n == 1
        ? l.t('1 payment will settle the group')
        : l.t('{n} payments will settle the group', {'n': n});
  }

  /// Records that [p] has been paid.
  Future<void> markPaid(Payment p) => repo.addSettlement(Settlement(
        id: repo.nextId('s'),
        groupId: groupId,
        from: p.from,
        to: p.to,
        amountMinor: p.amountMinor,
        date: DateTime.now(),
      ));

  String confirmText(Payment p, Loc l) => p.from == meId
      ? l.t(
          'Your payment of {amount} will be recorded and everyone\'s balances in {group} will update.',
          {'amount': l.money(p.amountMinor), 'group': group.name})
      : l.t(
          '{name}\'s payment of {amount} will be recorded and everyone\'s balances in {group} will update.',
          {
            'name': nameOf(p.from, l),
            'amount': l.money(p.amountMinor),
            'group': group.name,
          });
}
