import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';

/// S3: form state for creating a group.
class CreateGroupViewModel extends ChangeNotifier {
  CreateGroupViewModel(this._repo) : inviteCode = _randomCode();

  final AppRepository _repo;

  String name = '';
  GroupType type = GroupType.home;
  bool submitted = false;
  bool saving = false;

  /// The code is created up front so the QR and link can be shown right away.
  final String inviteCode;

  String get inviteLink => 'https://ortakhesap.app/join/$inviteCode';
  Member get me => _repo.currentUser;

  Msg? get nameError => submitted && name.trim().isEmpty
      ? const Msg('Give your group a name')
      : null;

  void setName(String v) {
    name = v;
    notifyListeners();
  }

  void setType(GroupType t) {
    type = t;
    notifyListeners();
  }

  /// Returns the created group, or null if the form is not valid.
  Future<Group?> create() async {
    submitted = true;
    if (name.trim().isEmpty) {
      notifyListeners();
      return null;
    }
    saving = true;
    notifyListeners();
    try {
      return await _repo.createGroup(
        name: name,
        type: type,
        inviteCode: inviteCode,
      );
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  static String _randomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
  }
}
