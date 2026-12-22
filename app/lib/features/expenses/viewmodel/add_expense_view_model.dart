import '../../../core/money.dart';
import '../../../core/view_model.dart';
import '../../../data/models/models.dart';
import '../../../l10n/loc.dart';

/// S6 / S6b: form state and validation for a new expense.
///
/// Decision D3 "split rule?": equal -> shares computed automatically;
/// custom -> the user types an amount per member.
/// Decision D4 "total = amount?": a custom split can only be applied when the
/// shares add up to the amount; otherwise the remaining difference is shown.
///
/// The user types and sees amounts in the currency chosen in the settings
/// ([loc]); everything here is in that currency until [save], which converts
/// to lira, the currency the data is stored in.
class AddExpenseViewModel extends RepoViewModel {
  AddExpenseViewModel(super.repo, this.groupId, this.loc)
      : members = repo.membersOf(groupId),
        payerId = repo.currentUser.id {
    _participants.addAll(members.map((m) => m.id));
  }

  final String groupId;
  final Loc loc;
  final List<Member> members;

  String amountText = '';
  String title = '';
  String payerId;
  SplitType splitType = SplitType.equal;
  bool submitted = false;
  bool saving = false;

  final Set<String> _participants = {};
  Map<String, int> _custom = {};

  /// The typed amount in minor units of the shown currency.
  int? get amountMinor => loc.parse(amountText);
  int get _total => amountMinor ?? 0;

  bool isParticipant(String id) => _participants.contains(id);

  /// Shares that would be saved right now.
  Map<String, int> get shares {
    if (splitType == SplitType.custom) return Map.of(_custom);
    final ids = [
      for (final m in members)
        if (_participants.contains(m.id)) m.id,
    ];
    if (ids.isEmpty || _total <= 0) return {for (final id in ids) id: 0};
    return splitEqually(_total, ids);
  }

  int get remainingMinor => _total - shares.values.fold(0, (a, b) => a + b);

  // ------------------------------------------------------------- errors

  Msg? get amountError =>
      submitted && (amountMinor == null || amountMinor! <= 0)
          ? const Msg('Enter an amount greater than zero')
          : null;

  Msg? get titleError => submitted && title.trim().isEmpty
      ? const Msg('Add a short description')
      : null;

  Msg? get splitError {
    if (!submitted) return null;
    if (shares.isEmpty) return const Msg('Choose at least one person');
    if (remainingMinor != 0) {
      return remainingMinor > 0
          ? Msg('{amount} left to assign',
              {'amount': loc.moneyShown(remainingMinor)})
          : Msg('{amount} over the total',
              {'amount': loc.moneyShown(-remainingMinor)});
    }
    return null;
  }

  // ------------------------------------------------------------ changes

  void setAmount(String v) {
    amountText = v;
    notifyListeners();
  }

  void setTitle(String v) {
    title = v;
    notifyListeners();
  }

  void setPayer(String id) {
    payerId = id;
    notifyListeners();
  }

  void toggleParticipant(String id) {
    if (_participants.contains(id)) {
      if (_participants.length > 1) _participants.remove(id);
    } else {
      _participants.add(id);
    }
    notifyListeners();
  }

  void useEqualSplit() {
    splitType = SplitType.equal;
    notifyListeners();
  }

  /// Starting values for the custom split sheet: the equal split.
  Map<String, int> get customStart {
    if (_custom.isNotEmpty && _custom.values.fold(0, (a, b) => a + b) == _total) {
      return Map.of(_custom);
    }
    return splitEquallyAll();
  }

  Map<String, int> splitEquallyAll() => _total > 0
      ? splitEqually(_total, [for (final m in members) m.id])
      : {for (final m in members) m.id: 0};

  /// Applies a custom split. Returns false if it does not add up (D4).
  bool applyCustom(Map<String, int> values) {
    final sum = values.values.fold(0, (a, b) => a + b);
    if (sum != _total) return false;
    _custom = Map.of(values);
    splitType = SplitType.custom;
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------- save

  /// Validates and saves the expense. Returns true on success.
  Future<bool> save() async {
    submitted = true;
    notifyListeners();
    if (amountError != null || titleError != null || splitError != null) {
      return false;
    }
    saving = true;
    notifyListeners();
    try {
      // Stored in lira; the shares are scaled so they still add up exactly.
      final totalTry = loc.toTry(_total);
      await repo.addExpense(Expense(
        id: repo.nextId('e'),
        groupId: groupId,
        title: title.trim(),
        amountMinor: totalTry,
        paidBy: payerId,
        shares: scaleShares(shares, totalTry),
        date: DateTime.now(),
        splitType: splitType,
      ));
      return true;
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
