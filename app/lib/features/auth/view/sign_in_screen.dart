import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../viewmodel/auth_view_model.dart';

/// S1b: sign in or create an account.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => AuthViewModel(c.read<AppRepository>()),
        child: const _SignInView(),
      );
}

class _SignInView extends StatefulWidget {
  const _SignInView();

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final loc = context.loc;
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(Icons.account_balance_wallet,
                        size: 40, color: s.primary),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                    vm.createAccount
                        ? loc.t('Create your account')
                        : loc.t('Welcome back'),
                    style: t.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  vm.createAccount
                      ? loc.t('Start splitting expenses with your flatmates.')
                      : loc.t('Sign in to see your groups and balances.'),
                  style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: loc.t('Email')),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _password,
                  obscureText: vm.obscurePassword,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => vm.submit(_email.text, _password.text),
                  decoration: InputDecoration(
                    labelText: loc.t('Password'),
                    helperText: vm.isCloud
                        ? loc.t('At least 6 characters')
                        : loc.t('Demo: any e-mail and 6+ characters'),
                    suffixIcon: IconButton(
                      tooltip: vm.obscurePassword
                          ? loc.t('Show password')
                          : loc.t('Hide password'),
                      icon: Icon(vm.obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: vm.toggleObscure,
                    ),
                  ),
                ),
                if (vm.error != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.error_outline, size: 18, color: s.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(vm.error!.of(loc),
                            style: t.bodyMedium?.copyWith(color: s.error)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: vm.loading
                        ? null
                        : () => vm.submit(_email.text, _password.text),
                    child: vm.loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(vm.createAccount
                            ? loc.t('Create account')
                            : loc.t('Sign in')),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(loc.t('or'),
                          style: t.bodyMedium
                              ?.copyWith(color: s.onSurfaceVariant)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed:
                        vm.loading ? null : vm.continueWithGoogle,
                    child: Text(loc.t('Continue with Google')),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                        vm.createAccount
                            ? loc.t('Already registered?')
                            : loc.t('New here?'),
                        style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
                    TextButton(
                      onPressed: vm.toggleMode,
                      child: Text(vm.createAccount
                          ? loc.t('Sign in')
                          : loc.t('Create account')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
