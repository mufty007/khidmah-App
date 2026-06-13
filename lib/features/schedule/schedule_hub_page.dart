import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';
import 'package:khidmah/features/shared/widgets/khidmah_section_header.dart';
import 'package:khidmah/features/shared/widgets/khidmah_stat_card.dart';
import 'package:khidmah/features/shared/widgets/khidmah_tab_pills.dart';
import 'package:khidmah/features/schedule/schedule_grouping.dart';
import 'package:khidmah/features/schedule/widgets/schedule_day_timeline.dart';
import 'package:khidmah/features/schedule/widgets/schedule_filter_chips.dart';
import 'package:khidmah/features/schedule/widgets/schedule_page_header.dart';
import 'package:khidmah/features/schedule/widgets/schedule_section_card.dart';
import 'package:table_calendar/table_calendar.dart';

class ScheduleHubPage extends ConsumerStatefulWidget {
  const ScheduleHubPage({super.key});

  @override
  ConsumerState<ScheduleHubPage> createState() => _ScheduleHubPageState();
}

class _ScheduleHubPageState extends ConsumerState<ScheduleHubPage> {
  @override
  Widget build(BuildContext context) {
    final hubTab = ref.watch(scheduleHubTabProvider);

    if (hubTab == 0) {
      return ColoredBox(
        color: KhidmahColors.pageBackground,
        child: _ScheduleListView(
        onAvailabilityTap: () => context.push('/profile/availability'),
        onMenuSelected: (value) {
          final tab = switch (value) {
            'hours' => 1,
            'calendar' => 2,
            'events' => 3,
            _ => 0,
          };
          ref.read(scheduleHubTabProvider.notifier).state = tab;
        },
        ),
      );
    }

    final title = switch (hubTab) {
      1 => 'Hours',
      2 => 'Calendar',
      _ => 'Events',
    };

    return ColoredBox(
      color: KhidmahColors.pageBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 16, 0),
            child: ScheduleSubViewHeader(
              title: title,
              onBack: () => ref.read(scheduleHubTabProvider.notifier).state = 0,
            ),
          ),
          Expanded(
            child: switch (hubTab) {
              1 => const _HoursTab(),
              2 => const _CalendarTab(),
              _ => const _EventsTab(),
            },
          ),
        ],
      ),
    );
  }
}

