import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/growth/widgets/growth_level_progress_card.dart';
import 'package:khidmah/features/profile/widgets/points_history_list.dart';
import 'package:khidmah/features/profile/widgets/points_journey_header.dart';

class PointsTabContent extends ConsumerStatefulWidget {
  const PointsTabContent({super.key});

  @override
  ConsumerState<PointsTabContent> createState() => _PointsTabContentState();
}

class _PointsTabContentState extends ConsumerState<PointsTabContent> {
  PointsHistoryPeriod _period = PointsHistoryPeriod.thisMonth;

  @override
  Widget build(BuildContext context) {
    final points = ref.watch(pointsProvider);

    return points.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (data) {
        final total = data.totalPoints;
        final level = volunteerLevel(total);
        final levelName = volunteerLevelName(level);
        final ptsToNext = pointsToNextLevel(total);
        final progress = levelProgress(total);
        final filtered = filterPointsHistory(data.history, _period);
        final entries =
            filtered.map(PointsHistoryEntry.fromMap).toList();

        return RefreshIndicator(
          color: KhidmahColors.primary,
          onRefresh: () async => ref.invalidate(pointsProvider),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: GrowthLevelProgressCard(
                  level: level,
                  levelName: levelName,
                  pointsToNext: ptsToNext,
                  progress: progress,
                ),
              ),
              SliverToBoxAdapter(
                child: PointsHistoryList(
                  entries: entries,
                  period: _period,
                  onPeriodChanged: (p) => setState(() => _period = p),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
