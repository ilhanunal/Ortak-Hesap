import '../../../core/view_model.dart';
import '../../../data/models/models.dart';
import '../../../l10n/loc.dart';

/// How the current user is involved in one expense.
enum ShareKind { lent, owe, none }

class ExpenseRow {
  const ExpenseRow({
    required this.expense,
    required this.payerLabel,
    required this.shareKind,
    required this.shareMinor,
  });

  final Expense expense;
  final Msg payerLabel;
  final ShareKind shareKind;

  /// Positive amount: how much the user lent or owes for this expense.
  final int shareMinor;
}

class DaySection {
  const DaySection(this.day, this.rows);
  final DateTime day;
  final List<ExpenseRow> rows;
}

/// S5: one group with its expense list and the user's balance.
class GroupDetailViewModel extends RepoViewModel {
  GroupDetailViewModel(super.repo, this.groupId);

  final String groupId;

  bool isLeaving = false;
  bool _disposed = false;

  /// Throws [GroupException] if the user cannot leave.
  Future<void> leaveGroup() async {
    isLeaving = true;
    notifyListeners();
    try {
      await repo.leaveGroup(groupId);
    } finally {
      isLeaving = false;
      // The screen may be closed before the server answers.
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Group get group => repo.groupById(groupId);
  List<Member> get members => repo.membersOf(groupId);
  int get myBalance => repo.myBalanceOf(groupId);
  Map<String, int> get balances => repo.balancesOf(groupId);

  String balanceLabel(Loc l) {
    final n = l.t('{n} members', {'n': group.memberIds.length});
    if (myBalance > 0) return '${l.t('You are owed')} · $n';
    if (myBalance < 0) return '${l.t('You owe')} · $n';
    return '${l.t('You are settled up')} · $n';
  }

  List<DaySection> get sections {
    final me = repo.currentUser.id;
    final byDay = <DateTime, List<ExpenseRow>>{};
    for (final e in repo.expensesOf(groupId)) {
      final myShare = e.shares[me] ?? 0;
      final ShareKind kind;
      final int amount;
      if (e.paidBy == me) {
        amount = e.amountMinor - myShare;
        kind = amount > 0 ? ShareKind.lent : ShareKind.none;
      } else {
        amount = myShare;
        kind = amount > 0 ? ShareKind.owe : ShareKind.none;
      }
      final payer = e.paidBy == me
          ? const Msg('Paid by you')
          : Msg('Paid by {name}',
              {'name': repo.memberById(e.paidBy).name.split(' ').first});
      final day = DateTime(e.date.year, e.date.month, e.date.day);
      byDay.putIfAbsent(day, () => []).add(ExpenseRow(
        expense: e,
        payerLabel: payer,
        shareKind: kind,
        shareMinor: amount,
      ));
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in days) DaySection(d, byDay[d]!)];
  }
}
