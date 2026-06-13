import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/features/profile/widgets/growth/leaderboard_dark_header.dart';
import 'package:khidmah/features/profile/widgets/growth/leaderboard_podium.dart';
import 'package:khidmah/features/profile/widgets/growth/leaderboard_rank_row.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';

class LeaderboardTabContent extends ConsumerWidget {
  const LeaderboardTabContent({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider);
    final orgs = ref.watch(organizationsProvider);
    final period = ref.watch(leaderboardPeriodProvider);
    final selectedOrgId = ref.watch(leaderboardOrgFilterProvider);
    final profile = ref.watch(profileDataProvider);
    final dashboard = ref.watch(dashboardProvider);

    final userName = profile.valueOrNull?.fullName ??
        dashboard.valueOrNull?.userName ??
        '';

    return ColoredBox(
      color: const Color(0xFF2D2450),
      child: board.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: KhidmahColors.gold),
        ),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          final orgOptions = orgs.valueOrNull
                  ?.map((row) {
                    final org = row['organizations'] as Map<String, dynamic>?;
                    final id = row['organization_id'] as String?;
                    final name = org?['name'] as String?;
                    if (id == null || name == null) return null;
                    return (id: id, name: name);
                  })
                  .whereType<({String id, String name})>()
                  .toList() ??
              [];

          var orgName = orgOptions.isNotEmpty
              ? orgOptions.first.name
              : 'Organization';
          if (selectedOrgId != null) {
            for (final o in orgOptions) {
              if (o.id == selectedOrgId) {
                orgName = o.name;
                break;
              }
            }
          }

          if (period == LeaderboardPeriod.teams) {
            return Column(
              children: [
                LeaderboardDarkHeader(
                  orgName: orgName,
                  orgs: orgOptions,
                  selectedOrgId: selectedOrgId,
                  onOrgChanged: (id) =>
                      ref.read(leaderboardOrgFilterProvider.notifier).state =
                          id,
                  period: period,
                  onPeriodChanged: (p) =>
                      ref.read(leaderboardPeriodProvider.notifier).state = p,
                  onBack: onBack,
                ),
                const Expanded(
                  child: ColoredBox(
                    color: KhidmahColors.pageBackground,
                    child: KhidmahEmptyState(
                      icon: Icons.groups_outlined,
                      title: 'Team rankings coming soon',
                      subtitle: 'Check back for team leaderboards.',
                    ),
                  ),
                ),
              ],
            );
          }

          final sorted = sortLeaderboard(list);
          final topThree = sorted.take(3).toList();
          final rest =
              sorted.length > 3 ? sorted.sublist(3) : <Map<String, dynamic>>[];

          int? selfRank;
          Map<String, dynamic>? selfRow;
          for (var i = 0; i < sorted.length; i++) {
            final name = sorted[i]['full_name'] as String? ?? '';
            if (_isSelf(name, userName)) {
              selfRank = i + 1;
              selfRow = sorted[i];
              break;
            }
          }

          String? gapText;
          if (selfRank != null && selfRank > 1) {
            final above = sorted[selfRank - 2];
            final selfPts =
                (selfRow?['reward_points'] as num?)?.toInt() ?? 0;
            final abovePts =
                (above['reward_points'] as num?)?.toInt() ?? 0;
            final gap = abovePts - selfPts;
            if (gap > 0) {
              final aboveName =
                  (above['full_name'] as String? ?? 'Volunteer').split(' ').first;
              gapText =
                  '$gap pts behind $aboveName — one short shift closes the gap.';
            }
          }

          return RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async => ref.invalidate(leaderboardProvider),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: LeaderboardDarkHeader(
                    orgName: orgName,
                    orgs: orgOptions,
                    selectedOrgId: selectedOrgId,
                    onOrgChanged: (id) => ref
                        .read(leaderboardOrgFilterProvider.notifier)
                        .state = id,
                    period: period,
                    onPeriodChanged: (p) =>
                        ref.read(leaderboardPeriodProvider.notifier).state = p,
                    onBack: onBack,
                  ),
                ),
                if (sorted.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: KhidmahEmptyState(
                      icon: Icons.leaderboard,
                      title: 'Leaderboard empty',
                      subtitle: 'Join an organization to see rankings.',
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: LeaderboardPodium(topThree: topThree),
                  ),
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -12),
                      child: Container(
                        decoration: const BoxDecoration(
                          color: KhidmahColors.pageBackground,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: KhidmahColors.cardBorder),
                          ),
                          child: Column(
                            children: [
                              ...List.generate(rest.length, (i) {
                                final row = rest[i];
                                final name =
                                    row['full_name'] as String? ?? 'Volunteer';
                                final rank = i + 4;
                                final isSelf = _isSelf(name, userName);
                                return LeaderboardRankRow(
                                  rank: rank,
                                  name: name,
                                  points: row['reward_points'] as num? ?? 0,
                                  isSelf: isSelf,
                                  showDivider: i < rest.length - 1,
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (gapText != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Text(
                          gapText,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: KhidmahColors.discoverTextMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isSelf(String rowName, String userName) {
    if (userName.isEmpty) return false;
    return rowName.trim().toLowerCase() == userName.trim().toLowerCase();
  }
}
