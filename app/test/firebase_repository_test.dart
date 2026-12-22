import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/repositories/app_repository.dart';
import 'package:ortak_hesap/data/repositories/firebase_repository.dart';
import 'package:ortak_hesap/l10n/loc.dart';

/// Runs the Firebase repository against in-memory fakes (no network).
/// Security rules are not evaluated here.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 50));

MockFirebaseAuth _auth(String uid, String name) => MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: uid, displayName: name, email: '$uid@test.dev'),
    );

void main() {
  _eventTests();
  test('demo data has the same numbers as the mockups', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirebaseRepository(auth: _auth('u1', 'Test User'), db: db);
    await _settle();
    expect(repo.groups, isEmpty);

    await repo.resetDemoData();
    await _settle();

    final names = repo.groups.map((g) => g.name).toSet();
    expect(names, {'Flat 4B', 'Eskişehir Trip', 'Dorm Room 212'});
    final flat = repo.groups.firstWhere((g) => g.name == 'Flat 4B');
    expect(repo.myBalanceOf(flat.id), 12000);
    expect(repo.memberById('u1').name, 'Test User');
    expect(repo.membersOf(flat.id).map((m) => m.name), contains('Ayşe Kaya'));
    repo.dispose();
  });

  test('loading demo data twice does not duplicate groups', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirebaseRepository(auth: _auth('u1', 'Test User'), db: db);
    await repo.resetDemoData();
    await _settle();
    await repo.resetDemoData();
    await _settle();
    expect(repo.groups.length, 3);
    repo.dispose();
  });

  test('a second account sees the group and new expenses after joining',
      () async {
    final db = FakeFirebaseFirestore();
    final first = FirebaseRepository(auth: _auth('a', 'Ada'), db: db);
    final group = await first.createGroup(
        name: 'Flat', type: GroupType.home, inviteCode: 'ab12');
    await _settle();

    final second = FirebaseRepository(auth: _auth('b', 'Bora'), db: db);
    final preview = await second.findInvite('AB12');
    expect(preview?.name, 'Flat');
    expect(preview?.alreadyMember, isFalse);
    await second.joinGroup('ab12');
    await _settle();
    expect(second.groups.map((g) => g.id), contains(group.id));
    expect(first.groupById(group.id).memberIds, ['a', 'b']);

    await first.addExpense(Expense.equal(
      id: first.nextId('e'),
      groupId: group.id,
      title: 'Internet',
      amountMinor: 30000,
      paidBy: 'a',
      memberIds: ['a', 'b'],
      date: DateTime(2026, 12, 13),
    ));
    await _settle();
    expect(second.expensesOf(group.id).map((e) => e.title), ['Internet']);
    expect(second.myBalanceOf(group.id), -15000);
    expect(second.activity.single.text(const Loc()), contains('Internet'));
    expect(second.activity.single.text(const Loc()), startsWith('Ada'));
    first.dispose();
    second.dispose();
  });

  test('an unknown code finds nothing', () async {
    final repo = FirebaseRepository(
        auth: _auth('a', 'Ada'), db: FakeFirebaseFirestore());
    expect(await repo.findInvite('ZZZZ'), isNull);
    expect(await repo.joinGroup('ZZZZ'), isNull);
    repo.dispose();
  });

  test('signing out forgets the cached data', () async {
    final repo = FirebaseRepository(
        auth: _auth('a', 'Ada'), db: FakeFirebaseFirestore());
    await repo.createGroup(
        name: 'Flat', type: GroupType.home, inviteCode: 'QW12');
    await _settle();
    expect(repo.groups, isNotEmpty);
    await repo.signOut();
    expect(repo.isSignedIn, isFalse);
    expect(repo.groups, isEmpty);
    repo.dispose();
  });
}

