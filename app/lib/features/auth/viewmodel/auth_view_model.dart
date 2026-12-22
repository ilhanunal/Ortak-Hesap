import 'package:flutter/foundation.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';

/// State of the sign-in / sign-up form (screen S1b, decision D1).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo);

  final AppRepository _repo;

  bool createAccount = false;
  bool loading = false;
  bool obscurePassword = true;
  Msg? error;

  void toggleMode() {
    createAccount = !createAccount;
    error = null;
    notifyListeners();
  }

  void toggleObscure() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  /// Signs in. On success the router redirects to the groups list because it
  /// listens to the repository.
  Future<void> submit(String email, String password) async {
    final mail = email.trim();
    if (mail.isEmpty || password.isEmpty) {
      error = const Msg('Please enter your e-mail and password.');
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repo.signIn(
        email: mail,
        password: password,
        createAccount: createAccount,
      );
    } on AuthException catch (e) {
      error = e.msg;
    } catch (_) {
      error = const Msg('Something went wrong. Please try again.');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  bool get isCloud => _repo.isCloud;

  /// "Continue with Google": OAuth through Firebase, or the demo user when
  /// the app runs without Firebase.
  Future<void> continueWithGoogle() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repo.signInWithGoogle();
    } on AuthException catch (e) {
      error = e.msg;
    } catch (_) {
      error = const Msg('Google sign-in did not work. Please try again.');
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}