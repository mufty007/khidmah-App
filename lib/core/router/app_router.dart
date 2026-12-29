import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/user_role_data.dart';
import 'package:khidmah/features/auth/forgot_password_page.dart';
import 'package:khidmah/features/auth/login_page.dart';
import 'package:khidmah/features/auth/reset_password_page.dart';
import 'package:khidmah/features/auth/signup_page.dart';
import 'package:khidmah/features/home/volunteer_home_page.dart';
import 'package:khidmah/features/home/volunteer_qr_page.dart';
import 'package:khidmah/features/onboarding/onboarding_hub_page.dart';
import 'package:khidmah/features/onboarding/onboarding_step_page.dart';
import 'package:khidmah/features/onboarding/training_detail_page.dart';
import 'package:khidmah/features/onboarding/training_hub_page.dart';
import 'package:khidmah/features/onboarding/volunteer_intro_page.dart';
import 'package:khidmah/features/onboarding/waiver_sign_page.dart';
import 'package:khidmah/features/onboarding/welcome_onboarding_page.dart';
import 'package:khidmah/features/discover/discover_page.dart';
import 'package:khidmah/features/discover/booking_confirmed_page.dart';
import 'package:khidmah/features/discover/opportunity_detail_page.dart';
import 'package:khidmah/features/growth/certificates_page.dart';
import 'package:khidmah/features/growth/growth_hub_page.dart';
import 'package:khidmah/features/growth/send_kudos_page.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';
import 'package:khidmah/features/growth/leaderboard_page.dart';
import 'package:khidmah/features/messages/chat_page.dart';
import 'package:khidmah/features/messages/messages_hub_page.dart';
import 'package:khidmah/features/notifications/notifications_page.dart';
import 'package:khidmah/features/profile/achievements_page.dart';
import 'package:khidmah/features/profile/edit_profile_page.dart';
import 'package:khidmah/features/profile/settings_page.dart';
import 'package:khidmah/features/profile/profile_hub_page.dart';
import 'package:khidmah/features/profile/availability_page.dart';
import 'package:khidmah/features/profile/organizations_page.dart';
import 'package:khidmah/features/schedule/events_page.dart';
import 'package:khidmah/features/schedule/past_shifts_page.dart';
import 'package:khidmah/features/schedule/schedule_hub_page.dart';
import 'package:khidmah/features/schedule/shift_complete_page.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/shell/volunteer_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthState, Supabase;

final _rootNavigatorKey = GlobalKey<NavigatorState>();

const _authRoutes = [
  '/login',
  '/signup',
  '/forgot-password',
  '/reset-password',
];
const _publicRoutes = ['/welcome', ..._authRoutes];
const _shellRoutes = [
  '/home',
  '/discover',
  '/schedule',
  '/messages',
  '/profile',
];

const _profileGrowthRedirects = {
  '/notifications': '/home/notifications',
  '/leaderboard': '/profile/leaderboard',
  '/profile/rewards': '/profile/growth?tab=rewards',
  '/profile/kudos': '/profile/growth?tab=kudos',
  '/profile/points-history': '/profile/growth?tab=points',
};

bool _isKnownRoute(String path) {
  return path == '/intro' ||
      path == '/share/qr' ||
      path == '/shift-complete' ||
      path.startsWith('/shift/') ||
      path.startsWith('/booked/') ||
      path == '/growth' ||
      path == '/profile/growth' ||
      path == '/leaderboard' ||
      path == '/notifications' ||
      path == '/inbox' ||
      _publicRoutes.contains(path) ||
      _shellRoutes.contains(path) ||
      path.startsWith('/home/') ||
      path.startsWith('/discover/') ||
      path.startsWith('/schedule/') ||
      path.startsWith('/messages/') ||
      path.startsWith('/profile/');
}

