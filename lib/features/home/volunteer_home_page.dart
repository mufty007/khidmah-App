import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/hijri_date.dart';
import 'package:khidmah/features/home/widgets/dashboard_hero.dart';
import 'package:khidmah/features/home/widgets/upcoming_shifts_section.dart';
class VolunteerHomePage extends ConsumerWidget {
  const VolunteerHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final profile = ref.watch(headerProfileProvider);
    final inboxBadge = ref.watch(inboxBadgeProvider);

    return dashboard.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: KhidmahColors.muted),
              const SizedBox(height: 16),
              Text('Failed to load dashboard', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(dashboardProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        final badge = computeBadgeProgress(data.rewardPoints);
        final profileData = profile.valueOrNull;

        return RefreshIndicator(
          color: KhidmahColors.primary,
          onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: DashboardHero(
                  hijriDate: formatHomeHijriDate(DateTime.now()),
                  userName: data.userName,
                  rewardPoints: data.rewardPoints,
                  totalHours: data.stats.totalHours,
                  completedShifts: data.stats.completedShifts,
                  weekStreak: data.currentStreak,
                  nextBadgeTier: badge.nextTier,
                  badgeProgress: badge.progress,
                  pointsAway: badge.pointsAway,
                  notificationCount: inboxBadge,
                  profileInitial: profileData?['initial'] ?? 'U',
                  profileAvatarUrl: profileData?['avatar_url'],
                  onNotificationsTap: () => context.go('/notifications'),
                  onProfileTap: () => context.go('/profile'),
                  onCheckInTap: () => context.push('/share/qr'),
                  onFindShiftsTap: () => context.go('/discover'),
                ),
              ),
              SliverToBoxAdapter(
                child: Transform.translate(
                  offset: const Offset(0, -24),
                  child: Container(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.sizeOf(context).height * 0.52,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: UpcomingShiftsSection(
                      shifts: data.upcomingShifts,
                      staffingCallout: data.staffingCallout,
                      onFindOpportunities: () => context.go('/discover'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
