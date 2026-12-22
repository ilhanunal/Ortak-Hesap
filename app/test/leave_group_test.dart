import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/data/models/models.dart';
import 'package:ortak_hesap/data/repositories/app_repository.dart';
import 'package:ortak_hesap/data/repositories/firebase_repository.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:ortak_hesap/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Leaving a group. Security rules are not evaluated by the fakes.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 50));

FirebaseRepository _repo(String uid, FakeFirebaseFirestore db) =>
    FirebaseRepository(
      auth: MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: uid, displayName: uid, email: '$uid@test.dev'),
      ),
      db: db,
    );

Future<void> _openMembers(WidgetTester tester, String group) async {
  SharedPreferences.setMockInitialValues({});
  final settings = await SettingsController.load();
  await tester.pumpWidget(OrtakHesapApp(
    repository: LocalRepository(signedIn: true),
    settings: settings,
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text(group));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Members'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Leave group'));
  await tester.tap(find.text('Leave group'));
  await tester.pumpAndSettle();
}

void main() {
  test('a settled member can leave and join again', () async {
    final db = FakeFirebaseFirestore();
    final ada = _repo('ada', db);
    final group = await ada.createGroup(
        name: 'Flat', type: GroupType.home, inviteCode: 'ab12');
    await _settle();
    final bora = _repo('bora', db);
    await bora.joinGroup('ab12');
    await _settle();

    await bora.leaveGroup(group.id);
    await _settle();
    expect(bora.groups, isEmpty);
    expect(ada.groupById(group.id).memberIds, ['ada']);
    // The name stays, so older expenses still show who paid.
    expect(ada.memberById('bora').name, 'bora');

    await bora.joinGroup('ab12');
    await _settle();
    expect(ada.groupById(group.id).memberIds, ['ada', 'bora']);
    ada.dispose();
    bora.dispose();
  });

  test('a member with a debt cannot leave', () async {
    final db = FakeFirebaseFirestore();
    final ada = _repo('ada', db);
    final group = await ada.createGroup(
        name: 'Flat', type: GroupType.home, inviteCode: 'cd34');
    await _settle();
    final bora = _repo('bora', db);
    await bora.joinGroup('cd34');
    await ada.addExpense(Expense.equal(
      id: ada.nextId('e'),
      groupId: group.id,
      title: 'Internet',
      amountMinor: 30000,
      paidBy: 'ada',
      memberIds: ['ada', 'bora'],
      date: DateTime(2026, 12, 13),
    ));
    await _settle();

    await expectLater(
        bora.leaveGroup(group.id), throwsA(isA<GroupException>()));
    expect(bora.groups.map((g) => g.id), [group.id]);
    ada.dispose();
    bora.dispose();
  });

  testWidgets('leaving a settled group removes it from the list',
      (tester) async {
    // Summer Camp is not joined; Dorm Room 212 is settled after its payment,
    // Flat 4B is not.
    await _openMembers(tester, 'Dorm Room 212');
    expect(find.text('Leave Dorm Room 212?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('My Groups'), findsOneWidget);
    expect(find.text('Dorm Room 212'), findsNothing);
    expect(find.text('You left Dorm Room 212'), findsOneWidget);
  });

  testWidgets('an open balance blocks leaving', (tester) async {
    await _openMembers(tester, 'Flat 4B');
    expect(find.text('You cannot leave yet'), findsOneWidget);
    expect(find.textContaining('still owed'), findsOneWidget);
    expect(find.text('Leave'), findsNothing);
  });
}
