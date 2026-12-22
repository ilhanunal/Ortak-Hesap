import 'package:flutter/foundation.dart';

import '../../core/debt_solver.dart';
import '../../l10n/loc.dart';
import '../models/models.dart';

/// Thrown when sign-in or sign-up fails. [message] (English, with optional
/// `{name}` placeholders filled from [args]) is translated when shown.
class AuthException implements Exception {
  const AuthException(this.message, [this.args]);
  final String message;
  final Map<String, Object>? args;

  Msg get msg => Msg(message, args);

  @override
  String toString() => message;
}

/// Thrown when a group action is not possible; translated like
/// [AuthException].
class GroupException implements Exception {
  const GroupException(this.message, [this.args]);
  final String message;
  final Map<String, Object>? args;

  Msg get msg => Msg(message, args);

  @override
  String toString() => message;
}

const unsettledBalanceMessage = 'Settle your balance before leaving the group.';

enum ActivityKind { expense, settlement }

/// One line of the activity feed (screen S8). It holds data only; [text] makes
/// the sentence in the language of the moment.
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.kind,
    required this.groupId,
    required this.groupName,
    required this.actorId,
    required this.actorName,
    required this.actorIsMe,
    required this.date,
    this.title,
    this.otherName,
    this.otherIsMe = false,
    this.amountMinor,
    this.incoming = false,
  });

  final String id;
  final ActivityKind kind;
  final String groupId;
  final String groupName;
  final String actorId;

  /// First name of the person who did it.
  final String actorName;
  final bool actorIsMe;
  final DateTime date;

  /// Description of the expense (expenses only).
  final String? title;

  /// Who received the money (settlements only).
  final String? otherName;
  final bool otherIsMe;
  final int? amountMinor;

  /// True when money came to the current user (shown in the primary colour).
  final bool incoming;

  String text(Loc l) {
    final who = actorIsMe ? l.t('You') : actorName;
    if (kind == ActivityKind.expense) {
      return l.t('{who} added “{title}”', {'who': who, 'title': title ?? ''});
    }
    if (otherIsMe) return l.t('{who} paid you back', {'who': who});
    return l.t('{who} paid {other} back',
        {'who': who, 'other': otherName ?? ''});
  }
}

/// Something another member did that the current user may want to hear about.
enum AppEventKind {
  memberJoined,
  memberLeft,
  expenseAdded,

  /// Someone paid the current user back.
  paymentReceived,

  /// Someone recorded a payment made by the current user.
  paymentRecorded,
}

class AppEvent {
  const AppEvent({
    required this.kind,
    required this.groupId,
    required this.groupName,
    required this.actorName,
    this.title,
    this.otherName,
    this.amountMinor,
  });

  final AppEventKind kind;
  final String groupId;
  final String groupName;

  /// First name of the person who did it.
  final String actorName;
  final String? title;
  final String? otherName;
  final int? amountMinor;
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
  Msg? get syncError => null;

  /// What other members do while the app is open (new expense, a member
  /// joined, ...). Used for notifications; never contains the user's own
  /// actions or old data loaded at start.
  Stream<AppEvent> get events => const Stream.empty();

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

  /// Removes the current user from a group. Only possible with a zero balance,
  /// so that nobody's debt disappears; otherwise throws [GroupException].
  Future<void> leaveGroup(String groupId);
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
    String first(String id) => memberById(id).name.split(' ').first;
    final items = <ActivityItem>[];
    for (final g in groups) {
      for (final e in expensesOf(g.id)) {
        items.add(ActivityItem(
          id: e.id,
          kind: ActivityKind.expense,
          groupId: g.id,
          groupName: g.name,
          actorId: e.paidBy,
          actorName: first(e.paidBy),
          actorIsMe: e.paidBy == me,
          title: e.title,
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
          actorName: first(s.from),
          actorIsMe: s.from == me,
          otherName: first(s.to),
          otherIsMe: toMe,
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
