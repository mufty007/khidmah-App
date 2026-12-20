import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/data/models/volunteer_identity.dart';
import 'package:khidmah/data/repositories/growth_repository.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/data/repositories/messages_repository.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/data/repositories/onboarding_repository.dart';
import 'package:khidmah/data/repositories/opportunities_repository.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/data/repositories/shifts_repository.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

final identityRepositoryProvider = Provider<VolunteerIdentityRepository>(
  (ref) => VolunteerIdentityRepository(ref.watch(supabaseClientProvider)),
);

final volunteerIdentityProvider = FutureProvider<VolunteerIdentity?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(identityRepositoryProvider).fetch();
});

final opportunitiesRepositoryProvider = Provider<OpportunitiesRepository>(
  (ref) => OpportunitiesRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(identityRepositoryProvider),
  ),
);

final discoverProvider =
    FutureProvider<({List<OpportunityItem> items, DiscoverStats stats})>(
      (ref) => ref.watch(opportunitiesRepositoryProvider).fetchDiscover(),
    );

final opportunityDetailProvider =
    FutureProvider.family<OpportunityItem?, String>((ref, id) {
      ref.watch(authStateProvider);
      return ref.watch(opportunitiesRepositoryProvider).fetchById(id);
    });

final shiftsRepositoryProvider = Provider<ShiftsRepository>((ref) {
  final repo = ShiftsRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(identityRepositoryProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final shiftsProvider = FutureProvider<List<UpcomingShift>>((ref) {
  final repo = ref.watch(shiftsRepositoryProvider);
  repo.subscribeHours(() => ref.invalidateSelf());
  return repo.fetchSignups();
});

final hoursProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  ref.watch(shiftsProvider);
  return ref.watch(shiftsRepositoryProvider).fetchHoursRows();
});

final availabilityProvider = FutureProvider<Map<String, dynamic>?>((ref) {
  return ref.watch(shiftsRepositoryProvider).fetchAvailability();
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(identityRepositoryProvider),
  ),
);

final profileDataProvider = FutureProvider<ProfileData>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(profileRepositoryProvider).fetchProfile();
});

final organizationsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(profileRepositoryProvider).fetchOrganizations();
});

final organizationMembershipsProvider =
    FutureProvider<List<OrganizationMembership>>((ref) {
      return ref
          .watch(profileRepositoryProvider)
          .fetchOrganizationMemberships();
    });

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  final repo = NotificationsRepository(ref.watch(supabaseClientProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  final repo = ref.watch(notificationsRepositoryProvider);
  repo.subscribe(() => ref.invalidateSelf());
  return repo.fetch();
});

final notificationsUnreadProvider = Provider<int>((ref) {
  final data = ref.watch(notificationsProvider);
  return data.maybeWhen(
    data: (list) => list
        .where(
          (n) =>
              !n.isRead && DateTime.now().difference(n.createdAt).inDays <= 14,
        )
        .length,
    orElse: () => 0,
  );
});

/// Excludes message push duplicates — those are tracked via [messagesUnreadProvider].
final nonMessageNotificationsUnreadProvider = Provider<int>((ref) {
  final data = ref.watch(notificationsProvider);
  return data.maybeWhen(
    data: (list) => list
        .where(
          (n) =>
              !n.isRead &&
              !NotificationsRepository.isMessageNotification(n) &&
              DateTime.now().difference(n.createdAt).inDays <= 14,
        )
        .length,
    orElse: () => 0,
  );
});

final messagesRepositoryProvider = Provider<MessagesRepository>((ref) {
  final repo = MessagesRepository(ref.watch(supabaseClientProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

final conversationsProvider = FutureProvider<List<ConversationSummary>>((ref) {
  final repo = ref.watch(messagesRepositoryProvider);
  repo.subscribeInbox(() => ref.invalidateSelf());
  return repo.fetchConversations();
});

final messagesUnreadProvider = Provider<int>((ref) {
  final data = ref.watch(conversationsProvider);
  return data.maybeWhen(
    data: (list) => list.fold<int>(0, (s, c) => s + c.unreadCount),
    orElse: () => 0,
  );
});

final inboxBadgeProvider = Provider<int>((ref) {
  return ref.watch(messagesUnreadProvider) +
      ref.watch(nonMessageNotificationsUnreadProvider);
});

/// True while the More slide-out menu is open (highlights the More tab).
final moreMenuOpenProvider = StateProvider<bool>((ref) => false);

final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => OnboardingRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(identityRepositoryProvider),
  ),
);

final onboardingSnapshotProvider = FutureProvider<OnboardingSnapshot>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(onboardingRepositoryProvider).fetchSnapshot();
});

/// Growth hub tab selection (Goals, Leaderboard, Rewards, etc.).
final growthHubTabProvider = StateProvider<GrowthHubTab>(
  (ref) => GrowthHubTab.points,
);

/// Discover list filter: 0 Available, 1 Signed Up, 2 All, 3 Past.
final discoverFilterProvider = StateProvider<int>((ref) => 0);

enum DiscoverChip { all, thisWeek, withTeam, kitchen, events }

final discoverChipFilterProvider = StateProvider<DiscoverChip>(
  (ref) => DiscoverChip.all,
);

final discoverGenderFilterProvider = StateProvider<String>((ref) => 'all');

final discoverDepartmentFilterProvider = StateProvider<String>((ref) => 'all');

/// all | with_limit
final discoverAgeFilterProvider = StateProvider<String>((ref) => 'all');

final discoverUrgentOnlyProvider = StateProvider<bool>((ref) => false);

final messageableUsersProvider = FutureProvider<List<MessageableUser>>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(messagesRepositoryProvider).fetchMessageableUsers();
});

/// Who to message about an organization's shifts (coordinator first).
final organizationContactProvider =
    FutureProvider.family<(MessageableUser, String)?, String>((ref, orgId) {
      ref.watch(authStateProvider);
      return ref
          .watch(messagesRepositoryProvider)
          .fetchOrganizationContact(orgId);
    });

final growthRepositoryProvider = Provider<GrowthRepository>(
  (ref) => GrowthRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(identityRepositoryProvider),
  ),
);

final growthGoalsProvider = FutureProvider<GrowthGoalsData>((ref) {
  return ref.watch(growthRepositoryProvider).fetchGoals();
});

final kudosProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(growthRepositoryProvider).fetchKudos();
});

final rewardsProvider = FutureProvider<RewardsData>((ref) {
  return ref.watch(growthRepositoryProvider).fetchRewards();
});

final pointsProvider = FutureProvider<PointsData>((ref) {
  return ref.watch(growthRepositoryProvider).fetchPoints();
});

final certificatesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(growthRepositoryProvider).fetchCertificates();
});

final leaderboardOrgFilterProvider = StateProvider<String?>((ref) => null);

final leaderboardProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  final orgId = ref.watch(leaderboardOrgFilterProvider);
  return ref
      .watch(growthRepositoryProvider)
      .fetchLeaderboard(organizationId: orgId);
});

final teammatesProvider = FutureProvider<List<Teammate>>((ref) {
  return ref.watch(growthRepositoryProvider).fetchTeammates();
});

final kudosGivenCountProvider = FutureProvider<int?>((ref) {
  return ref.watch(growthRepositoryProvider).fetchKudosGivenCount();
});

final leaderboardPeriodProvider = StateProvider<LeaderboardPeriod>(
  (ref) => LeaderboardPeriod.thisMonth,
);

final eventsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.watch(shiftsRepositoryProvider).fetchEvents();
});
