import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Leaderboard: organization picker, podium for the top three and the
/// ranked list with the volunteer's own row highlighted.
class LeaderboardPage extends ConsumerStatefulWidget {
  const LeaderboardPage({super.key});

  @override
  ConsumerState<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends ConsumerState<LeaderboardPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _back() => context.canPop() ? context.pop() : context.go('/profile');

  Future<void> _pickOrg(List<(String, String)> orgs) async {
    final current = ref.read(leaderboardOrgFilterProvider);
    final picked = await showNfSheet<(String?,)>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Rank me within',
        children: [
          NfListCard(
            children: [
              for (final (id, name) in <(String?, String)>[
                (null, 'All my organizations'),
                ...orgs,
              ])
                NfRow(
                  title: name,
                  trailing: id == current
                      ? const Icon(
                          Icons.check_rounded,
                          color: KhidmahColors.violet,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop((id,)),
                ),
            ],
          ),
        ],
      ),
    );
    if (picked != null) {
      ref.read(leaderboardOrgFilterProvider.notifier).state = picked.$1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(leaderboardProvider);
    final memberships =
        ref.watch(organizationMembershipsProvider).valueOrNull ?? const [];
    final orgs = [for (final m in memberships) (m.id, m.name)];
    final orgId = ref.watch(leaderboardOrgFilterProvider);
    final orgLabel = orgId == null
        ? (orgs.length == 1 ? orgs.first.$2 : 'All orgs')
        : orgs.where((o) => o.$1 == orgId).firstOrNull?.$2 ?? 'Organization';
    final me = ref.watch(volunteerIdentityProvider).valueOrNull;

    bool isMe(Map<String, dynamic> row) {
      final id = row['volunteer_profile_id'] ?? row['id'];
      if (me?.volunteerProfileId != null && id == me!.volunteerProfileId) {
        return true;
      }
      final name = (row['full_name'] as String? ?? '').trim().toLowerCase();
      return name.isNotEmpty && name == me?.fullName.trim().toLowerCase();
    }

    final sorted = sortLeaderboard(board.valueOrNull ?? const []);
    final top = sorted.take(3).toList();
    final rest = sorted.skip(3).toList();
    final myIndex = sorted.indexWhere(isMe);
    String? gap;
    if (myIndex > 0) {
      final mine = (sorted[myIndex]['reward_points'] as num?) ?? 0;
      final above = sorted[myIndex - 1];
      final diff = ((above['reward_points'] as num?) ?? 0) - mine;
      if (diff > 0) {
        final who = (above['full_name'] as String? ?? 'the next volunteer')
            .split(' ')
            .first;
        gap =
            '${nfNumber(diff)} pts behind $who. One short shift closes the gap.';
      }
    } else if (myIndex == 0 && sorted.length > 1) {
      gap = 'You’re leading. MashaAllah, keep serving!';
    }

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: NfScrollChrome(
        controller: _scroll,
        dark: true,
        title: 'Leaderboard',
        onBack: _back,
        threshold: 160,
        child: RefreshIndicator(
          color: KhidmahColors.night,
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () async => ref.invalidate(leaderboardProvider),
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: nfScrollBottom(context)),
            children: [
              NfHero(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NfBackPill(label: 'Profile', onTap: _back, dark: true),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Leaderboard',
                            style: NfType.h1(color: Colors.white),
                          ),
                        ),
                        if (orgs.length > 1)
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => _pickOrg(orgs),
                            child: NfGlassPill(
                              label: orgLabel,
                              icon: Icons.expand_more_rounded,
                              height: 40,
                            ),
                          )
                        else if (orgs.length == 1)
                          NfGlassPill(label: orgLabel, height: 40),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ranked by all-time points',
                      style: NfType.meta(color: KhidmahColors.lavender),
                    ),
                    const SizedBox(height: 22),
                    if (top.isNotEmpty)
                      _Podium(top: top, isMe: isMe)
                    else
                      const SizedBox(height: 30),
                  ],
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: KhidmahColors.page,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: board.when(
                  loading: () => const NfLoading(),
                  error: (e, _) => NfEmpty(
                    icon: Icons.cloud_off_rounded,
                    title: 'Couldn’t load the leaderboard',
                    actionLabel: 'Try again',
                    onAction: () => ref.invalidate(leaderboardProvider),
                  ),
                  data: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sorted.isEmpty)
                        const NfEmpty(
                          icon: Icons.leaderboard_outlined,
                          title: 'No rankings yet',
                          message:
                              'Join an organization and serve a shift to '
                              'appear here.',
                        ),
                      if (rest.isNotEmpty)
                        NfListCard(
                          children: [
                            for (var i = 0; i < rest.length; i++)
                              _RankRow(
                                rank: i + 4,
                                row: rest[i],
                                me: isMe(rest[i]),
                              ),
                          ],
                        ),
                      if (gap != null) ...[
                        const SizedBox(height: 12),
                        NfNotice(
                          text: gap,
                          icon: Icons.trending_up_rounded,
                          tone: KhidmahTone.violet,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.top, required this.isMe});
  final List<Map<String, dynamic>> top;
  final bool Function(Map<String, dynamic>) isMe;

  @override
  Widget build(BuildContext context) {
    // Visual order: 2nd, 1st, 3rd.
    final order = [
      if (top.length > 1) (top[1], 2, 84.0),
      (top[0], 1, 110.0),
      if (top.length > 2) (top[2], 3, 66.0),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (row, place, h) in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                children: [
                  if (place == 1)
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: KhidmahColors.amber,
                      size: 22,
                    ),
                  NfAvatar(
                    name: row['full_name'] as String? ?? '?',
                    size: place == 1 ? 60 : 48,
                    tone: place == 1 ? KhidmahTone.amber : KhidmahTone.night,
                    ring: place == 1 ? Colors.white : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _short(row['full_name'] as String? ?? 'Volunteer') +
                        (isMe(row) ? ' (you)' : ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.rowTitle(
                      color: Colors.white,
                    ).copyWith(fontSize: 13.5),
                  ),
                  Text(
                    '${nfNumber((row['reward_points'] as num?) ?? 0)} pts',
                    style: NfType.label(
                      color: KhidmahColors.amber,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: h,
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      color: place == 1
                          ? KhidmahColors.amber
                          : Colors.white.withValues(alpha: .1),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                    ),
                    child: Text(
                      '$place',
                      style: NfType.title(
                        size: 20,
                        color: place == 1
                            ? KhidmahColors.onAmber
                            : Colors.white,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _short(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return parts.first;
  return '${parts.first} ${parts.last[0]}.';
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.rank, required this.row, required this.me});
  final int rank;
  final Map<String, dynamic> row;
  final bool me;

  @override
  Widget build(BuildContext context) {
    final name = row['full_name'] as String? ?? 'Volunteer';
    final fg = me ? KhidmahColors.onAmber : KhidmahColors.inkMuted;
    return Container(
      color: me ? KhidmahColors.amberSoft : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$rank',
              style: NfType.rowTitle(
                color: fg,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 13),
          NfAvatar(
            name: name,
            size: 38,
            tone: me ? KhidmahTone.amber : KhidmahTone.violet,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              me ? '$name (you)' : _short(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: NfType.body(
                size: 15,
                weight: me ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Text(
            nfNumber((row['reward_points'] as num?) ?? 0),
            style: NfType.rowTitle(color: fg).copyWith(fontSize: 14),
          ),
        ],
      ),
    );
  }
}