/// What other members do is announced for notifications; the user's own
/// actions and the data that was already there at start are not.
void _eventTests() {
  group('events for notifications', () {
    test('a member who joins and an expense of another member are announced',
        () async {
      final db = FakeFirebaseFirestore();
      final ada = FirebaseRepository(auth: _auth('a', 'Ada'), db: db);
      final events = <AppEvent>[];
      ada.events.listen(events.add);
      final group = await ada.createGroup(
          name: 'Flat', type: GroupType.home, inviteCode: 'ev12');
      await _settle();
      expect(events, isEmpty, reason: 'own group creation is not news');

      final bora = FirebaseRepository(auth: _auth('b', 'Bora'), db: db);
      await bora.joinGroup('ev12');
      await _settle();
      expect(events.map((e) => e.kind), [AppEventKind.memberJoined]);
      expect(events.single.actorName, 'Bora');
      expect(events.single.groupName, 'Flat');

      await bora.addExpense(Expense.equal(
        id: bora.nextId('e'),
        groupId: group.id,
        title: 'Pizza',
        amountMinor: 20000,
        paidBy: 'b',
        memberIds: ['a', 'b'],
        date: DateTime(2026, 12, 13),
      ));
      await _settle();
      expect(events.last.kind, AppEventKind.expenseAdded);
      expect(events.last.title, 'Pizza');
      expect(events.last.amountMinor, 20000);
      expect(events.last.actorName, 'Bora');

      // Bora paid for the pizza, Ada pays Bora back: Bora is told.
      final before = events.length;
      await ada.addSettlement(Settlement(
        id: ada.nextId('s'),
        groupId: group.id,
        from: 'a',
        to: 'b',
        amountMinor: 10000,
        date: DateTime(2026, 12, 13),
      ));
      await _settle();
      expect(events.length, before, reason: 'Ada did it herself');
      ada.dispose();
      bora.dispose();
    });

    test('a payment to the user is announced to the user only', () async {
      final db = FakeFirebaseFirestore();
      final ada = FirebaseRepository(auth: _auth('a', 'Ada'), db: db);
      final group = await ada.createGroup(
          name: 'Flat', type: GroupType.home, inviteCode: 'pa34');
      await _settle();
      final bora = FirebaseRepository(auth: _auth('b', 'Bora'), db: db);
      await bora.joinGroup('pa34');
      await _settle();
      final adaEvents = <AppEvent>[];
      final boraEvents = <AppEvent>[];
      ada.events.listen(adaEvents.add);
      bora.events.listen(boraEvents.add);

      await bora.addSettlement(Settlement(
        id: bora.nextId('s'),
        groupId: group.id,
        from: 'b',
        to: 'a',
        amountMinor: 5000,
        date: DateTime(2026, 12, 13),
      ));
      await _settle();
      expect(adaEvents.single.kind, AppEventKind.paymentReceived);
      expect(adaEvents.single.actorName, 'Bora');
      expect(adaEvents.single.amountMinor, 5000);
      expect(boraEvents, isEmpty);
      ada.dispose();
      bora.dispose();
    });

    test('data that was already there when the app starts is not news',
        () async {
      final db = FakeFirebaseFirestore();
      final ada = FirebaseRepository(auth: _auth('a', 'Ada'), db: db);
      final group = await ada.createGroup(
          name: 'Flat', type: GroupType.home, inviteCode: 'ol56');
      await ada.addExpense(Expense.equal(
        id: ada.nextId('e'),
        groupId: group.id,
        title: 'Old',
        amountMinor: 1000,
        paidBy: 'a',
        memberIds: ['a'],
        date: DateTime(2026, 12, 1),
      ));
      await _settle();
      ada.dispose();

      final again = FirebaseRepository(auth: _auth('a', 'Ada'), db: db);
      final events = <AppEvent>[];
      again.events.listen(events.add);
      await _settle();
      expect(again.expensesOf(group.id), hasLength(1));
      expect(events, isEmpty);
      again.dispose();
    });
  });
}
