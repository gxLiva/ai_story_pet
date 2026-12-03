import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/signup_screen.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/auth/providers/auth_providers.dart';
import '../features/connections/presentation/screens/connections_screen.dart';
import '../features/connections/presentation/screens/linked_account_screen.dart';
import '../features/account/presentation/screens/parent_dashboard_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/growth/presentation/screens/growth_screen.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/practice/presentation/screens/practice_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/stories/presentation/screens/feeling_check_screen.dart';
import '../features/stories/presentation/screens/story_screen.dart';
import 'app_shell.dart';

abstract final class AppRoutes {
  static const welcome = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const signup = '/signup';
  static const onboarding = '/onboarding';
  static const parentDashboard = '/parent';
  static const home = '/home';
  static const library = '/library';
  static const libraryPersonalized = '/library/personalized';
  static const practice = '/practice';
  static const growth = '/growth';
  static const growthReflections = '/growth/reflections';
  static const profile = '/profile';
  static const profileInterests = '/profile/interests';
  static const profileSettings = '/profile/settings';
  static const profileConnections = '/profile/connections';
  static const lumie = '/profile/lumie';
  static const story = '/story/:storyId';

  static String storyPath(String storyId) => '/story/$storyId';

  static String practiceStoryPath(String storyId) => '/practice/$storyId';

  static String practiceFeedbackPath(String storyId, String actionId) {
    return '/practice/$storyId/feedback/${Uri.encodeComponent(actionId)}';
  }

  static String libraryThemePath(String theme) {
    return '/library/theme/${Uri.encodeComponent(theme)}';
  }

  static String feelingCheckPath(String storyId, String checkId) {
    return '/story/$storyId/feeling-check/$checkId';
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(appSessionProvider);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: session,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isOnSplash = location == AppRoutes.splash;

      if (session.status == AppSessionStatus.loading) {
        // Keep the current route mounted while the signed-in account and
        // profile streams settle. Redirecting on every intermediate loading
        // state can rapidly replace /login, /onboarding, and /home in the same
        // frame. Initial app startup already begins on /splash.
        return null;
      }

      final isOnAuthRoute =
          location == AppRoutes.welcome ||
          location == AppRoutes.login ||
          location == AppRoutes.signup;
      final isOnShellRoute =
          location == AppRoutes.home ||
          location == AppRoutes.library ||
          location == AppRoutes.growth ||
          location == AppRoutes.profile;
      final isOnProtectedRoute =
          isOnShellRoute ||
          location.startsWith(AppRoutes.parentDashboard) ||
          location.startsWith('/library/') ||
          location.startsWith('/practice/') ||
          location.startsWith('/growth/') ||
          location.startsWith('/profile/') ||
          location.startsWith('/story/');

      if (session.status == AppSessionStatus.signedOut) {
        if (isOnSplash ||
            isOnProtectedRoute ||
            location == AppRoutes.onboarding) {
          return AppRoutes.welcome;
        }
        return null;
      }

      if (session.status == AppSessionStatus.needsOnboarding) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }

      if (session.status == AppSessionStatus.parentDashboard) {
        return location.startsWith(AppRoutes.parentDashboard)
            ? null
            : AppRoutes.parentDashboard;
      }

      if (isOnSplash ||
          isOnAuthRoute ||
          location == AppRoutes.onboarding ||
          location == AppRoutes.parentDashboard) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const _AuthLoadingScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.parentDashboard,
        builder: (context, state) => const ParentDashboardScreen(),
        routes: [
          GoRoute(
            path: 'linked/:childId',
            builder: (context, state) => LinkedAccountScreen(
              childId: Uri.decodeComponent(state.pathParameters['childId']!),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.story,
        builder: (context, state) =>
            StoryScreen(storyId: state.pathParameters['storyId']!),
        routes: [
          GoRoute(
            path: 'feeling-check/:checkId',
            builder: (context, state) => FeelingCheckScreen(
              storyId: state.pathParameters['storyId']!,
              checkId: state.pathParameters['checkId']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '${AppRoutes.practice}/:storyId',
        builder: (context, state) =>
            PracticeScenarioScreen(storyId: state.pathParameters['storyId']!),
        routes: [
          GoRoute(
            path: 'feedback/:actionId',
            builder: (context, state) => PracticeFeedbackScreen(
              storyId: state.pathParameters['storyId']!,
              actionId: Uri.decodeComponent(state.pathParameters['actionId']!),
            ),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.library,
                builder: (context, state) => const LibraryScreen(),
                routes: [
                  GoRoute(
                    path: 'theme/:theme',
                    builder: (context, state) =>
                        LibraryStoryCollectionScreen.theme(
                          theme: Uri.decodeComponent(
                            state.pathParameters['theme']!,
                          ),
                        ),
                  ),
                  GoRoute(
                    path: 'personalized',
                    builder: (context, state) =>
                        const LibraryStoryCollectionScreen.personalized(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.growth,
                builder: (context, state) => const GrowthScreen(),
                routes: [
                  GoRoute(
                    path: 'reflections',
                    builder: (context, state) => const AllReflectionsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'interests',
                    builder: (context, state) => const ProfileInterestsScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const ProfileSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'connections',
                    builder: (context, state) => const ConnectionsScreen(),
                  ),
                  GoRoute(
                    path: 'lumie',
                    builder: (context, state) => const LumieScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('We could not find that page.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.welcome),
                child: const Text('Return to welcome'),
              ),
            ],
          ),
        ),
      );
    },
  );

  ref.onDispose(router.dispose);
  return router;
});

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
