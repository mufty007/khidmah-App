import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/profile_display.dart';
import 'package:khidmah/features/profile/widgets/profile_about_section.dart';
import 'package:khidmah/features/profile/widgets/profile_badges_carousel.dart';
import 'package:khidmah/features/profile/widgets/profile_header_section.dart';
import 'package:khidmah/features/profile/widgets/profile_org_summary_card.dart';
import 'package:khidmah/features/profile/widgets/profile_streak_progress_card.dart';

class ProfileHubPage extends ConsumerWidget {
  const ProfileHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileDataProvider);
    final dashboard = ref.watch(dashboardProvider);
    final header = ref.watch(headerProfileProvider);
    final memberships = ref.watch(organizationMembershipsProvider);

    return profile.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (data) {
        final dash = dashboard.valueOrNull;
        final headerData = header.valueOrNull;
        final rewardPoints = dash?.rewardPoints ?? 0;
        final level = volunteerLevel(rewardPoints);
        final levelName = journeyLevelName(level);
        final ptsToNext = pointsToNextLevel(rewardPoints);
        final progress = levelProgress(rewardPoints);
        final completedShifts = dash?.stats.completedShifts ?? 0;
        final totalHours = dash?.stats.totalHours ?? 0;
        final weekStreak = dash?.currentStreak ?? 0;
        final initial = headerData?['initial']?.toString() ??
            (data.fullName.isNotEmpty ? data.fullName[0].toUpperCase() : 'U');
        final avatarUrl = headerData?['avatar_url']?.toString();

        String? earliestJoin;
        memberships.valueOrNull?.forEach((m) {
          final joined = m.joinedAt;
          if (joined == null) return;
          final parsed = DateTime.tryParse(joined);
          final earliest = earliestJoin == null
              ? null
              : DateTime.tryParse(earliestJoin!);
          if (parsed == null) return;
          if (earliest == null || parsed.isBefore(earliest)) {
            earliestJoin = joined;
          }
        });

        final city = data.city.isNotEmpty
            ? data.city
            : (memberships.valueOrNull?.firstOrNull?.city ?? '');

        final badges = [
          ProfileBadgeItem(
            label: 'First Shift',
            earned: completedShifts >= 1,
          ),
          ProfileBadgeItem(
            label: 'Kitchen Pro',
            earned: data.skills.any((s) => s.toLowerCase().contains('kitchen')),
          ),
          ProfileBadgeItem(
            label: 'Eid Crew',
            earned: completedShifts >= 5,
          ),
          ProfileBadgeItem(
            label: 'Level ${level + 1}',
            earned: false,
            locked: true,
          ),
        ];
        final earnedCount = badges.where((b) => b.earned).length;

        final orgList = memberships.valueOrNull ?? [];

        return ColoredBox(
          color: KhidmahColors.discoverBackground,
          child: RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async {
              ref.invalidate(profileDataProvider);
              ref.invalidate(dashboardProvider);
              ref.invalidate(organizationMembershipsProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: ProfileHeaderSection(
                    name:
                        data.fullName.isNotEmpty ? data.fullName : 'Volunteer',
                    city: city,
                    memberSince: formatProfileSince(earliestJoin),
                    level: level,
                    levelName: levelName,
                    initial: initial,
                    avatarUrl: avatarUrl,
                    rewardPoints: rewardPoints,
                    completedShifts: completedShifts,
                    totalHours: totalHours,
                    onEditProfile: () => context.push('/profile/edit'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ProfileStreakProgressCard(
                    level: level,
                    pointsToNext: ptsToNext,
                    progress: progress,
                    weekStreak: weekStreak,
                  ),
                ),
                SliverToBoxAdapter(
                  child: ProfileAboutSection(
                    bio: data.bio,
                    skills: data.skills,
                    onEdit: () => context.push('/profile/edit'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ProfileBadgesCarousel(
                    badges: badges,
                    totalCount: earnedCount + 10,
                  ),
                ),
                if (orgList.isNotEmpty)
                  SliverToBoxAdapter(
                    child: ProfileOrgSummaryCard(
                      primary: orgList.first,
                      orgCount: orgList.length,
                      onTap: () => context.push('/profile/organizations'),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          ),
        );
      },
    );
  }
}
