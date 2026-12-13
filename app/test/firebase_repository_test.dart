import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/repositories/firebase_repository.dart';

/// Runs the Firebase repository against in-memory fakes (no network).
/// Security rules are not evaluated here.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 50));

MockFirebaseAuth _auth(String uid, String name) => MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: uid, displayName: name, email: '$uid@test.dev'),
    );

void main() {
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
    expect(second.activity.single.text, contains('Internet'));
    expect(second.activity.single.text, startsWith('Ada'));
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
