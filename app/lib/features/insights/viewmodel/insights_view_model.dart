import '../../../core/insights.dart';
import '../../../core/view_model.dart';
import '../../../data/models/models.dart';
import '../../../data/rates/rates_repository.dart';
import '../../../l10n/loc.dart';

/// State of the Insights screen: spending chart, budget forecast and the
/// month's total in other currencies (loaded from the network).
class InsightsViewModel extends RepoViewModel {
  InsightsViewModel(super.repo, this._ratesRepository, this.groupId,
      {DateTime? now})
      : now = now ?? DateTime.now() {
    loadRates();
  }

  final RatesRepository _ratesRepository;
  final String groupId;
  final DateTime now;

  RatesResult? rates;
  Msg? ratesError;
  bool loadingRates = false;
  bool _disposed = false;

  Group get group => repo.groupById(groupId);
  List<Member> get members => repo.membersOf(groupId);

  List<Expense> get _month =>
      expensesInMonth(repo.expensesOf(groupId), now);

  int get monthTotal => totalOf(_month);

  int get myShare => _month.fold(
      0, (sum, e) => sum + (e.shares[repo.currentUser.id] ?? 0));

  int get forecast => forecastMonthEnd(monthTotal, now);

  List<DayTotal> get lastWeek => dailyTotals(repo.expensesOf(groupId), now);

  Map<String, int> get paid => paidByMember(group.memberIds, _month);

  String nameOf(Member m, Loc l) =>
      m.id == repo.currentUser.id ? l.t('You') : m.name.split(' ').first;

  Future<void> loadRates() async {
    loadingRates = true;
    ratesError = null;
    _notify();
    try {
      rates = await _ratesRepository.fetch();
    } on RatesException catch (e) {
      ratesError = Msg(e.message);
    } finally {
      loadingRates = false;
      _notify();
    }
  }

  // The network answer may arrive after the screen was closed.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
