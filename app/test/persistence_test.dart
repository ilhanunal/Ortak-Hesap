import 'package:flutter_test/flutter_test.dart';
import 'package:ortak_hesap/data/local/state_store.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "Close and reopen the app" = open a second repository on the same store.
Future<LocalRepository> _reopen(StateStore store) =>
    LocalRepository.open(store: store, now: DateTime(2026, 11, 12, 12));

void main() {
  final fixedNow = DateTime(2026, 11, 12, 12);

  test('first start saves the demo data', () async {
    final store = MemoryStateStore();
    await LocalRepository.open(store: store, now: fixedNow);
    await Future<void>.delayed(Duration.zero);
    expect(store.value, isNotNull);
    expect(store.value, contains('Flat 4B'));
  });

  test('an added expense survives a restart', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(store: store, now: fixedNow);
    await repo.addExpense(Expense.equal(
      id: repo.nextId('e'),
      groupId: 'flat',
      title: 'Detergent',
      amountMinor: 10000,
      paidBy: 'me',
      memberIds: ['me', 'ayse', 'mert', 'can'],
      date: DateTime(2026, 11, 12, 15),
    ));
    final before = repo.myBalanceOf('flat');

    final reopened = await _reopen(store);
    expect(
      reopened.expensesOf('flat').map((e) => e.title),
      contains('Detergent'),
    );
    expect(reopened.myBalanceOf('flat'), before);
    expect(reopened.myBalanceOf('flat'), 12000 + 7500);
  });

  test('a recorded payment survives a restart', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(store: store, now: fixedNow);
    await repo.addSettlement(Settlement(
      id: repo.nextId('s'),
      groupId: 'flat',
      from: 'ayse',
      to: 'me',
      amountMinor: 8000,
      date: DateTime(2026, 11, 12, 16),
    ));
    final reopened = await _reopen(store);
    expect(reopened.settlementsOf('flat').length, 1);
    expect(reopened.balancesOf('flat')['ayse'], 0);
    expect(reopened.myBalanceOf('flat'), 4000);
  });

  test('created and joined groups survive a restart', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(store: store, now: fixedNow);
    final created = await repo.createGroup(
      name: 'Beach house',
      type: GroupType.trip,
      inviteCode: 'ab12',
    );
    await repo.joinGroup('K7P2');

    final reopened = await _reopen(store);
    final names = reopened.groups.map((g) => g.name).toList();
    expect(names, contains('Beach house'));
    expect(names, contains('Summer Camp 2026'));
    expect(reopened.groupById(created.id).inviteCode, 'AB12');
  });

  test('the sign-in state is kept, and sign-out is kept too', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(store: store, now: fixedNow);
    expect(repo.isSignedIn, isFalse);
    await repo.signIn(email: 'a@b.c', password: '123456');

    final second = await _reopen(store);
    expect(second.isSignedIn, isTrue);

    await second.signOut();
    final third = await _reopen(store);
    expect(third.isSignedIn, isFalse);
  });

  test('new ids never collide after a restart', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(store: store, now: fixedNow);
    final a = repo.nextId('e');
    await repo.addExpense(Expense.equal(
      id: a,
      groupId: 'dorm',
      title: 'x',
      amountMinor: 200,
      paidBy: 'me',
      memberIds: ['me', 'can'],
      date: fixedNow,
    ));
    final reopened = await _reopen(store);
    expect(reopened.nextId('e'), isNot(a));
  });

  test('corrupted data falls back to the demo data instead of crashing',
      () async {
    final store = MemoryStateStore('{ this is not json');
    final repo = await _reopen(store);
    expect(repo.groups.map((g) => g.name), contains('Flat 4B'));
    expect(repo.myBalanceOf('flat'), 12000);
  });

  test('data from an unknown version is ignored safely', () async {
    final store = MemoryStateStore('{"version": 99, "groups": []}');
    final repo = await _reopen(store);
    expect(repo.groups.map((g) => g.name), contains('Flat 4B'));
  });

  test('reset restores the demo data and keeps you signed in', () async {
    final store = MemoryStateStore();
    final repo = await LocalRepository.open(
        store: store, now: fixedNow, signedIn: true);
    await repo.createGroup(
        name: 'Temp', type: GroupType.other, inviteCode: 'TMP1');
    expect(repo.groups.map((g) => g.name), contains('Temp'));

    await repo.resetDemoData();
    expect(repo.groups.map((g) => g.name), isNot(contains('Temp')));
    expect(repo.isSignedIn, isTrue);

    final reopened = await _reopen(store);
    expect(reopened.groups.map((g) => g.name), isNot(contains('Temp')));
  });

  test('SharedPreferences store round-trips a snapshot', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPrefsStateStore();
    expect(await store.read(), isNull);
    await store.write('{"a":1}');
    expect(await store.read(), '{"a":1}');
    await store.clear();
    expect(await store.read(), isNull);
  });
}
