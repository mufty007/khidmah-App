import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/achievements.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class AchievementsPage extends ConsumerWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(dashboardProvider).valueOrNull;
    final orgs =
        ref.watch(organizationMembershipsProvider).valueOrNull ?? const [];
    final certs = ref.watch(certificatesProvider).valueOrNull ?? const [];
    final kudos = ref.watch(kudosProvider).valueOrNull ?? const [];
    final points = dash?.rewardPoints ?? 0;
    final level = volunteerLevel(points);

    final all = computeAchievements(
      shifts: dash?.stats.completedShifts ?? 0,
      hours: (dash?.stats.totalHours ?? 0).toDouble(),
      points: points,
      streak: dash?.currentStreak ?? 0,
      kudos: kudos.length,
      organizations: orgs.length,
      certificates: certs.length,
    );
    final earned = all.where((a) => a.earned).length;
    final toGo = pointsToNextLevel(points);
    final shiftsToGo = (toGo / (kPointsPerHour * 2)).ceil();

    return NfPage(
      backLabel: 'Profile',
      title: 'Achievements',
      subtitle: '$earned of ${all.length} badges unlocked',
      onRefresh: () async {
        ref.invalidate(certificatesProvider);
        ref.invalidate(kudosProvider);
        await ref.read(dashboardProvider.notifier).refresh();
      },
      children: [
        const SizedBox(height: 18),
        NfDarkCard(
          radius: 24,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: levelProgress(points),
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: KhidmahColors.amber,
                        backgroundColor: Colors.white.withValues(alpha: .1),
                      ),
                    ),
                    const Icon(
                      Icons.star_rounded,
                      size: 34,
                      color: KhidmahColors.amber,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEXT UP',
                      style: NfType.overline(color: KhidmahColors.amber),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Level ${level + 1} · ${volunteerLevelName(level + 1)}',
                      style: NfType.title(color: Colors.white, size: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${nfNumber(toGo)} pts to go — about $shiftsToGo two-hour '
                      '${shiftsToGo == 1 ? 'shift' : 'shifts'}.',
                      style: NfType.meta(
                        color: KhidmahColors.lavender,
                        size: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const NfSectionHeader(title: 'Your badges'),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .78,
          children: [for (final a in all) _BadgeCard(a: a)],
        ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.a});
  final Achievement a;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      radius: 20,
      dashed: !a.earned,
      shadow: a.earned,
      color: a.earned ? Colors.white : Colors.transparent,
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: a.earned ? KhidmahColors.amberSoft : KhidmahColors.page,
              shape: BoxShape.circle,
              boxShadow: a.earned
                  ? const [
                      BoxShadow(color: KhidmahColors.amber, spreadRadius: 3),
                    ]
                  : null,
            ),
            child: Icon(
              a.earned ? a.icon : Icons.lock_outline_rounded,
              size: 25,
              color: a.earned ? KhidmahColors.onAmber : KhidmahColors.inkMuted,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            a.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NfType.rowTitle(
              color: a.earned ? KhidmahColors.ink : KhidmahColors.inkMuted,
            ).copyWith(fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            a.detail,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: NfType.meta(size: 11.5),
          ),
          if (!a.earned && a.progress > 0) ...[
            const SizedBox(height: 8),
            NfProgressBar(value: a.progress, height: 4),
          ],
        ],
      ),
    );
  }
}
