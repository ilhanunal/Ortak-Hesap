import '../../core/money.dart';

/// Model layer: immutable Dart classes shared by all layers (see the
/// architecture PDF, figure 1). Money is always in minor units (kuruş).

enum GroupType { home, trip, other }

enum SplitType { equal, custom, percent }

class Member {
  const Member({required this.id, required this.name});

  final String id;
  final String name;

  /// Two-letter initials for avatars, e.g. "Ayşe Yılmaz" -> "AY".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    // Turkish-aware upper-casing: "i" -> "İ", "ı" -> "I".
    String upper(String c) => c == 'i' ? 'İ' : (c == 'ı' ? 'I' : c.toUpperCase());
    return parts.take(2).map((p) => upper(p.substring(0, 1))).join();
  }

  Map<String, Object?> toMap() => {'id': id, 'name': name};

  factory Member.fromMap(Map<String, Object?> m) =>
      Member(id: m['id']! as String, name: m['name']! as String);
}

class Group {
  const Group({
    required this.id,
    required this.name,
    required this.type,
    required this.memberIds,
    this.inviteCode,
  });

  final String id;
  final String name;
  final GroupType type;
  final List<String> memberIds;
  final String? inviteCode;

  Group copyWith({String? name, GroupType? type, List<String>? memberIds}) =>
      Group(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        memberIds: memberIds ?? this.memberIds,
        inviteCode: inviteCode,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': type.name,
        'memberIds': memberIds,
        'inviteCode': inviteCode,
      };

  factory Group.fromMap(Map<String, Object?> m) => Group(
        id: m['id']! as String,
        name: m['name']! as String,
        type: GroupType.values.byName(m['type']! as String),
        memberIds: List<String>.from(m['memberIds']! as List),
        inviteCode: m['inviteCode'] as String?,
      );
}

class Expense {
  Expense({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amountMinor,
    required this.paidBy,
    required this.shares,
    required this.date,
    this.splitType = SplitType.equal,
    this.receiptPath,
  });

  /// Creates an expense split equally between [memberIds].
  factory Expense.equal({
    required String id,
    required String groupId,
    required String title,
    required int amountMinor,
    required String paidBy,
    required List<String> memberIds,
    required DateTime date,
  }) =>
      Expense(
        id: id,
        groupId: groupId,
        title: title,
        amountMinor: amountMinor,
        paidBy: paidBy,
        shares: splitEqually(amountMinor, memberIds),
        date: date,
      );

  final String id;
  final String groupId;
  final String title;
  final int amountMinor;
  final String paidBy;

  /// memberId -> share in minor units. Must add up to [amountMinor].
  final Map<String, int> shares;
  final DateTime date;
  final SplitType splitType;
  final String? receiptPath;

  int get sharesTotal => shares.values.fold(0, (a, b) => a + b);

  /// How much is still unassigned (decision D4 "total = amount?").
  int get remainingMinor => amountMinor - sharesTotal;

  bool get isValid =>
      amountMinor > 0 && title.trim().isNotEmpty && remainingMinor == 0;

  Map<String, Object?> toMap() => {
        'id': id,
        'groupId': groupId,
        'title': title,
        'amountMinor': amountMinor,
        'paidBy': paidBy,
        'shares': shares,
        'date': date.toIso8601String(),
        'splitType': splitType.name,
        'receiptPath': receiptPath,
      };

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
        id: m['id']! as String,
        groupId: m['groupId']! as String,
        title: m['title']! as String,
        amountMinor: m['amountMinor']! as int,
        paidBy: m['paidBy']! as String,
        shares: Map<String, int>.from(m['shares']! as Map),
        date: DateTime.parse(m['date']! as String),
        splitType: SplitType.values.byName(m['splitType']! as String),
        receiptPath: m['receiptPath'] as String?,
      );
}

class Settlement {
  const Settlement({
    required this.id,
    required this.groupId,
    required this.from,
    required this.to,
    required this.amountMinor,
    required this.date,
  });

  final String id;
  final String groupId;

  /// Member who paid.
  final String from;

  /// Member who received the money.
  final String to;
  final int amountMinor;
  final DateTime date;

  Map<String, Object?> toMap() => {
        'id': id,
        'groupId': groupId,
        'from': from,
        'to': to,
        'amountMinor': amountMinor,
        'date': date.toIso8601String(),
      };

  factory Settlement.fromMap(Map<String, Object?> m) => Settlement(
        id: m['id']! as String,
        groupId: m['groupId']! as String,
        from: m['from']! as String,
        to: m['to']! as String,
        amountMinor: m['amountMinor']! as int,
        date: DateTime.parse(m['date']! as String),
      );
}

/// A suggested payment produced by the debt solver: [from] pays [to].
class Payment {
  const Payment({
    required this.from,
    required this.to,
    required this.amountMinor,
  });

  final String from;
  final String to;
  final int amountMinor;

  @override
  String toString() => '$from -> $to: ${formatTry(amountMinor)}';

  @override
  bool operator ==(Object other) =>
      other is Payment &&
      other.from == from &&
      other.to == to &&
      other.amountMinor == amountMinor;

  @override
  int get hashCode => Object.hash(from, to, amountMinor);
}
