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
        // Rows of three that grow with their content, so long labels and
        // large system font sizes never overflow a fixed-ratio tile.
        for (var i = 0; i < all.length; i += 3) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + 3; j++) ...[
                  if (j > i) const SizedBox(width: 10),
                  Expanded(
                    child: j < all.length
                        ? _BadgeCard(a: all[j])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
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
      borderColor: a.earned ? null : KhidmahColors.line,
      shadow: a.earned,
      color: a.earned ? Colors.white : Colors.transparent,
      padding: EdgeInsets.fromLTRB(
        a.earned ? 8 : 10,
        16,
        a.earned ? 8 : 10,
        14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: a.earned ? KhidmahColors.amberSoft : KhidmahColors.page,
              shape: BoxShape.circle,
              border: a.earned ? null : Border.all(color: KhidmahColors.line),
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: NfType.rowTitle(
              color: a.earned ? KhidmahColors.ink : KhidmahColors.inkMuted,
            ).copyWith(fontSize: 13, height: 1.2),
          ),
          const SizedBox(height: 2),
          Text(
            a.detail,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: NfType.meta(size: 11.5).copyWith(height: 1.25),
          ),
          if (!a.earned) ...[
            const Spacer(),
            const SizedBox(height: 8),
            NfProgressBar(
              value: a.progress,
              height: 5,
              track: const Color(0xFFEEEBFA),
            ),
          ],
        ],
      ),
    );
  }
}
