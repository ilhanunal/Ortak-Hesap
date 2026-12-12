import 'package:flutter/foundation.dart';

import '../../../data/repositories/app_repository.dart';

/// State of the sign-in / sign-up form (screen S1b, decision D1).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo);

  final AppRepository _repo;

  bool createAccount = false;
  bool loading = false;
  bool obscurePassword = true;
  String? error;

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
      error = 'Please enter your e-mail and password.';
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
      error = e.message;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Demo shortcut for "Continue with Google". The real OAuth 2.0 flow
  /// (google_sign_in + Firebase Auth) replaces this when Firebase is added.
  Future<void> continueWithGoogleDemo() =>
      submit('ilhan.unal@std.yildiz.edu.tr', 'google-demo');
}
