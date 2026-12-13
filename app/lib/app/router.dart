import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repositories/app_repository.dart';
import '../features/activity/view/activity_screen.dart';
import '../features/auth/view/onboarding_screen.dart';
import '../features/auth/view/sign_in_screen.dart';
import '../features/balances/view/balances_screen.dart';
import '../features/expenses/view/add_expense_screen.dart';
import '../features/groups/view/create_group_screen.dart';
import '../features/groups/view/group_detail_screen.dart';
import '../features/groups/view/groups_screen.dart';
import '../features/groups/view/join_group_screen.dart';
import '../features/insights/view/insights_screen.dart';
import '../features/profile/view/profile_screen.dart';
import 'shell.dart';

/// Tells the router to re-check its redirect only when the user signs in or
/// out. Refreshing on every data change (for example a new expense) would
/// rebuild the current page and wipe the form the user is looking at.
class _SignInStateListenable extends ChangeNotifier {
  _SignInStateListenable(this._repo) : _last = _repo.isSignedIn {
    _repo.addListener(_onRepositoryChanged);
  }

  final AppRepository _repo;
  bool _last;

  void _onRepositoryChanged() {
    if (_repo.isSignedIn != _last) {
      _last = _repo.isSignedIn;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}

/// Screen map (matches the user flow PDF):
///
/// /onboarding (S1a), /signin (S1b)
/// tabs: /groups (S2, S2b), /activity (S8), /profile (S9)
/// /group/new (S3), /group/join (S4)
/// /group/:id (S5), /group/:id/add (S6, S6b), /group/:id/balances (S7, S7b, S7c)
///
/// Decision D1 "signed in?" is the redirect below: it listens to the
/// repository, so signing in or out moves the user automatically.
GoRouter buildRouter(AppRepository repo) {
  final rootKey = GlobalKey<NavigatorState>();
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/groups',
    refreshListenable: _SignInStateListenable(repo),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final onAuthPage = loc == '/onboarding' || loc == '/signin';
      if (!repo.isSignedIn && !onAuthPage) return '/onboarding';
      if (repo.isSignedIn && onAuthPage) return '/groups';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/signin',
        builder: (context, state) => const SignInScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            ShellScaffold(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/groups',
              builder: (context, state) => const GroupsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/activity',
              builder: (context, state) => const ActivityScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
      GoRoute(
        path: '/group/new',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const CreateGroupScreen(),
      ),
      GoRoute(
        path: '/group/join',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            JoinGroupScreen(initialCode: state.uri.queryParameters['code']),
      ),
      GoRoute(
        path: '/group/:id',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            GroupDetailScreen(groupId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'add',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                AddExpenseScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'insights',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                InsightsScreen(groupId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'balances',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                BalancesScreen(groupId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
}
