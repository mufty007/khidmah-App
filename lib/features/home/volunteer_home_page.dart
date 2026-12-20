import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/hijri_date.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/core/utils/shift_status.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

class VolunteerHomePage extends ConsumerWidget {
  const VolunteerHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _HomeScaffold();
  }
}

class _HomeScaffold extends ConsumerStatefulWidget {
  const _HomeScaffold();

  @override
  ConsumerState<_HomeScaffold> createState() => _HomeScaffoldState();
}

class _HomeScaffoldState extends ConsumerState<_HomeScaffold> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(dashboardProvider);
    final header = ref.watch(headerProfileProvider).valueOrNull;
    final bell = ref.watch(nonMessageNotificationsUnreadProvider);

    Future<void> refresh() async {
      ref.invalidate(discoverProvider);
      ref.invalidate(onboardingSnapshotProvider);
      await ref.read(dashboardProvider.notifier).refresh();
    }

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: dashboard.when(
        loading: () => const NfLoading(),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: NfError(onRetry: () => ref.invalidate(dashboardProvider)),
          ),
        ),
        data: (data) => NfScrollChrome(
          controller: _scroll,
          dark: true,
          title: 'Home',
          threshold: 120,
          child: RefreshIndicator(
            color: KhidmahColors.night,
            edgeOffset: MediaQuery.paddingOf(context).top,
            onRefresh: refresh,
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: nfScrollBottom(context)),
              children: [
                _Hero(
                  data: data,
                  initial: header?['initial'] ?? 'U',
                  avatarUrl: header?['avatar_url'],
                  bellCount: bell,
                ),
                NfSheetTop(child: _Body(data: data)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.data,
    required this.initial,
    required this.avatarUrl,
    required this.bellCount,
  });
  final DashboardData data;
  final String initial;
  final String? avatarUrl;
  final int bellCount;

  @override
  Widget build(BuildContext context) {
    final points = data.rewardPoints;
    final level = volunteerLevel(points);
    final first = data.userName.trim().split(RegExp(r'\s+')).first;
    final hours = data.stats.totalHours;

    return NfHero(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NfGlassPill(
                icon: Icons.nightlight_round,
                label: formatHomeHijriDate(DateTime.now()),
                color: KhidmahColors.lavender,
                height: 36,
              ),
              const Spacer(),
              NfCircleButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Notifications',
                dark: true,
                badge: bellCount,
                onTap: () => context.push('/home/notifications'),
              ),
              const SizedBox(width: 10),
              Semantics(
                button: true,
                label: 'Profile',
                child: GestureDetector(
                  onTap: () => context.go('/profile'),
                  child: NfAvatar(
                    name: initial,
                    imageUrl: avatarUrl,
                    tone: KhidmahTone.amber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            first.isEmpty
                ? 'Salaam — you’ve earned'
                : 'Salaam, $first — you’ve earned',
            style: NfType.body(color: KhidmahColors.lavender, size: 16),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                nfNumber(points),
                style: GoogleFonts.outfit(
                  fontSize: 60,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2.1,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'points',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${hours.toStringAsFixed(hours == hours.roundToDouble() ? 0 : 1)} hours served · '
            '${data.stats.completedShifts} shifts · $kPointsPerHour pts per hour',
            style: NfType.meta(size: 14, color: KhidmahColors.lavender),
          ),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Grows with the label at large text sizes instead of
                // clipping "WEEK STREAK".
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 112),
                  child: NfHeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              size: 18,
                              color: KhidmahColors.amber,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${data.currentStreak}',
                              style: NfType.number(
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'WEEK STREAK',
                          maxLines: 1,
                          softWrap: false,
                          style: NfType.overline(
                            color: KhidmahColors.lavender,
                            size: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NfHeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NEXT · LEVEL ${level + 1} ${volunteerLevelName(level + 1).toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NfType.overline(
                            color: KhidmahColors.lavender,
                            size: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${nfNumber(pointsToNextLevel(points))} pts away',
                          style: NfType.title(color: Colors.white, size: 15),
                        ),
                        const SizedBox(height: 8),
                        NfProgressBar(
                          value: levelProgress(points),
                          track: Colors.black.withValues(alpha: .35),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NfButton(
                  label: 'Check in',
                  icon: Icons.qr_code_rounded,
                  height: 52,
                  onPressed: () => context.push('/share/qr'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NfButton(
                  label: 'Find shifts',
                  icon: Icons.search_rounded,
                  height: 52,
                  style: NfButtonStyle.ghostDark,
                  onPressed: () => context.go('/discover'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final upcoming =
        data.upcomingShifts.where((s) => s.effectiveEnd.isAfter(now)).toList()
          ..sort((a, b) => a.effectiveStart.compareTo(b.effectiveStart));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final callout = data.staffingCallout;
    final picks =
        ref
            .watch(discoverProvider)
            .valueOrNull
            ?.items
            .where((o) => !o.isSignedUp && !o.isPast && !o.isFull)
            .take(6)
            .toList() ??
        const <OpportunityItem>[];

    final pending =
        ref.watch(onboardingSnapshotProvider).valueOrNull?.pendingActionCount ??
        0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pending > 0) ...[
            const SizedBox(height: 8),
            NfCard(
              onTap: () => context.push('/profile/onboarding'),
              color: KhidmahColors.amberSoft,
              shadow: false,
              borderColor: KhidmahColors.amber.withValues(alpha: .45),
              child: Row(
                children: [
                  const NfIconTile(
                    icon: Icons.assignment_late_outlined,
                    tone: KhidmahTone.amber,
                    size: 44,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pending == 1
                              ? '1 item needs you'
                              : '$pending items need you',
                          style: NfType.title(size: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Sign waivers, finish training or complete onboarding.',
                          style: NfType.meta(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KhidmahColors.inkMuted,
                  ),
                ],
              ),
            ),
          ],
          NfSectionHeader(
            title: 'Up next',
            actionLabel: 'Schedule',
            onAction: () => context.go('/schedule'),
          ),
          if (next == null)
            NfEmpty(
              icon: Icons.event_available_outlined,
              title: 'No shifts booked yet',
              message:
                  'Find a shift that fits your week and it will show up here.',
              actionLabel: 'Find shifts',
              onAction: () => context.go('/discover'),
            )
          else
            _UpNextCard(shift: next),
          if (callout != null) ...[
            const SizedBox(height: 10),
            NfCard(
              dashed: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () =>
                  context.push('/shift/${callout.opportunityId}?from=Home'),
              child: Row(
                children: [
                  const NfIconTile(
                    icon: Icons.campaign_outlined,
                    tone: KhidmahTone.amber,
                    size: 44,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${callout.title} needs ${callout.spotsRemaining} more',
                          style: NfType.title(size: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            DateFormat(
                              'EEE h a',
                            ).format(callout.startTime.toLocal()),
                            if ((callout.location ?? '').isNotEmpty)
                              callout.location!,
                          ].join(' · '),
                          style: NfType.meta(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KhidmahColors.inkMuted,
                  ),
                ],
              ),
            ),
          ],
          if (picks.isNotEmpty) ...[
            NfSectionHeader(
              title: 'Picked for you',
              actionLabel: 'See all',
              onAction: () => context.go('/discover'),
            ),
            SizedBox(
              height: 142,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: picks.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => SizedBox(
                  width: 236,
                  child: _PickCard(item: picks[i], index: i),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({required this.shift});
  final UpcomingShift shift;

  @override
  Widget build(BuildContext context) {
    final start = shift.effectiveStart.toLocal();
    final end = shift.effectiveEnd.toLocal();
    final status = getShiftStatus(shift);
    final pts = computePointsFromDuration(start, end);
    final loc = shift.opportunity.location;
    final soon = start.difference(DateTime.now());

    return NfCard(
      padding: EdgeInsets.zero,
      onTap: () => showMyShiftSheet(context, shift),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                NfDateBlock(date: start),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shift.opportunity.title,
                        style: NfType.title(size: 16.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          '${DateFormat('h:mm').format(start)} – ${DateFormat('h:mm a').format(end)}',
                          if ((loc ?? '').isNotEmpty) loc!,
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: NfType.meta(),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          NfTag(
                            label: status.label,
                            tone: _toneForStatus(status.label),
                          ),
                          NfPointsPill(points: pts),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: KhidmahColors.inkMuted,
                ),
              ],
            ),
          ),
          if (!soon.isNegative && soon.inHours < 48)
            Container(
              width: double.infinity,
              color: KhidmahColors.amberSoft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 17,
                    color: KhidmahColors.onAmber,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatStartsInLabel(shift.effectiveStart),
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: KhidmahColors.onAmber,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

KhidmahTone _toneForStatus(String label) {
  final l = label.toLowerCase();
  if (l.contains('confirm') ||
      l.contains('complete') ||
      l.contains('checked')) {
    return KhidmahTone.green;
  }
  if (l.contains('pending') || l.contains('wait')) return KhidmahTone.amber;
  if (l.contains('cancel') || l.contains('miss')) return KhidmahTone.rose;
  return KhidmahTone.violet;
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.item, required this.index});
  final OpportunityItem item;
  final int index;

  static const _tones = [
    KhidmahTone.blue,
    KhidmahTone.green,
    KhidmahTone.violet,
    KhidmahTone.rose,
  ];

  @override
  Widget build(BuildContext context) {
    final start = item.startTime.toLocal();
    return NfCard(
      onTap: () => context.push('/shift/${item.id}?from=Home'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NfIconTile(
                icon: Icons.volunteer_activism_outlined,
                tone: _tones[index % _tones.length],
              ),
              const Spacer(),
              NfPointsPill(points: computeOpportunityPoints(item)),
            ],
          ),
          const Spacer(),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NfType.title(size: 15.5),
          ),
          const SizedBox(height: 2),
          Text(
            [
              DateFormat('EEE h a').format(start),
              item.departmentName ?? item.organizationName,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NfType.meta(),
          ),
        ],
      ),
    );
  }
}
