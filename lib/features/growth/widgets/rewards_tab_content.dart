import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/features/profile/widgets/growth/growth_filter_chips.dart';
import 'package:khidmah/features/profile/widgets/growth/growth_reward_card.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';

class RewardsTabContent extends ConsumerStatefulWidget {
  const RewardsTabContent({super.key});

  @override
  ConsumerState<RewardsTabContent> createState() => _RewardsTabContentState();
}

class _RewardsTabContentState extends ConsumerState<RewardsTabContent> {
  RewardCategory _filter = RewardCategory.all;

  Future<void> _handleRedeem(
    BuildContext context,
    Map<String, dynamic> item,
    int cost,
  ) async {
    final name = item['name'] as String? ?? 'Reward';

    if (isDemoReward(item)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Demo reward — $name redemption coming soon.'),
        ),
      );
      return;
    }

    final orgId = item['organization_id'] as String?;
    if (orgId == null || orgId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This reward is missing organization info.')),
      );
      return;
    }

    final identity = ref.read(volunteerIdentityProvider).value;
    if (identity?.volunteerProfileId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to redeem rewards.')),
      );
      return;
    }

    try {
      await ref.read(growthRepositoryProvider).redeemReward(
            rewardId: item['id'] as String,
            organizationId: orgId,
            pointsCost: cost,
            volunteerProfileId: identity!.volunteerProfileId!,
          );
      ref.invalidate(rewardsProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(pointsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Redeemed $name!')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not redeem: $e')),
      );
    }
  }

  String? _footerHint(List<Map<String, dynamic>> catalog, num points) {
    final sorted = List<Map<String, dynamic>>.from(catalog)
      ..sort(
        (a, b) => ((a['points_required'] as num?) ?? 0)
            .compareTo((b['points_required'] as num?) ?? 0),
      );

    Map<String, dynamic>? nextLocked;
    for (final item in sorted) {
      if ((item['points_required'] as num? ?? 0) > points) {
        nextLocked = item;
        break;
      }
    }
    if (nextLocked == null) return null;

    final cost = (nextLocked['points_required'] as num?)?.toInt() ?? 0;
    final gap = (cost - points.toInt()).clamp(0, cost);
    final rawName = (nextLocked['name'] as String? ?? 'next reward').toLowerCase();
    final label = rawName.contains('umrah') || rawName.contains('raffle')
        ? 'Umrah raffle'
        : (nextLocked['name'] as String? ?? 'next reward');
    return '$gap pts more unlocks the $label — about 4 weekend shifts.';
  }

  @override
  Widget build(BuildContext context) {
    final rewards = ref.watch(rewardsProvider);
    final dashboard = ref.watch(dashboardProvider);
    final userPoints =
        dashboard.valueOrNull?.rewardPoints ?? rewards.valueOrNull?.points ?? 0;

    return Material(
      color: KhidmahColors.discoverBackground,
      child: rewards.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$e', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(rewardsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (r) {
          final catalog = r.catalog.isNotEmpty ? r.catalog : demoRewardsCatalog();
          final filtered = _filter == RewardCategory.all
              ? catalog
              : catalog
                  .where((item) => rewardCategoryForItem(item) == _filter)
                  .toList();

          final footerText = _footerHint(catalog, userPoints);

          return RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async {
              ref.invalidate(rewardsProvider);
              ref.invalidate(dashboardProvider);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                GrowthFilterChips<RewardCategory>(
                  values: RewardCategory.values,
                  selected: _filter,
                  onSelected: (f) => setState(() => _filter = f),
                  labelFor: (c) => c.label,
                  activeColor: KhidmahColors.discoverNavy,
                  activeTextColor: Colors.white,
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const KhidmahEmptyState(
                    icon: Icons.card_giftcard_outlined,
                    title: 'No rewards found',
                    subtitle: 'Try another category or check back later.',
                  )
                else
                  ...filtered.map((item) {
                    final cost =
                        (item['points_required'] as num?)?.toInt() ?? 0;
                    final canAfford = userPoints >= cost;
                    return GrowthRewardCard(
                      item: item,
                      canAfford: canAfford,
                      onRedeem: canAfford
                          ? () => _handleRedeem(context, item, cost)
                          : null,
                    );
                  }),
                if (footerText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    footerText,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      color: KhidmahColors.discoverTextMuted,
                      height: 1.45,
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
}
