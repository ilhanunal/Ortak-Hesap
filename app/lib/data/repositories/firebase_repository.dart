import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/models.dart';
import 'app_repository.dart';
import 'local_repository.dart';

/// Cloud implementation: Firebase Authentication for accounts and Cloud
/// Firestore for data.
///
/// Firestore layout (architecture PDF, section 3):
///   groups/{gid}                    name, type, memberIds, memberNames, ...
///   groups/{gid}/expenses/{eid}
///   groups/{gid}/settlements/{sid}
///   invites/{code}                  groupId, name
///
/// Snapshot listeners keep an in-memory copy up to date, so every member sees
/// changes immediately. Firestore's offline cache makes the app usable without
/// a network: writes are applied locally first and synced later, which is why
/// writes are not awaited.
class FirebaseRepository extends AppRepository {
  FirebaseRepository({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance {
    _onAuthChanged(_auth.currentUser);
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _groupsSub;
  final Map<String, List<StreamSubscription<Object?>>> _childSubs = {};

  static const _retryDelay = Duration(seconds: 3);

  String? _uid;
  bool _loading = false;
  String? _syncError;
  Timer? _retry;
  final Map<String, Group> _groups = {};
  final Map<String, int> _createdAt = {};
  final Set<String> _demoGroups = {};
  final Map<String, String> _names = {};
  final Map<String, List<Expense>> _expenses = {};
  final Map<String, List<Settlement>> _settlements = {};

  CollectionReference<Map<String, dynamic>> get _groupsRef =>
      _db.collection('groups');

  @override
  bool get isCloud => true;

  @override
  bool get isLoading => _loading;

  @override
  String? get syncError => _syncError;

  @override
  bool get isSignedIn => _uid != null;

  @override
  Member get currentUser => Member(id: _uid ?? '', name: _displayName);

  @override
  String get currentUserEmail => _auth.currentUser?.email ?? '';

  String get _displayName {
    final user = _auth.currentUser;
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return _nameFromEmail(user?.email ?? '');
  }

  static String _nameFromEmail(String email) {
    final local = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    final words = local.split(' ').where((w) => w.isNotEmpty);
    final name = words
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
    return name.isEmpty ? 'Me' : name;
  }

  // ------------------------------------------------------------- session

  void _onAuthChanged(User? user) {
    if (user?.uid == _uid) return;
    _uid = user?.uid;
    _clear();
    if (_uid != null) _listenGroups(_uid!);
    notifyListeners();
  }

  void _clear() {
    _retry?.cancel();
    _retry = null;
    _syncError = null;
    _groupsSub?.cancel();
    _groupsSub = null;
    for (final subs in _childSubs.values) {
      for (final s in subs) {
        s.cancel();
      }
    }
    _childSubs.clear();
    _groups.clear();
    _createdAt.clear();
    _demoGroups.clear();
    _names.clear();
    _expenses.clear();
    _settlements.clear();
    _loading = false;
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
    bool createAccount = false,
  }) async {
    try {
      if (createAccount) {
        final result = await _auth.createUserWithEmailAndPassword(
            email: email, password: password);
        await result.user?.updateDisplayName(_nameFromEmail(email));
      } else {
        await _auth.signInWithEmailAndPassword(
            email: email, password: password);
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
    _onAuthChanged(_auth.currentUser);
  }

  /// OAuth "web client" of the Firebase project (google-services.json,
  /// client_type 3). Android needs it to receive an ID token for Firebase.
  /// It is a public identifier, not a secret.
  static const _webClientId =
      '337453333588-h4rqnqd7qosot2pre2pjf06dchhqh673.apps.googleusercontent.com';

  Future<void>? _googleReady;

  /// On Android the system account picker is used (google_sign_in) and its ID
  /// token is exchanged for a Firebase session. A browser based redirect loses
  /// its state on some phones ("missing initial state"), so it is only used on
  /// the web.
  @override
  Future<void> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final google = GoogleSignIn.instance;
        await (_googleReady ??=
            google.initialize(serverClientId: _webClientId));
        final account = await google.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) {
          throw const AuthException('Google did not return a sign-in token.');
        }
        await _auth.signInWithCredential(
            GoogleAuthProvider.credential(idToken: idToken));
      }
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in: ${e.code} ${e.description}');
      throw AuthException(e.code == GoogleSignInExceptionCode.canceled
          ? 'Google sign-in was cancelled.'
          : 'Google sign-in failed (${e.code.name}).');
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e));
    }
    _onAuthChanged(_auth.currentUser);
  }

  static String _message(FirebaseAuthException e) => switch (e.code) {
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' =>
          'Wrong e-mail or password. New here? Create an account.',
        'email-already-in-use' =>
          'This e-mail already has an account. Sign in instead.',
        'invalid-email' => 'That e-mail address is not valid.',
        'weak-password' => 'Use a password with at least 6 characters.',
        'network-request-failed' => 'No internet connection.',
        'web-context-canceled' ||
        'popup-closed-by-user' =>
          'Google sign-in was cancelled.',
        _ => 'Sign-in failed (${e.code}).',
      };

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (_googleReady != null) {
      // Lets the user pick a different account next time.
      await GoogleSignIn.instance.signOut();
    }
    _onAuthChanged(null);
  }

  // ----------------------------------------------------------- listeners

  void _listenGroups(String uid) {
    _loading = _groups.isEmpty;
    _groupsSub?.cancel();
    _groupsSub = _groupsRef
        .where('memberIds', arrayContains: uid)
        // Also report when a local write reaches the server.
        .snapshots(includeMetadataChanges: true)
        .listen((snapshot) {
      final seen = <String>{};
      for (final doc in snapshot.docs) {
        seen.add(doc.id);
        _cacheGroup(doc.id, doc.data());
        // The rules look the group up on the server, so only listen to its
        // expenses once the server knows about it.
        if (!doc.metadata.hasPendingWrites) _listenChildren(doc.id);
      }
      for (final id in _groups.keys.toList()) {
        if (!seen.contains(id)) _forget(id);
      }
      _loading = false;
      _syncError = null;
      notifyListeners();
    }, onError: (Object e) => _listenerFailed('groups', e));
  }

  /// A listener that reports an error is closed by Firestore. Tell the user
  /// and start it again, instead of silently showing old data.
  void _listenerFailed(String what, Object error, [String? gid]) {
    debugPrint('$what listener: $error');
    _syncError = 'Sync problem ($what): ${_shortError(error)}. Retrying...';
    _loading = false;
    if (gid != null) {
      for (final s in _childSubs.remove(gid) ?? const []) {
        s.cancel();
      }
    } else {
      _groupsSub?.cancel();
      _groupsSub = null;
    }
    notifyListeners();
    _retry ??= Timer(_retryDelay, () {
      _retry = null;
      final uid = _uid;
      if (uid == null) return;
      if (_groupsSub == null) _listenGroups(uid);
      _groups.keys.toList().forEach(_listenChildren);
    });
  }

  static String _shortError(Object e) =>
      e is FirebaseException ? e.code : 'no connection';
  void _cacheGroup(String id, Map<String, dynamic> data) {
    _groups[id] = Group.fromMap({...data, 'id': id});
    _createdAt[id] = data['createdAt'] as int? ?? 0;
    if (data['demo'] == true) _demoGroups.add(id);
    final names = data['memberNames'] as Map?;
    names?.forEach((k, v) => _names[k as String] = v as String);
  }

  void _listenChildren(String gid) {
    if (_childSubs.containsKey(gid)) return;
    final group = _groupsRef.doc(gid);
    _childSubs[gid] = [
      group.collection('expenses').snapshots().listen((s) {
        _expenses[gid] = [
          for (final d in s.docs) Expense.fromMap({...d.data(), 'id': d.id}),
        ];
        notifyListeners();
      }, onError: (Object e) => _listenerFailed('expenses', e, gid)),
      group.collection('settlements').snapshots().listen((s) {
        _settlements[gid] = [
          for (final d in s.docs) Settlement.fromMap({...d.data(), 'id': d.id}),
        ];
        notifyListeners();
      }, onError: (Object e) => _listenerFailed('payments', e, gid)),
    ];
  }

  void _forget(String gid) {
    for (final s in _childSubs.remove(gid) ?? const []) {
      s.cancel();
    }
    _groups.remove(gid);
    _createdAt.remove(gid);
    _demoGroups.remove(gid);
    _expenses.remove(gid);
    _settlements.remove(gid);
  }

  // ------------------------------------------------------------- reading

  @override
  List<Group> get groups => _groups.values.toList()
    ..sort((a, b) => (_createdAt[a.id] ?? 0).compareTo(_createdAt[b.id] ?? 0));

  @override
  Group groupById(String id) =>
      _groups[id] ??
      Group(id: id, name: '', type: GroupType.other, memberIds: const []);

  @override
  Member memberById(String id) => Member(
      id: id, name: id == _uid ? _displayName : (_names[id] ?? 'Member'));

  @override
  List<Member> membersOf(String groupId) =>
      [for (final id in groupById(groupId).memberIds) memberById(id)];

  @override
  List<Expense> expensesOf(String groupId) =>
      [...?_expenses[groupId]]..sort((a, b) => b.date.compareTo(a.date));

  @override
  List<Settlement> settlementsOf(String groupId) =>
      [...?_settlements[groupId]];

  // ------------------------------------------------------------- writing

  /// Applies a write without waiting for the server (offline-first).
  void _send(Future<void> write) {
    unawaited(write.then((_) {}, onError: (Object e) {
      debugPrint('write failed: $e');
      _syncError = 'Could not save: ${_shortError(e)}';
      notifyListeners();
    }));
  }

  @override
  String nextId(String prefix) => _groupsRef.doc().id;

  @override
  Future<Group> createGroup({
    required String name,
    required GroupType type,
    required String inviteCode,
  }) async {
    final uid = _uid!;
    final group = Group(
      id: _groupsRef.doc().id,
      name: name.trim(),
      type: type,
      memberIds: [uid],
      inviteCode: inviteCode.toUpperCase(),
    );
    _writeGroup(group, {uid: _displayName});
    notifyListeners();
    return group;
  }

  /// Saves a group and its invite code together.
  void _writeGroup(Group group, Map<String, String> names,
      {bool demo = false}) {
    final data = {
      ...group.toMap()..remove('id'),
      'memberNames': names,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
      if (demo) 'demo': true,
    };
    _cacheGroup(group.id, data);
    final batch = _db.batch()
      ..set(_groupsRef.doc(group.id), data)
      ..set(_db.collection('invites').doc(group.inviteCode), {
        'groupId': group.id,
        'name': group.name,
      });
    _send(batch.commit());
  }

  @override
  Future<InvitePreview?> findInvite(String code) async {
    final doc = await _db
        .collection('invites')
        .doc(code.trim().toUpperCase())
        .get()
        .timeout(const Duration(seconds: 8));
    final data = doc.data();
    if (data == null) return null;
    final gid = data['groupId'] as String;
    return InvitePreview(
      groupId: gid,
      name: data['name'] as String,
      alreadyMember: _groups.containsKey(gid),
      memberCount: _groups[gid]?.memberIds.length,
    );
  }

  @override
  Future<Group?> joinGroup(String code) async {
    final preview = await findInvite(code);
    if (preview == null) return null;
    final gid = preview.groupId;
    if (!preview.alreadyMember) {
      await _groupsRef.doc(gid).update({
        'memberIds': FieldValue.arrayUnion([_uid]),
        'memberNames.$_uid': _displayName,
        // Checked by the security rules: joining needs the right code.
        'joinCode': code.trim().toUpperCase(),
      }).timeout(const Duration(seconds: 10));
      try {
        final snapshot = await _groupsRef
            .doc(gid)
            .get()
            .timeout(const Duration(seconds: 6));
        _cacheGroup(gid, snapshot.data()!);
        _listenChildren(gid);
        notifyListeners();
      } catch (e) {
        // Joined already; the groups listener will deliver the details.
        debugPrint('reading the joined group: $e');
      }
    }
    return _groups[gid] ??
        Group(
          id: gid,
          name: preview.name,
          type: GroupType.other,
          memberIds: [?_uid],
        );
  }

  @override
  Future<void> addExpense(Expense expense) async {
    (_expenses[expense.groupId] ??= []).add(expense);
    notifyListeners();
    _send(_groupsRef
        .doc(expense.groupId)
        .collection('expenses')
        .doc(expense.id)
        .set(expense.toMap()..remove('id')));
  }

  @override
  Future<void> addSettlement(Settlement settlement) async {
    (_settlements[settlement.groupId] ??= []).add(settlement);
    notifyListeners();
    _send(_groupsRef
        .doc(settlement.groupId)
        .collection('settlements')
        .doc(settlement.id)
        .set(settlement.toMap()..remove('id')));
  }

  // ----------------------------------------------------------- demo data

  /// Replaces this user's demo groups with fresh ones. Groups the user created
  /// or joined themselves are not touched. The other members of the demo
  /// groups are placeholders, not real accounts.
  @override
  Future<void> resetDemoData() async {
    final uid = _uid;
    if (uid == null) return;
    for (final gid in _demoGroups.toList()) {
      final ref = _groupsRef.doc(gid);
      final children = _db.batch();
      for (final e in expensesOf(gid)) {
        children.delete(ref.collection('expenses').doc(e.id));
      }
      for (final s in settlementsOf(gid)) {
        children.delete(ref.collection('settlements').doc(s.id));
      }
      _send(children.commit());
      final group = _db.batch()
        ..delete(_db.collection('invites').doc(_groups[gid]?.inviteCode))
        ..delete(ref);
      _forget(gid);
      _send(group.commit());
    }

    // Same numbers as the on-device demo data, with "me" = this account.
    final seed = LocalRepository();
    String real(String id) => id == 'me' ? uid : id;
    final random = Random.secure();
    String code() {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      return List.generate(4, (_) => chars[random.nextInt(chars.length)])
          .join();
    }

    for (final g in seed.groups) {
      final group = Group(
        id: _groupsRef.doc().id,
        name: g.name,
        type: g.type,
        memberIds: [for (final id in g.memberIds) real(id)],
        inviteCode: code(),
      );
      _writeGroup(
        group,
        {
          for (final id in g.memberIds)
            real(id): id == 'me' ? _displayName : seed.memberById(id).name,
        },
        demo: true,
      );
      final ref = _groupsRef.doc(group.id);
      final batch = _db.batch();
      for (final e in seed.expensesOf(g.id)) {
        final expense = Expense(
          id: _groupsRef.doc().id,
          groupId: group.id,
          title: e.title,
          amountMinor: e.amountMinor,
          paidBy: real(e.paidBy),
          shares: {for (final s in e.shares.entries) real(s.key): s.value},
          date: e.date,
        );
        (_expenses[group.id] ??= []).add(expense);
        batch.set(ref.collection('expenses').doc(expense.id),
            expense.toMap()..remove('id'));
      }
      for (final s in seed.settlementsOf(g.id)) {
        final settlement = Settlement(
          id: _groupsRef.doc().id,
          groupId: group.id,
          from: real(s.from),
          to: real(s.to),
          amountMinor: s.amountMinor,
          date: s.date,
        );
        (_settlements[group.id] ??= []).add(settlement);
        batch.set(ref.collection('settlements').doc(settlement.id),
            settlement.toMap()..remove('id'));
      }
      _send(batch.commit());
    }
    seed.dispose();
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _clear();
    super.dispose();
  }
}
