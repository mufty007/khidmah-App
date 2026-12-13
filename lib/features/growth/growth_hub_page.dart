import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// "Growth & Rewards": points balance, level track, weekly chart and
/// history; the rewards catalogue; and kudos received.
class GrowthHubPage extends ConsumerStatefulWidget {
  const GrowthHubPage({super.key, this.initialTab});
  final GrowthHubTab? initialTab;

  @override
  ConsumerState<GrowthHubPage> createState() => _GrowthHubPageState();
}

class _GrowthHubPageState extends ConsumerState<GrowthHubPage> {
  final _scroll = ScrollController();
  late GrowthHubTab _tab = widget.initialTab ?? GrowthHubTab.points;

  @override
  void didUpdateWidget(covariant GrowthHubPage old) {
    super.didUpdateWidget(old);
    if (widget.initialTab != null && widget.initialTab != old.initialTab) {
      _tab = widget.initialTab!;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _back() => context.canPop() ? context.pop() : context.go('/profile');

  Future<void> _refresh() async {
    ref.invalidate(pointsProvider);
    ref.invalidate(rewardsProvider);
    ref.invalidate(kudosProvider);
    ref.invalidate(kudosGivenCountProvider);
    await ref.read(dashboardProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final dash = ref.watch(dashboardProvider).valueOrNull;
    final pointsData = ref.watch(pointsProvider).valueOrNull;
    final points = pointsData?.totalPoints ?? dash?.rewardPoints ?? 0;
    final level = volunteerLevel(points);
    final streak = dash?.currentStreak ?? 0;
    final initial = ref.watch(headerProfileProvider).valueOrNull?['initial'];

    final body = switch (_tab) {
      GrowthHubTab.points => _PointsTab(points: points),
      GrowthHubTab.rewards => _RewardsTab(points: points),
      GrowthHubTab.kudos => const _KudosTab(),
    };

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: NfScrollChrome(
        controller: _scroll,
        dark: true,
        title: 'Growth & Rewards',
        onBack: _back,
        threshold: 190,
        child: RefreshIndicator(
          color: KhidmahColors.night,
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: _refresh,
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: nfScrollBottom(context)),
            children: [
              NfHero(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 42),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NfBackPill(label: 'Profile', onTap: _back, dark: true),
                        const Spacer(),
                        NfAvatar(
                          name: initial ?? 'U',
                          size: 40,
                          tone: KhidmahTone.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Growth & Rewards',
                      style: NfType.h1(
                        color: Colors.white,
                      ).copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          nfNumber(points),
                          style: NfType.number(color: Colors.white, size: 54),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'pts',
                          style: NfType.title(
                            color: KhidmahColors.amber,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Level $level · ${volunteerLevelName(level)}',
                          style: NfType.label(
                            color: KhidmahColors.lavender,
                          ).copyWith(fontSize: 13.5),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 15,
                              color: KhidmahColors.amber,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$streak-week streak',
                              style: NfType.label(
                                color: KhidmahColors.lavender,
                              ).copyWith(fontSize: 13.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    NfSegmented(
                      dark: true,
                      labels: GrowthHubTabX.labels,
                      selected: _tab.index,
                      onSelected: (i) =>
                          setState(() => _tab = GrowthHubTabX.fromIndex(i)),
                    ),
                  ],
                ),
              ),
              NfSheetTop(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Points
// ════════════════════════════════════════════════════════════════════════

class _PointsTab extends ConsumerStatefulWidget {
  const _PointsTab({required this.points});
  final num points;

  @override
  ConsumerState<_PointsTab> createState() => _PointsTabState();
}

class _PointsTabState extends ConsumerState<_PointsTab> {
  int _period = 0; // 0 this month · 1 last 3 months · 2 all time
  static const _periods = ['This month', 'Last 3 months', 'All time'];

  Future<void> _pickPeriod() async {
    final picked = await showNfSheet<int>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Show points from',
        children: [
          NfListCard(
            children: [
              for (var i = 0; i < _periods.length; i++)
                NfRow(
                  title: _periods[i],
                  trailing: i == _period
                      ? const Icon(
                          Icons.check_rounded,
                          color: KhidmahColors.violet,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(i),
                ),
            ],
          ),
        ],
      ),
    );
    if (picked != null) setState(() => _period = picked);
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(pointsProvider);
    final level = volunteerLevel(widget.points);
    final toGo = pointsToNextLevel(widget.points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LevelTrack(level: level, toGo: toGo),
        const SizedBox(height: 12),
        history.when(
          loading: () => const NfLoading(),
          error: (e, _) => NfEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn’t load your points',
            actionLabel: 'Try again',
            onAction: () => ref.invalidate(pointsProvider),
          ),
          data: (d) {
            final now = DateTime.now();
            final cutoff = switch (_period) {
              0 => DateTime(now.year, now.month),
              1 => DateTime(now.year, now.month - 2),
              _ => DateTime(2000),
            };
            final rows = d.history.where((h) {
              final at = DateTime.tryParse(h['created_at'] as String? ?? '');
              return at != null && !at.toLocal().isBefore(cutoff);
            }).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WeeklyChart(history: d.history),
                NfSectionHeader(
                  title: 'Points history',
                  actionLabel: _periods[_period],
                  onAction: _pickPeriod,
                  padding: const EdgeInsets.only(top: 22, bottom: 12),
                ),
                if (rows.isEmpty)
                  const NfEmpty(
                    icon: Icons.star_outline_rounded,
                    title: 'No points in this period',
                    message: 'Serve a shift and your points land here.',
                  )
                else
                  NfListCard(children: [for (final h in rows) _HistoryRow(h)]),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LevelTrack extends StatelessWidget {
  const _LevelTrack({required this.level, required this.toGo});
  final int level;
  final int toGo;

  @override
  Widget build(BuildContext context) {
    final first = (level - 3).clamp(1, 6);
    final levels = [for (var i = first; i < first + 5; i++) i];

    Widget dot(int l) {
      final done = l <= level;
      final current = l == level;
      final size = current ? 32.0 : 24.0;
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? KhidmahColors.amber : KhidmahColors.violetSoft,
          boxShadow: current
              ? const [
                  BoxShadow(color: Colors.white, spreadRadius: 3),
                  BoxShadow(color: KhidmahColors.amber, spreadRadius: 5),
                ]
              : null,
        ),
        child: Text(
          '$l',
          style: NfType.label(
            color: done ? KhidmahColors.onAmber : KhidmahColors.inkMuted,
          ).copyWith(fontWeight: FontWeight.w800, fontSize: 12),
        ),
      );
    }

    return NfCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('YOUR LEVEL', style: NfType.overline()),
              const Spacer(),
              Text(
                level >= 10
                    ? 'Top level reached'
                    : '${nfNumber(toGo)} pts to ${volunteerLevelName(level + 1)}',
                style: NfType.label(color: KhidmahColors.ink),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                for (var i = 0; i < levels.length; i++) ...[
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          color: levels[i] <= level
                              ? KhidmahColors.amber
                              : KhidmahColors.violetSoft,
                        ),
                      ),
                    ),
                  dot(levels[i]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final l in levels)
                SizedBox(
                  width: 58,
                  child: Text(
                    volunteerLevelName(l).toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: NfType.overline(
                      size: 10,
                      color: l == level
                          ? KhidmahColors.onAmber
                          : KhidmahColors.inkMuted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.history});
  final List<Map<String, dynamic>> history;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisWeek = today.subtract(Duration(days: today.weekday % 7));
    final weeks = [
      for (var i = 4; i >= 0; i--) thisWeek.subtract(Duration(days: 7 * i)),
    ];
    final totals = List<int>.filled(5, 0);
    for (final h in history) {
      final at = DateTime.tryParse(h['created_at'] as String? ?? '')?.toLocal();
      final pts = (h['points'] as num?)?.toInt() ?? 0;
      if (at == null || pts <= 0) continue;
      for (var i = 4; i >= 0; i--) {
        if (!at.isBefore(weeks[i])) {
          if (at.isBefore(weeks[i].add(const Duration(days: 7)))) {
            totals[i] += pts;
          }
          break;
        }
      }
    }
    final sum = totals.fold<int>(0, (a, b) => a + b);
    final peak = math.max(1, totals.reduce(math.max));

    return NfCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              Text('Points by week', style: NfType.title(size: 15)),
              const Spacer(),
              Text(
                '+${nfNumber(sum)} in 5 weeks',
                style: NfType.label(
                  color: KhidmahColors.green,
                ).copyWith(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Weekly points: ${totals.join(', ')}, latest is this week',
            child: SizedBox(
              height: 118,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 5; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            nfNumber(totals[i]),
                            style: NfType.label(
                              color: i == 4
                                  ? KhidmahColors.ink
                                  : KhidmahColors.inkMuted,
                            ).copyWith(fontSize: 11.5),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: math.max(6, 74 * totals[i] / peak),
                            decoration: BoxDecoration(
                              color: i == 4
                                  ? KhidmahColors.amber
                                  : KhidmahColors.violetSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('MMM d').format(weeks[i]),
                            maxLines: 1,
                            style: NfType.label().copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow(this.h);
  final Map<String, dynamic> h;

  @override
  Widget build(BuildContext context) {
    final at = DateTime.tryParse(h['created_at'] as String? ?? '')?.toLocal();
    final pts = (h['points'] as num?)?.toInt() ?? 0;
    final reason = (h['reason'] as String?)?.trim();
    final parts = (reason == null || reason.isEmpty)
        ? <String>['Points']
        : reason.split(' · ');
    final org = (h['organizations'] as Map<String, dynamic>?)?['name'];
    final subtitle = parts.length > 1 ? parts.sublist(1).join(' · ') : org;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Text(
                  at == null ? '' : DateFormat('MMM').format(at).toUpperCase(),
                  style: NfType.overline(size: 10.5),
                ),
                Text(
                  at == null ? '' : '${at.day}',
                  style: NfType.title(size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  parts.first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.rowTitle(),
                ),
                if (subtitle is String && subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.meta(size: 12.5),
                  ),
              ],
            ),
          ),
          Text(
            pts >= 0 ? '+${nfNumber(pts)}' : '−${nfNumber(-pts)}',
            style: NfType.rowTitle(
              color: pts >= 0 ? KhidmahColors.green : KhidmahColors.rose,
            ).copyWith(fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Rewards
// ════════════════════════════════════════════════════════════════════════

KhidmahTone _toneFor(RewardCategory c) => switch (c) {
  RewardCategory.vouchers => KhidmahTone.amber,
  RewardCategory.gear => KhidmahTone.violet,
  RewardCategory.donate => KhidmahTone.rose,
  RewardCategory.all => KhidmahTone.blue,
};

class _RewardsTab extends ConsumerStatefulWidget {
  const _RewardsTab({required this.points});
  final num points;

  @override
  ConsumerState<_RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends ConsumerState<_RewardsTab> {
  int _filter = 0;

  Future<void> _redeem(Map<String, dynamic> item, int cost) async {
    final name = item['name'] as String? ?? 'Reward';
    final org = rewardSubtitleForItem(item);
    final category = rewardCategoryForItem(item);
    final ok = await showNfSheet<bool>(
      context,
      builder: (ctx) => NfSheetBody(
        title: name,
        subtitle: (item['description'] as String?) ?? org,
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NfButton(
              label: 'Redeem for ${nfNumber(cost)} pts',
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 10),
            NfButton(
              label: 'Not now',
              style: NfButtonStyle.outline,
              height: 48,
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ],
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: NfIconTile(
              icon: rewardIconForCategory(category),
              tone: _toneFor(category),
              size: 76,
              radius: 24,
            ),
          ),
          const SizedBox(height: 16),
          NfListCard(
            children: [
              NfRow(
                title: 'Cost',
                trailing: Text(
                  '${nfNumber(cost)} pts',
                  style: NfType.rowTitle(),
                ),
              ),
              NfRow(
                title: 'Your balance after',
                trailing: Text(
                  '${nfNumber(widget.points - cost)} pts',
                  style: NfType.rowTitle(),
                ),
              ),
              NfRow(
                title: 'From',
                trailing: Text(org, style: NfType.rowTitle()),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your coordinator confirms the reward and lets you know in your '
            'Inbox. Rewards can’t be exchanged for cash.',
            style: NfType.meta(size: 12.5),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final orgId = item['organization_id'] as String?;
    final vpId = ref
        .read(volunteerIdentityProvider)
        .valueOrNull
        ?.volunteerProfileId;
    if (orgId == null || vpId == null) {
      nfToast(context, 'This reward can’t be redeemed right now.', error: true);
      return;
    }
    try {
      await ref
          .read(growthRepositoryProvider)
          .redeemReward(
            rewardId: item['id'] as String,
            organizationId: orgId,
            pointsCost: cost,
            volunteerProfileId: vpId,
          );
      ref.invalidate(rewardsProvider);
      ref.invalidate(pointsProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) nfToast(context, 'Redeemed $name. Watch your Inbox.');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t redeem: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rewards = ref.watch(rewardsProvider);
    const cats = RewardCategory.values;

    return rewards.when(
      loading: () => const NfLoading(),
      error: (e, _) => NfEmpty(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn’t load rewards',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(rewardsProvider),
      ),
      data: (r) {
        final items = r.catalog
            .where(
              (i) =>
                  cats[_filter] == RewardCategory.all ||
                  rewardCategoryForItem(i) == cats[_filter],
            )
            .toList();
        final nextLocked = r.catalog
            .where((i) => ((i['points_required'] as num?) ?? 0) > widget.points)
            .firstOrNull;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NfChipBar(
              labels: [for (final c in cats) c.label],
              selected: _filter,
              onSelected: (i) => setState(() => _filter = i),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: 14),
            if (r.catalog.isEmpty)
              const NfEmpty(
                icon: Icons.card_giftcard_rounded,
                title: 'No rewards yet',
                message:
                    'Your organizations haven’t added rewards. Keep earning, '
                    'your points will be waiting.',
              )
            else if (items.isEmpty)
              const NfEmpty(
                icon: Icons.filter_alt_off_rounded,
                title: 'Nothing in this category',
              )
            else
              for (final item in items) ...[
                _RewardCard(
                  item: item,
                  points: widget.points,
                  onRedeem: (cost) => _redeem(item, cost),
                ),
                const SizedBox(height: 10),
              ],
            if (nextLocked != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                child: Text(
                  '${nfNumber(((nextLocked['points_required'] as num?) ?? 0) - widget.points)}'
                  ' more pts unlocks ${nextLocked['name'] ?? 'the next reward'}.',
                  textAlign: TextAlign.center,
                  style: NfType.meta(),
                ),
              ),
            if (r.redemptions.isNotEmpty) ...[
              const NfSectionHeader(title: 'Your redemptions'),
              NfListCard(
                children: [
                  for (final x in r.redemptions.take(10))
                    NfRow(
                      title:
                          ((x['rewards_catalog'] as Map?)?['name']
                              as String?) ??
                          'Reward',
                      subtitle:
                          '${nfNumber((x['points_spent'] as num?) ?? 0)} pts',
                      trailing: NfTag(
                        label: (x['status'] as String?) ?? 'pending',
                        tone:
                            x['status'] == 'fulfilled' ||
                                x['status'] == 'approved'
                            ? KhidmahTone.green
                            : KhidmahTone.amber,
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard({
    required this.item,
    required this.points,
    required this.onRedeem,
  });
  final Map<String, dynamic> item;
  final num points;
  final ValueChanged<int> onRedeem;

  @override
  Widget build(BuildContext context) {
    final cost = (item['points_required'] as num?)?.toInt() ?? 0;
    final category = rewardCategoryForItem(item);
    final affordable = points >= cost;
    final gap = cost - points.toInt();

    return NfCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          Row(
            children: [
              NfIconTile(
                icon: rewardIconForCategory(category),
                tone: _toneFor(category),
                size: 48,
                radius: 15,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] as String? ?? 'Reward',
                      style: NfType.title(size: 15),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${nfNumber(cost)} pts',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: KhidmahColors.onAmber,
                            ),
                          ),
                          TextSpan(
                            text: affordable
                                ? ' · ${rewardSubtitleForItem(item)}'
                                : ' · ${nfNumber(gap)} to go',
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NfType.meta(size: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (affordable)
                NfButton(
                  label: 'Redeem',
                  height: 40,
                  fontSize: 13.5,
                  expand: false,
                  onPressed: () => onRedeem(cost),
                )
              else
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: KhidmahColors.violetSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: KhidmahColors.inkMuted,
                      ),
                      const SizedBox(width: 5),
                      Text('Locked', style: NfType.label()),
                    ],
                  ),
                ),
            ],
          ),
          if (!affordable && cost > 0) ...[
            const SizedBox(height: 12),
            NfProgressBar(
              value: (points / cost).clamp(0.0, 1.0).toDouble(),
              color: KhidmahColors.amber,
              height: 6,
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Kudos
// ════════════════════════════════════════════════════════════════════════

const kudosCategoryLabels = {
  'great_work': 'Great work',
  'team_player': 'Teamwork',
  'above_beyond': 'Extra mile',
  'reliable': 'Reliability',
  'positive_attitude': 'Kindness',
  'leadership': 'Leadership',
  'innovation': 'Innovation',
};

class _KudosTab extends ConsumerWidget {
  const _KudosTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kudos = ref.watch(kudosProvider);
    final given = ref.watch(kudosGivenCountProvider).valueOrNull;
    final history = ref.watch(pointsProvider).valueOrNull?.history ?? const [];

    return kudos.when(
      loading: () => const NfLoading(),
      error: (e, _) => NfEmpty(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn’t load kudos',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(kudosProvider),
      ),
      data: (list) {
        final fromKudos = pointsFromKudosHistory(history);
        Widget stat(IconData icon, String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KhidmahColors.line),
            ),
            child: Column(
              children: [
                Icon(icon, size: 18, color: KhidmahColors.amber),
                const SizedBox(height: 4),
                Text(value, style: NfType.title(size: 19)),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.label().copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                stat(Icons.favorite_rounded, '${list.length}', 'received'),
                const SizedBox(width: 8),
                stat(
                  Icons.volunteer_activism_rounded,
                  given == null ? '—' : '$given',
                  'given',
                ),
                const SizedBox(width: 8),
                stat(Icons.star_rounded, nfNumber(fromKudos), 'pts from kudos'),
              ],
            ),
            const SizedBox(height: 12),
            NfButton(
              label: 'Send kudos to a teammate',
              icon: Icons.favorite_border_rounded,
              height: 52,
              onPressed: () => context.push('/profile/send-kudos'),
            ),
            const NfSectionHeader(title: 'Recent kudos'),
            if (list.isEmpty)
              const NfEmpty(
                icon: Icons.favorite_outline_rounded,
                title: 'No kudos yet',
                message:
                    'When a coordinator or teammate thanks you, it shows here.',
              )
            else
              for (final k in list) ...[
                _KudosCard(kudo: k),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _KudosCard extends StatelessWidget {
  const _KudosCard({required this.kudo});
  final Map<String, dynamic> kudo;

  @override
  Widget build(BuildContext context) {
    final name = kudo['giver_name'] as String? ?? 'A coordinator';
    final category = kudo['category'] as String?;
    final label = kudosCategoryLabels[category] ?? category ?? 'Kudos';
    final message = (kudo['message'] as String?)?.trim();
    final pts = kudosPointsForCategory(category);
    const tones = [
      KhidmahTone.violet,
      KhidmahTone.amber,
      KhidmahTone.blue,
      KhidmahTone.green,
      KhidmahTone.rose,
    ];

    return NfCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NfAvatar(
                name: name,
                size: 40,
                tone: tones[name.hashCode.abs() % tones.length],
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: NfType.rowTitle()),
                    Text(
                      formatKudosDate(kudo['created_at'] as String?),
                      style: NfType.meta(size: 12.5),
                    ),
                  ],
                ),
              ),
              NfPointsPill(points: pts),
            ],
          ),
          if (message != null && message.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('“$message”', style: NfType.body(size: 14)),
          ],
          const SizedBox(height: 10),
          NfTag(label: label, tone: KhidmahTone.violet),
        ],
      ),
    );
  }
}
