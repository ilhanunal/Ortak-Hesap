import 'package:flutter/foundation.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';

/// S4: join a group with an invite code. Shows a preview once the code
/// matches a group. The lookup may go over the network.
class JoinGroupViewModel extends ChangeNotifier {
  JoinGroupViewModel(this._repo);

  final AppRepository _repo;

  String code = '';
  bool looking = false;
  bool joining = false;
  InvitePreview? preview;
  Msg? error;
  bool _disposed = false;

  static const codeLength = 4;

  bool get complete => code.trim().length == codeLength;
  bool get alreadyMember => preview?.alreadyMember ?? false;

  Future<void> setCode(String v) async {
    code = v.toUpperCase();
    preview = null;
    error = null;
    looking = complete;
    _notify();
    if (!complete) return;

    final wanted = code;
    InvitePreview? found;
    Msg? problem;
    try {
      found = await _repo.findInvite(wanted);
      if (found == null) {
        problem = const Msg('No group found with this code. Check it and try again.');
      }
    } catch (_) {
      problem = const Msg('Could not check the code. Are you online?');
    }
    // The user may have typed something else while we were waiting.
    if (wanted != code) return;
    preview = found;
    error = problem;
    looking = false;
    _notify();
  }

  Future<Group?> join() async {
    if (preview == null) return null;
    joining = true;
    error = null;
    _notify();
    try {
      return await _repo.joinGroup(code);
    } catch (_) {
      error = const Msg('Could not join. Check your connection and try again.');
      return null;
    } finally {
      joining = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