/// Decides where [uri] should really go; null means stay. The app always
/// starts at `/welcome`, so this also picks the first screen on launch.
@visibleForTesting
String? resolveRedirect({
  required Uri uri,
  required String path,
  required bool signedIn,
  required bool welcomeDone,
  required bool introDone,
  required AsyncValue<UserRoleData> role,
}) {
  final isAuthRoute = _authRoutes.contains(path);

  if (!signedIn) {
    if (!welcomeDone) return path == '/welcome' ? null : '/welcome';
    return isAuthRoute ? null : '/login';
  }

  final landing = introDone ? '/home' : '/intro';

  // The welcome slides are only for signed-out people. Checked before the
  // role loads, so reopening the app goes straight in, even offline.
  if (path == '/welcome') return landing;

  // While the role loads, never land on an undefined path (e.g. `/`).
  if (role.isLoading) {
    if (_isKnownRoute(path) && path != '/login' && path != '/signup') {
      return null;
    }
    return landing;
  }

  if (isAuthRoute && path != '/reset-password') return landing;

  if (!introDone && path != '/intro') return '/intro';
  if (introDone && path == '/intro') return '/home';

  if (role.hasValue && !role.requireValue.canAccessVolunteerApp) {
    return '/login';
  }

  if (path == '/inbox') return '/messages';

  if (path == '/growth') {
    final tab = uri.queryParameters['tab'];
    if (tab == 'leaderboard') return '/profile/leaderboard';
    if (tab == 'certificates' || tab == 'certs') {
      return '/profile/certificates';
    }
    final qs = uri.query;
    return qs.isEmpty ? '/profile/growth' : '/profile/growth?$qs';
  }

  if (path == '/profile/growth') {
    final tab = uri.queryParameters['tab'];
    if (tab == 'leaderboard') return '/profile/leaderboard';
    if (tab == 'certificates' || tab == 'certs') {
      return '/profile/certificates';
    }
  }

  final growthRedirect = _profileGrowthRedirects[path];
  if (growthRedirect != null) return growthRedirect;

  if (path == '/' || path.isEmpty || !_isKnownRoute(path)) return landing;

  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authListenable = _AuthListenable(ref);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/welcome',
    refreshListenable: authListenable,
    redirect: (context, state) {
      final signedIn = Supabase.instance.client.auth.currentSession != null;
      return resolveRedirect(
        uri: state.uri,
        path: state.matchedLocation,
        signedIn: signedIn,
        welcomeDone: ref.read(welcomeCompleteProvider),
        introDone: ref.read(introCompleteProvider),
        // Only signed-in people have a role to fetch.
        role: signedIn
            ? ref.read(userRoleProvider)
            : const AsyncLoading<UserRoleData>(),
      );
    },
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: KhidmahColors.muted,
              ),
              const SizedBox(height: 16),
              Text(
                'Page not found',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                state.uri.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: KhidmahColors.muted),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/home'),
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const WelcomeOnboardingPage(),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/signup', builder: (_, _) => const SignupPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordPage(),
      ),
      GoRoute(path: '/intro', builder: (_, _) => const VolunteerIntroPage()),
      GoRoute(
        path: '/share/qr',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const VolunteerQrPage(),
      ),
      GoRoute(
        path: '/shift/:opportunityId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => OpportunityDetailPage(
          opportunityId: state.pathParameters['opportunityId']!,
          backLabel: state.uri.queryParameters['from'] ?? 'Back',
        ),
      ),
      GoRoute(
        path: '/booked/:opportunityId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => BookingConfirmedPage(
          opportunityId: state.pathParameters['opportunityId']!,
        ),
      ),
      GoRoute(
        path: '/shift-complete',
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (_, state) =>
            state.extra is ShiftCompleteArgs ? null : '/schedule',
        builder: (_, state) =>
            ShiftCompletePage(args: state.extra! as ShiftCompleteArgs),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return VolunteerShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const VolunteerHomePage(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    builder: (_, _) =>
                        const NotificationsPage(backLabel: 'Home'),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (_, _) => const DiscoverPage(),
                routes: [
                  GoRoute(
                    path: ':opportunityId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, state) => OpportunityDetailPage(
                      opportunityId: state.pathParameters['opportunityId']!,
                      backLabel: 'Discover',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (_, _) => const ScheduleHubPage(),
                routes: [
                  GoRoute(
                    path: 'availability',
                    builder: (_, _) => const AvailabilityPage(),
                  ),
                  GoRoute(
                    path: 'past',
                    builder: (_, _) => const PastShiftsPage(),
                  ),
                  GoRoute(
                    path: 'events',
                    builder: (_, _) => const EventsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/messages',
                builder: (_, _) => const MessagesHubPage(),
                routes: [
                  GoRoute(
                    path: 'notifications',
                    builder: (_, _) =>
                        const NotificationsPage(backLabel: 'Inbox'),
                  ),
                  GoRoute(
                    path: 'chat/:conversationId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, state) => ChatPage(
                      conversationId: state.pathParameters['conversationId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileHubPage(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'growth',
                    builder: (_, state) {
                      final tab = GrowthHubTabX.fromQuery(
                        state.uri.queryParameters['tab'],
                      );
                      return GrowthHubPage(initialTab: tab);
                    },
                  ),
                  GoRoute(
                    path: 'settings',
                    builder: (_, _) => const SettingsPage(),
                  ),
                  GoRoute(
                    path: 'achievements',
                    builder: (_, _) => const AchievementsPage(),
                  ),
                  GoRoute(
                    path: 'leaderboard',
                    builder: (_, _) => const LeaderboardPage(),
                  ),
                  GoRoute(
                    path: 'certificates',
                    builder: (_, _) => const CertificatesPage(),
                  ),
                  GoRoute(
                    path: 'send-kudos',
                    builder: (_, _) => const SendKudosPage(),
                  ),
                  GoRoute(
                    path: 'availability',
                    builder: (_, _) => const AvailabilityPage(),
                  ),
                  GoRoute(
                    path: 'organizations',
                    builder: (_, _) => const OrganizationsPage(),
                  ),
                  GoRoute(
                    path: 'onboarding',
                    builder: (_, _) => const OnboardingHubPage(),
                    routes: [
                      GoRoute(
                        path: 'waiver/:waiverId',
                        builder: (_, state) => WaiverSignPage(
                          waiverId: state.pathParameters['waiverId']!,
                        ),
                      ),
                      GoRoute(
                        path: 'step/:requirementId',
                        builder: (_, state) => OnboardingStepPage(
                          requirementId: state.pathParameters['requirementId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'training',
                    builder: (_, _) => const TrainingHubPage(),
                    routes: [
                      GoRoute(
                        path: ':moduleId',
                        builder: (_, state) => TrainingDetailPage(
                          moduleId: state.pathParameters['moduleId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(this._ref) {
    _sub = _ref.read(authRepositoryProvider).authStateChanges.listen((_) {
      notifyListeners();
      _ref.invalidate(welcomeCompleteProvider);
      _ref.invalidate(introCompleteProvider);
      _ref.invalidate(userRoleProvider);
      _ref.invalidate(dashboardProvider);
      _ref.invalidate(headerProfileProvider);
      _ref.invalidate(onboardingSnapshotProvider);
      _ref.read(moreMenuOpenProvider.notifier).state = false;
    });
  }

  final Ref _ref;
  StreamSubscription<AuthState>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
