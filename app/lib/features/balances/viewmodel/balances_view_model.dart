import '../../../core/debt_solver.dart';
import '../../../core/money.dart';
import '../../../core/view_model.dart';
import '../../../data/models/models.dart';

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

  String nameOf(String id) =>
      id == meId ? 'You' : repo.memberById(id).name.split(' ').first;

  /// "Ayşe pays you", "You pay Mert", "Can pays Deniz".
  String describe(Payment p) {
    if (p.from == meId) return 'You pay ${nameOf(p.to)}';
    if (p.to == meId) return '${nameOf(p.from)} pays you';
    return '${nameOf(p.from)} pays ${nameOf(p.to)}';
  }

  String get summaryLabel {
    if (myBalance > 0) return '${group.name} · you are owed';
    if (myBalance < 0) return '${group.name} · you owe';
    return '${group.name} · you are settled up';
  }

  String get paymentsLabel {
    final n = payments.length;
    return n == 1 ? '1 payment will settle the group' : '$n payments will settle the group';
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

  String confirmText(Payment p) =>
      '${nameOf(p.from) == 'You' ? 'Your' : "${nameOf(p.from)}'s"} payment of '
      '${formatTry(p.amountMinor)} will be recorded and everyone\'s balances in '
      '${group.name} will update.';
}
