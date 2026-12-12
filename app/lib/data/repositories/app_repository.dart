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

/// The contract between ViewModels and data (architecture PDF, section 6).
///
/// Today it is implemented by an in-memory repository with local persistence
/// of settings; a Firebase implementation can replace it without touching any
/// ViewModel or screen.
abstract class AppRepository extends ChangeNotifier {
  bool get isSignedIn;
  Member get currentUser;

  Future<void> signIn({
    required String email,
    required String password,
    bool createAccount = false,
  });
  Future<void> signOut();

  /// Groups the current user belongs to.
  List<Group> get groups;
  Group groupById(String id);

  /// Looks a group up by invite code (used for the preview on S4).
  Group? groupByInviteCode(String code);
  Member memberById(String id);
  List<Member> membersOf(String groupId);

  /// Newest first.
  List<Expense> expensesOf(String groupId);
  List<Settlement> settlementsOf(String groupId);
  List<ActivityItem> get activity;

  String nextId(String prefix);
  Future<Group> createGroup({
    required String name,
    required GroupType type,
    required String inviteCode,
  });
  Future<Group?> joinGroup(String code);
  Future<void> addExpense(Expense expense);
  Future<void> addSettlement(Settlement settlement);

  /// Replaces all data with the demo data (useful before a presentation).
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
}