void _showShiftDetail(
  BuildContext context,
  WidgetRef ref,
  UpcomingShift shift,
  String? volunteerProfileId,
) {
  final reasonCtrl = TextEditingController();
  final hoursCtrl = TextEditingController(
    text: shift.hoursLogged?.toString() ?? '',
  );
  final checkedIn = shift.checkedInAt != null;
  final canCheckOut = checkedIn && shift.hoursLogged == null;
  final isPastShift = shift.effectiveEnd.isBefore(DateTime.now());

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(ctx).bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(shift.opportunity.title, style: KhidmahTypography.display()),
          const SizedBox(height: 8),
          Text(
            DateFormat('EEE, MMM d · h:mm a').format(shift.effectiveStart),
            style: KhidmahTypography.subtitle(),
          ),
          if (shift.opportunity.location != null) ...[
            const SizedBox(height: 8),
            Text(shift.opportunity.location!, style: KhidmahTypography.body()),
          ],
          if (checkedIn) ...[
            const SizedBox(height: 8),
            Text(
              'Checked in ${DateFormat('h:mm a').format(shift.checkedInAt!)}',
              style: KhidmahTypography.label(color: KhidmahColors.emerald),
            ),
          ],
          const SizedBox(height: 16),
          if (isPastShift)
            Text(
              'This shift has ended. Check-in and check-out are closed.',
              style: KhidmahTypography.body(color: KhidmahColors.muted),
            ),
          if (!checkedIn && !isPastShift)
            FilledButton.icon(
              onPressed: () async {
                await ref.read(shiftsRepositoryProvider).checkIn(shift.id);
                ref.invalidate(shiftsProvider);
                ref.invalidate(hoursProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.login, size: 18),
              label: const Text('Check in'),
            ),
          if (canCheckOut && !isPastShift) ...[
            TextField(
              controller: hoursCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Hours worked',
                hintText: 'e.g. 2.5',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                final hours = double.tryParse(hoursCtrl.text.trim());
                if (hours == null || hours <= 0) return;
                await ref
                    .read(shiftsRepositoryProvider)
                    .checkOut(shift.id, hours);
                ref.invalidate(shiftsProvider);
                ref.invalidate(hoursProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Check out'),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Reason (optional for cancel)',
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: volunteerProfileId == null
                ? null
                : () async {
                    await ref.read(shiftsRepositoryProvider).requestLeave(
                          signupId: shift.id,
                          volunteerProfileId: volunteerProfileId,
                          reason: reasonCtrl.text.trim().isEmpty
                              ? 'Volunteer requested cancellation'
                              : reasonCtrl.text.trim(),
                        );
                    ref.invalidate(shiftsProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
            child: const Text('Request to cancel shift'),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}

class _ScheduleListView extends ConsumerWidget {
  const _ScheduleListView({
    required this.onAvailabilityTap,
    required this.onMenuSelected,
  });

  final VoidCallback onAvailabilityTap;
  final ValueChanged<String> onMenuSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shifts = ref.watch(shiftsProvider);
    final filter = ref.watch(scheduleShiftFilterProvider);
    final identity = ref.watch(volunteerIdentityProvider);

    return shifts.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (all) {
        final groups = groupScheduleShifts(all);
        final showThisWeek = filter == 0 || filter == 1;
        final showUpcoming = filter == 0 || filter == 2;
        final showPast = filter == 0 || filter == 3;

        final visibleThisWeek =
            showThisWeek ? groups.thisWeek : <UpcomingShift>[];
        final visibleUpcoming =
            showUpcoming ? groups.upcoming : <UpcomingShift>[];
        final visiblePast = showPast ? groups.past : <UpcomingShift>[];
        final allEmpty = visibleThisWeek.isEmpty &&
            visibleUpcoming.isEmpty &&
            visiblePast.isEmpty;

        void onShiftTap(UpcomingShift shift) => _showShiftDetail(
              context,
              ref,
              shift,
              identity.value?.volunteerProfileId,
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SchedulePageHeader(
                onAvailabilityTap: onAvailabilityTap,
                onMenuSelected: onMenuSelected,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: ScheduleFilterChips(
                selectedIndex: filter,
                onSelected: (i) =>
                    ref.read(scheduleShiftFilterProvider.notifier).state = i,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: KhidmahColors.primary,
                onRefresh: () async => ref.invalidate(shiftsProvider),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    if (allEmpty)
                      KhidmahEmptyState(
                        icon: Icons.calendar_month_outlined,
                        title: filter == 0
                            ? 'Nothing on your schedule'
                            : 'No shifts found',
                        subtitle:
                            'Visit Find Opportunities to sign up for shifts.',
                        actionLabel: 'Find shifts',
                        onAction: () => context.go('/discover'),
                      )
                    else ...[
                      if (showThisWeek)
                        ScheduleSectionCard(
                          title: 'This week',
                          shifts: visibleThisWeek,
                          isPast: false,
                          onShiftTap: onShiftTap,
                        ),
                      if (showUpcoming)
                        ScheduleSectionCard(
                          title: 'Upcoming',
                          shifts: visibleUpcoming,
                          isPast: false,
                          onShiftTap: onShiftTap,
                        ),
                      if (showPast)
                        ScheduleSectionCard(
                          title: 'Past',
                          shifts: visiblePast,
                          isPast: true,
                          onShiftTap: onShiftTap,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HoursTab extends ConsumerStatefulWidget {
  const _HoursTab();

  @override
  ConsumerState<_HoursTab> createState() => _HoursTabState();
}

class _HoursTabState extends ConsumerState<_HoursTab> {
  int _period = 0;

  List<Map<String, dynamic>> _filterRows(List<Map<String, dynamic>> rows) {
    if (_period == 0) return rows;
    final now = DateTime.now();
    final cutoff = _period == 1
        ? DateTime(now.year, now.month)
        : startOfWeekSunday(now);
    return rows.where((r) {
      final raw = r['occurrence_start_time'] as String?;
      if (raw == null) return true;
      return !DateTime.parse(raw).isBefore(cutoff);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final hours = ref.watch(hoursProvider);
    final totalHours = ref.watch(volunteerIdentityProvider).value?.totalHours ?? 0;

    return hours.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (rows) {
        final filtered = _filterRows(rows);
        final approved =
            filtered.where((r) => r['hours_status'] == 'approved').length;
        final totalLogged = filtered.fold<double>(
          0,
          (s, r) => s + ((r['hours_logged'] as num?)?.toDouble() ?? 0),
        );
        final avg =
            filtered.isEmpty ? 0.0 : totalLogged / filtered.length;

        if (rows.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              KhidmahSectionHeader(
                title: 'Hours History',
                subtitle:
                    'Track your volunteer hours and impact • Updates in real-time.',
              ),
              SizedBox(height: 24),
              KhidmahEmptyState(
                icon: Icons.schedule,
                title: 'No hours logged yet',
                subtitle: 'Completed shifts with check-in will appear here.',
              ),
            ],
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(hoursProvider);
            ref.invalidate(volunteerIdentityProvider);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const KhidmahSectionHeader(
                title: 'Hours History',
                subtitle:
                    'Track your volunteer hours and impact • Updates in real-time.',
              ),
              const SizedBox(height: 12),
              KhidmahTabPills(
                tabs: const ['All', 'This month', 'This week'],
                selectedIndex: _period,
                onSelected: (i) => setState(() => _period = i),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.go('/profile/growth?tab=certificates'),
                icon: const Icon(Icons.workspace_premium_outlined, size: 18),
                label: const Text('Request certificate'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  KhidmahStatCard(
                    icon: Icons.schedule,
                    value: '${totalHours.toStringAsFixed(1)}h',
                    label: 'HOURS',
                    iconColor: KhidmahColors.primary,
                    valueColor: KhidmahColors.primary,
                    backgroundColor:
                        KhidmahColors.primary.withValues(alpha: 0.1),
                  ),
                  const SizedBox(width: 8),
                  KhidmahStatCard(
                    icon: Icons.calendar_month_outlined,
                    value: '$approved',
                    label: 'SHIFTS',
                    iconColor: KhidmahColors.emeraldLight,
                    valueColor: KhidmahColors.emerald,
                    backgroundColor:
                        KhidmahColors.emerald.withValues(alpha: 0.1),
                  ),
                  const SizedBox(width: 8),
                  KhidmahStatCard(
                    icon: Icons.trending_up,
                    value: '${avg.toStringAsFixed(1)}h',
                    label: 'AVG/SHIFT',
                    iconColor: KhidmahColors.amber,
                    valueColor: KhidmahColors.amber,
                    backgroundColor: KhidmahColors.amber.withValues(alpha: 0.12),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Shift History',
                style: KhidmahTypography.title(),
              ),
              Text(
                '${filtered.length} shifts in selected period',
                style: KhidmahTypography.subtitle(),
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const KhidmahEmptyState(
                  icon: Icons.filter_list,
                  title: 'No shifts in this period',
                  subtitle: 'Try a different date filter.',
                )
              else
              ...filtered.map((r) {
                final opp = r['opportunity'] as Map<String, dynamic>?;
                final orgs = opp?['organizations'] as Map<String, dynamic>?;
                final title = opp?['title'] as String? ?? 'Shift';
                final status = r['hours_status'] as String? ?? 'pending';
                final logged = (r['hours_logged'] as num?)?.toDouble() ?? 0;
                final startRaw = r['occurrence_start_time'] as String?;
                final date = startRaw != null
                    ? DateFormat('MMM d, y').format(DateTime.parse(startRaw))
                    : '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KhidmahTypography.title(),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: KhidmahColors.scaffold,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${logged.toStringAsFixed(2)}h',
                                style: KhidmahTypography.label(
                                  color: KhidmahColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.business_outlined,
                                size: 14, color: KhidmahColors.muted),
                            const SizedBox(width: 4),
                            Text(
                              orgs?['name'] as String? ?? 'Organization',
                              style: KhidmahTypography.body(
                                color: KhidmahColors.muted,
                              ),
                            ),
                          ],
                        ),
                        if (date.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(date, style: KhidmahTypography.body()),
                        ],
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: status == 'approved'
                                  ? KhidmahColors.emerald.withValues(alpha: 0.12)
                                  : KhidmahColors.amber.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  status == 'approved'
                                      ? Icons.check_circle_outline
                                      : Icons.pending_outlined,
                                  size: 14,
                                  color: status == 'approved'
                                      ? KhidmahColors.emerald
                                      : KhidmahColors.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  status == 'approved' ? 'Approved' : status,
                                  style: KhidmahTypography.chip(
                                    color: status == 'approved'
                                        ? KhidmahColors.emerald
                                        : KhidmahColors.amber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _CalendarTab extends ConsumerStatefulWidget {
  const _CalendarTab();

  @override
  ConsumerState<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<_CalendarTab> {
  DateTime _focused = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(_focused.year, _focused.month);
    final monthEnd = DateTime(_focused.year, _focused.month + 1, 0, 23, 59, 59);
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: ref
          .read(shiftsRepositoryProvider)
          .fetchCalendarOpportunities(monthStart, monthEnd),
      builder: (context, opps) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const KhidmahSectionHeader(
          title: 'Calendar',
          subtitle: 'Published opportunities this month.',
        ),
        const SizedBox(height: 12),
        Card(
          child: TableCalendar(
            firstDay: DateTime.utc(2020),
            lastDay: DateTime.utc(2030),
            focusedDay: _focused,
            onPageChanged: (d) => setState(() => _focused = d),
            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(
                color: KhidmahColors.gold,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: KhidmahColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (opps.connectionState == ConnectionState.waiting)
          const Center(child: CircularProgressIndicator())
        else if (opps.hasError)
          Text('${opps.error}')
        else if ((opps.data ?? []).isEmpty)
          Text(
            'No opportunities this month',
            style: KhidmahTypography.subtitle(),
          )
        else
          Column(
            children: opps.data!.map((o) {
              final start = DateTime.parse(o['start_time'] as String);
              return Card(
                child: ListTile(
                  title: Text(o['title'] as String? ?? 'Opportunity'),
                  subtitle: Text(DateFormat('MMM d · h:mm a').format(start)),
                  onTap: () => context.push('/discover/${o['id']}'),
                ),
              );
            }).toList(),
          ),
      ],
    );
      },
    );
  }
}

class _EventsTab extends ConsumerWidget {
  const _EventsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    return events.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) {
        if (list.isEmpty) {
          return const KhidmahEmptyState(
            icon: Icons.event,
            title: 'No upcoming events',
            subtitle: 'Events from your organizations will appear here.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final e = list[i];
            return Card(
              child: ListTile(
                title: Text(e['title'] as String? ?? 'Event'),
                subtitle: Text(
                  DateFormat('EEE, MMM d · h:mm a').format(
                    DateTime.parse(e['start_time'] as String),
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            );
          },
        );
      },
    );
  }
}

