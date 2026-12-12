import 'dart:async';
import 'dart:convert';

import '../local/state_store.dart';
import '../models/models.dart';
import 'app_repository.dart';

/// Repository that keeps all data in memory and saves it on the device after
/// every change (see [StateStore]). Created with [LocalRepository.open], which
/// restores the last saved state.
///
/// First start: realistic demo data is seeded. Balances are never hard-coded;
/// they are computed from the expenses, so every screen stays consistent. The
/// Flat 4B seed matches the Figma mockups: You +120, Ayşe -80, Mert -40, Can 0.
class LocalRepository extends AppRepository {
  LocalRepository({DateTime? now, bool signedIn = false, this._store}) {
    _signedIn = signedIn;
    _seed(now ?? DateTime.now());
  }

  /// Creates the repository and restores the saved state, if there is one.
  static Future<LocalRepository> open({
    StateStore? store,
    DateTime? now,
    bool signedIn = false,
  }) async {
    final repo = LocalRepository(now: now, signedIn: signedIn, store: store);
    await repo._restore();
    return repo;
  }

  static const _me = Member(id: 'me', name: 'İlhan Ünal');
  static const _schemaVersion = 1;

  final StateStore? _store;
  final Map<String, Member> _members = {
    for (final m in const [
      _me,
      Member(id: 'ayse', name: 'Ayşe Kaya'),
      Member(id: 'mert', name: 'Mert Demir'),
      Member(id: 'can', name: 'Can Aydın'),
      Member(id: 'deniz', name: 'Deniz Yılmaz'),
      Member(id: 'elif', name: 'Elif Şahin'),
    ])
      m.id: m,
  };
  final List<Group> _groups = [];
  final List<Expense> _expenses = [];
  final List<Settlement> _settlements = [];
  bool _signedIn = false;
  int _idCounter = 0;

  @override
  bool get isSignedIn => _signedIn;

  @override
  Member get currentUser => _me;

