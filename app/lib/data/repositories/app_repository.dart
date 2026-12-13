import 'package:flutter/foundation.dart';

import '../../core/debt_solver.dart';
import '../models/models.dart';

/// Thrown when sign-in or sign-up fails; [message] is shown to the user.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

enum ActivityKind { expense, settlement }

/// One line of the activity feed (screen S8).
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.groupId,
    required this.groupName,
    required this.actorId,
    required this.text,
    required this.date,
    this.amountMinor,
    this.incoming = false,
  });

  final String id;
  final ActivityKind kind;
  final String groupId;
  final String groupName;
  final String actorId;
  final String text;
  final DateTime date;
  final int? amountMinor;

  /// True when money came to the current user (shown in the primary colour).
  final bool incoming;
}

/// What the Join screen shows about a group before joining it.
class InvitePreview {
  const InvitePreview({
    required this.groupId,
    required this.name,
    required this.alreadyMember,
    this.memberCount,
  });

  final String groupId;
  final String name;
  final bool alreadyMember;

  /// Unknown (null) when the data source does not expose it to non-members.
  final int? memberCount;
}

/// The contract between ViewModels and data (architecture PDF, section 6).
///
/// Implemented by `FirebaseRepository` (cloud, real accounts) and by
/// `LocalRepository` (on-device demo data, used in tests and as a fallback).
/// ViewModels and screens only know this class.
abstract class AppRepository extends ChangeNotifier {
  bool get isSignedIn;
  Member get currentUser;
  String get currentUserEmail;

  /// True for the Firebase implementation.
  bool get isCloud => false;

  /// True while the first data of a signed-in user is still on its way.
  bool get isLoading => false;

  /// Set while the cloud data cannot be read or saved.
  String? get syncError => null;

  Future<void> signIn({
    required String email,
    required String password,
    bool createAccount = false,
  });
  Future<void> signInWithGoogle();
  Future<void> signOut();

  /// Groups the current user belongs to.
  List<Group> get groups;
  Group groupById(String id);

  /// Looks a group up by invite code (used for the preview on S4).
  Future<InvitePreview?> findInvite(String code);
  Member memberById(String id);
  List<Member> membersOf(String groupId);

  /// Newest first.
  List<Expense> expensesOf(String groupId);
  List<Settlement> settlementsOf(String groupId);

  String nextId(String prefix);
  Future<Group> createGroup({
    required String name,
    required GroupType type,
    required String inviteCode,
  });
  Future<Group?> joinGroup(String code);
  Future<void> addExpense(Expense expense);
  Future<void> addSettlement(Settlement settlement);

  /// Recreates the demo data (useful before a presentation).
  Future<void> resetDemoData();

  /// memberId -> balance in minor units (positive = is owed money).
  Map<String, int> balancesOf(String groupId) {
    final g = groupById(groupId);
    return computeBalances(
      memberIds: g.memberIds,
      expenses: expensesOf(groupId),
      settlements: settlementsOf(groupId),
    );
  }

  int myBalanceOf(String groupId) => balancesOf(groupId)[currentUser.id] ?? 0;

  /// Feed of all groups, newest first.
  List<ActivityItem> get activity {
    final me = currentUser.id;
    String name(String id) =>
        id == me ? 'You' : memberById(id).name.split(' ').first;
    final items = <ActivityItem>[];
    for (final g in groups) {
      for (final e in expensesOf(g.id)) {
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
      for (final s in settlementsOf(g.id)) {
        final toMe = s.to == me;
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
}
