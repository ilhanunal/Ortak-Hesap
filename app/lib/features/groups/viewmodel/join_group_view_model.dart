import 'package:flutter/foundation.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';

/// S4: join a group with an invite code. Shows a preview once the code
/// matches a group.
class JoinGroupViewModel extends ChangeNotifier {
  JoinGroupViewModel(this._repo);

  final AppRepository _repo;

  String code = '';
  bool joining = false;

  static const codeLength = 4;

  bool get complete => code.trim().length == codeLength;

  Group? get preview => complete ? _repo.groupByInviteCode(code) : null;

  bool get alreadyMember =>
      preview?.memberIds.contains(_repo.currentUser.id) ?? false;

  String? get error => complete && preview == null
      ? 'No group found with this code. Check it and try again.'
      : null;

  void setCode(String v) {
    code = v.toUpperCase();
    notifyListeners();
  }

  Future<Group?> join() async {
    if (preview == null) return null;
    joining = true;
    notifyListeners();
    try {
      return await _repo.joinGroup(code);
    } finally {
      joining = false;
      notifyListeners();
    }
  }
}