  @override
  String nextId(String prefix) {
    _idCounter++;
    return '$prefix$_idCounter';
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
    bool createAccount = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!email.contains('@') || password.length < 6) {
      throw const AuthException(
        'Check your e-mail and password (at least 6 characters).',
      );
    }
    _signedIn = true;
    _persist();
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _persist();
    notifyListeners();
  }

  @override
  List<Group> get groups =>
      _groups.where((g) => g.memberIds.contains(_me.id)).toList();

  @override
  Group groupById(String id) => _groups.firstWhere((g) => g.id == id);

  @override
  Group? groupByInviteCode(String code) {
    final c = code.trim().toUpperCase();
    for (final g in _groups) {
      if (g.inviteCode == c) return g;
    }
    return null;
  }

  @override
  Member memberById(String id) => _members[id] ?? Member(id: id, name: id);

  @override
  List<Member> membersOf(String groupId) =>
      [for (final id in groupById(groupId).memberIds) memberById(id)];

  @override
  List<Expense> expensesOf(String groupId) {
    final list = _expenses.where((e) => e.groupId == groupId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  List<Settlement> settlementsOf(String groupId) =>
      _settlements.where((s) => s.groupId == groupId).toList();

  @override
  List<ActivityItem> get activity {
    final items = <ActivityItem>[];
    String name(String id) =>
        id == _me.id ? 'You' : memberById(id).name.split(' ').first;
    for (final g in groups) {
      for (final e in _expenses.where((e) => e.groupId == g.id)) {
        items.add(ActivityItem(
          id: e.id,
          kind: ActivityKind.expense,
          groupId: g.id,
          groupName: g.name,
          actorId: e.paidBy,
          text: '${name(e.paidBy)} added “${e.title}”',
          date: e.date,
          amountMinor: e.amountMinor,
        ));
      }
      for (final s in _settlements.where((s) => s.groupId == g.id)) {
        final toMe = s.to == _me.id;
        items.add(ActivityItem(
          id: s.id,
          kind: ActivityKind.settlement,
          groupId: g.id,
          groupName: g.name,
          actorId: s.from,
          text: '${name(s.from)} paid ${toMe ? 'you' : name(s.to)} back',
          date: s.date,
          amountMinor: s.amountMinor,
          incoming: toMe,
        ));
      }
    }
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  @override
  Future<Group> createGroup({
    required String name,
    required GroupType type,
    required String inviteCode,
  }) async {
    final g = Group(
      id: nextId('g'),
      name: name.trim(),
      type: type,
      memberIds: [_me.id],
      inviteCode: inviteCode.toUpperCase(),
    );
    _groups.add(g);
    _persist();
    notifyListeners();
    return g;
  }

  @override
  Future<Group?> joinGroup(String code) async {
    final g = groupByInviteCode(code);
    if (g == null) return null;
    if (!g.memberIds.contains(_me.id)) {
      final i = _groups.indexWhere((x) => x.id == g.id);
      _groups[i] = g.copyWith(memberIds: [...g.memberIds, _me.id]);
      _persist();
      notifyListeners();
    }
    return groupById(g.id);
  }

  @override
  Future<void> addExpense(Expense expense) async {
    _expenses.add(expense);
    _persist();
    notifyListeners();
  }

  @override
  Future<void> addSettlement(Settlement settlement) async {
    _settlements.add(settlement);
    _persist();
    notifyListeners();
  }

  @override
  Future<void> resetDemoData() async {
    final stayedSignedIn = _signedIn;
    _groups.clear();
    _expenses.clear();
    _settlements.clear();
    _idCounter = 0;
    _seed(DateTime.now());
    _signedIn = stayedSignedIn;
    await _store?.clear();
    _persist();
    notifyListeners();
  }

  // --------------------------------------------------------- persistence

  Map<String, Object?> _snapshot() => {
        'version': _schemaVersion,
        'signedIn': _signedIn,
        'idCounter': _idCounter,
        'groups': [for (final g in _groups) g.toMap()],
        'expenses': [for (final e in _expenses) e.toMap()],
        'settlements': [for (final s in _settlements) s.toMap()],
      };

  /// Saves a snapshot without blocking the UI. A failed write must never
  /// crash the app, so errors are swallowed (the next change saves again).
  void _persist() {
    final store = _store;
    if (store == null) return;
    final json = jsonEncode(_snapshot());
    unawaited(store.write(json).then((_) {}, onError: (Object _) {}));
  }

  /// Restores the saved snapshot. If it is missing, unreadable or from an
  /// unknown version, the freshly seeded demo data is kept.
  Future<void> _restore() async {
    final store = _store;
    if (store == null) return;
    try {
      final raw = await store.read();
      if (raw == null) {
        _persist(); // first start: save the demo data
        return;
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (map['version'] != _schemaVersion) return;
      final groups = [
        for (final g in map['groups'] as List)
          Group.fromMap(Map<String, Object?>.from(g as Map)),
      ];
      final expenses = [
        for (final e in map['expenses'] as List)
          Expense.fromMap(Map<String, Object?>.from(e as Map)),
      ];
      final settlements = [
        for (final s in map['settlements'] as List)
          Settlement.fromMap(Map<String, Object?>.from(s as Map)),
      ];
      // Only replace the seed once everything was decoded successfully.
      _groups
        ..clear()
        ..addAll(groups);
      _expenses
        ..clear()
        ..addAll(expenses);
      _settlements
        ..clear()
        ..addAll(settlements);
      _signedIn = map['signedIn'] as bool? ?? false;
      _idCounter = map['idCounter'] as int? ?? _idCounter;
      notifyListeners();
    } catch (_) {
      // Corrupted data: fall back to the demo data and overwrite the file.
      _persist();
    }
  }

  // ---------------------------------------------------------------- seed

  void _seed(DateTime now) {
    DateTime day(int daysAgo, int hour) {
      final d = now.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, hour);
    }

    const flat = Group(
      id: 'flat',
      name: 'Flat 4B',
      type: GroupType.home,
      memberIds: ['me', 'ayse', 'mert', 'can'],
      inviteCode: 'F4B1',
    );
    const trip = Group(
      id: 'trip',
      name: 'Eskişehir Trip',
      type: GroupType.trip,
      memberIds: ['me', 'ayse', 'mert', 'can', 'deniz', 'elif'],
      inviteCode: 'ESK6',
    );
    const dorm = Group(
      id: 'dorm',
      name: 'Dorm Room 212',
      type: GroupType.home,
      memberIds: ['me', 'can'],
      inviteCode: 'D212',
    );
    // Not joined yet: this is the group found with the invite code K7P2 (S4).
    const camp = Group(
      id: 'camp',
      name: 'Summer Camp 2026',
      type: GroupType.trip,
      memberIds: ['mert', 'deniz', 'elif'],
      inviteCode: 'K7P2',
    );
    _groups.addAll([flat, trip, dorm, camp]);

    void eq(String id, Group g, String title, int amount, String payer,
        DateTime date) {
      _expenses.add(Expense.equal(
        id: id,
        groupId: g.id,
        title: title,
        amountMinor: amount,
        paidBy: payer,
        memberIds: g.memberIds,
        date: date,
      ));
    }

    // Flat 4B: each person's fair share is 300,00. You paid 420, Ayşe 220,
    // Mert 260, Can 300 -> You +120, Ayşe -80, Mert -40, Can 0.
    eq('f1', flat, 'Groceries', 8800, 'me', day(0, 14));
    eq('f2', flat, 'Internet bill', 26000, 'mert', day(1, 10));
    eq('f3', flat, 'Cleaning supplies', 12400, 'me', day(2, 18));
    eq('f4', flat, 'Pizza night', 22000, 'ayse', day(2, 21));
    eq('f5', flat, 'Gas bill', 20800, 'me', day(5, 9));
    eq('f6', flat, 'Electricity bill', 30000, 'can', day(6, 11));

    // Trip: 6 people, each share is 350,00. You paid 300 -> you owe 50,00.
    eq('t1', trip, 'Bus tickets', 60000, 'mert', day(9, 8));
    eq('t2', trip, 'Hostel', 120000, 'deniz', day(9, 15));
    eq('t3', trip, 'Museum tickets', 30000, 'me', day(8, 12));

    // Dorm: you paid 100,00 for groceries, Can already paid back his half.
    eq('d1', dorm, 'Groceries', 10000, 'me', day(4, 17));
    _settlements.add(Settlement(
      id: 's1',
      groupId: 'dorm',
      from: 'can',
      to: 'me',
      amountMinor: 5000,
      date: day(3, 11),
    ));
    _idCounter = 100;
  }
}
