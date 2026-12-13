import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/schedule/widgets/schedule_day_timeline.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// "My Schedule": week strip, booking stats, this week / coming up lists,
/// a streak nudge and links to past shifts and community events.
class ScheduleHubPage extends ConsumerStatefulWidget {
  const ScheduleHubPage({super.key});

  @override
  ConsumerState<ScheduleHubPage> createState() => _ScheduleHubPageState();
}

class _ScheduleHubPageState extends ConsumerState<ScheduleHubPage> {
  late DateTime _weekStart = startOfWeekSunday(DateTime.now());
  DateTime? _selectedDay;
  bool _showAllUpcoming = false;

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 7));

  bool get _isCurrentWeek => _weekStart == startOfWeekSunday(DateTime.now());

  void _moveWeek(int delta) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * delta));
      _selectedDay = null;
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(shiftsProvider);
    ref.invalidate(eventsProvider);
    await ref.read(dashboardProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final shiftsAsync = ref.watch(shiftsProvider);
    final dashboard = ref.watch(dashboardProvider).valueOrNull;
    final events = ref.watch(eventsProvider).valueOrNull ?? const [];

    final availability = _AvailabilityPill(
      onTap: () => context.push('/schedule/availability'),
    );

    return NfPage(
      title: 'My Schedule',
      titleTrailing: availability,
      inShell: true,
      onRefresh: _refresh,
      children: shiftsAsync.when(
        loading: () => const [SizedBox(height: 120), NfLoading()],
        error: (e, _) => [
          const SizedBox(height: 40),
          NfEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn’t load your schedule',
            message: 'Check your connection and try again.',
            actionLabel: 'Try again',
            onAction: () => ref.invalidate(shiftsProvider),
          ),
        ],
        data: (all) => _content(context, all, dashboard, events.length),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    List<UpcomingShift> all,
    DashboardData? dashboard,
    int eventCount,
  ) {
    final now = DateTime.now();
    final active = all.where((s) => s.status != 'cancelled').toList()
      ..sort((a, b) => a.effectiveStart.compareTo(b.effectiveStart));
    final upcoming = active
        .where((s) => s.effectiveEnd.isAfter(now) && s.status != 'completed')
        .toList();
    final completedCount = active
        .where((s) => s.status == 'completed' || (s.hoursLogged ?? 0) > 0)
        .length;

    final weekShifts = active
        .where(
          (s) =>
              !s.effectiveStart.isBefore(_weekStart) &&
              s.effectiveStart.isBefore(_weekEnd),
        )
        .toList();
    final daysWithShifts = {
      for (final s in weekShifts) dateOnly(s.effectiveStart),
    };
    final shownWeek = _selectedDay == null
        ? weekShifts
        : weekShifts
              .where((s) => dateOnly(s.effectiveStart) == _selectedDay)
              .toList();
    final later = upcoming
        .where((s) => !s.effectiveStart.isBefore(_weekEnd))
        .toList();

    final bookedHours = upcoming.fold<double>(
      0,
      (sum, s) => sum + shiftDurationHours(s),
    );
    final pointsAhead = upcoming.fold<int>(
      0,
      (sum, s) => sum + estimateShiftPoints(s),
    );

    final weekTitle = _selectedDay != null
        ? DateFormat('EEE, d MMMM').format(_selectedDay!)
        : _isCurrentWeek
        ? 'This week'
        : 'Week of ${DateFormat('d MMM').format(_weekStart)}';

    final visibleLater = _showAllUpcoming ? later : later.take(6).toList();

    return [
      const SizedBox(height: 16),
      _WeekStrip(
        weekStart: _weekStart,
        selected: _selectedDay,
        daysWithShifts: daysWithShifts,
        onPrev: () => _moveWeek(-1),
        onNext: () => _moveWeek(1),
        onDay: (d) =>
            setState(() => _selectedDay = _selectedDay == d ? null : d),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _StatBox(
              value: '${upcoming.length}',
              label: upcoming.length == 1 ? 'shift booked' : 'shifts booked',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatBox(
              value: '${_hours(bookedHours)}h',
              label: 'time to serve',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatBox(
              value: '+${nfNumber(pointsAhead)}',
              label: 'pts ahead',
            ),
          ),
        ],
      ),
      NfSectionHeader(
        title: weekTitle,
        padding: const EdgeInsets.only(top: 22, bottom: 12),
        actionLabel: _selectedDay != null ? 'Whole week' : null,
        onAction: _selectedDay != null
            ? () => setState(() => _selectedDay = null)
            : null,
      ),
      if (shownWeek.isEmpty)
        _EmptyWeek(
          message: _selectedDay != null
              ? 'Nothing booked on this day.'
              : _weekEnd.isBefore(now)
              ? 'You didn’t serve this week.'
              : 'Nothing booked this week yet.',
          showFind: !_weekEnd.isBefore(now),
        )
      else
        NfListCard(
          children: [
            for (final s in shownWeek)
              _ShiftRow(shift: s, onTap: () => showMyShiftSheet(context, s)),
          ],
        ),
      if (later.isNotEmpty) ...[
        NfSectionHeader(
          title: 'Coming up',
          padding: const EdgeInsets.only(top: 20, bottom: 12),
          actionLabel: later.length > 6
              ? (_showAllUpcoming ? 'Show less' : 'All ${later.length}')
              : null,
          onAction: later.length > 6
              ? () => setState(() => _showAllUpcoming = !_showAllUpcoming)
              : null,
        ),
        NfListCard(
          children: [
            for (final s in visibleLater)
              _ShiftRow(shift: s, onTap: () => showMyShiftSheet(context, s)),
          ],
        ),
      ],
      const SizedBox(height: 16),
      _StreakNudge(
        upcoming: upcoming,
        streak: dashboard?.currentStreak ?? 0,
        points: dashboard?.rewardPoints ?? 0,
      ),
      const SizedBox(height: 12),
      _LinkTile(
        icon: Icons.history_rounded,
        label: completedCount == 1
            ? 'Past shifts · 1 completed'
            : 'Past shifts · $completedCount completed',
        onTap: () => context.push('/schedule/past'),
      ),
      if (eventCount > 0) ...[
        const SizedBox(height: 10),
        _LinkTile(
          icon: Icons.celebration_outlined,
          label: eventCount == 1
              ? 'Community events · 1 upcoming'
              : 'Community events · $eventCount upcoming',
          onTap: () => context.push('/schedule/events'),
        ),
      ],
    ];
  }

  static String _hours(double h) {
    final r = (h * 10).round() / 10;
    return r == r.roundToDouble() ? '${r.toInt()}' : '$r';
  }
}

// ════════════════════════════════════════════════════════════════════════
// Pieces
// ════════════════════════════════════════════════════════════════════════

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(side: BorderSide(color: KhidmahColors.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.event_available_rounded,
                  size: 17,
                  color: KhidmahColors.violet,
                ),
                const SizedBox(width: 6),
                Text(
                  'Availability',
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.violet,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.weekStart,
    required this.selected,
    required this.daysWithShifts,
    required this.onPrev,
    required this.onNext,
    required this.onDay,
  });

  final DateTime weekStart;
  final DateTime? selected;
  final Set<DateTime> daysWithShifts;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onDay;

  static const _letters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  String get _label {
    final end = weekStart.add(const Duration(days: 6));
    if (end.month == weekStart.month) {
      return DateFormat('MMMM y').format(weekStart);
    }
    if (end.year == weekStart.year) {
      return '${DateFormat('MMM').format(weekStart)} – '
          '${DateFormat('MMM y').format(end)}';
    }
    return '${DateFormat('MMM y').format(weekStart)} – '
        '${DateFormat('MMM y').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final today = dateOnly(DateTime.now());
    final days = weekDaysFromSunday(weekStart);

    return NfCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _label,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.ink,
                  ),
                ),
              ),
              _ArrowButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous week',
                onTap: onPrev,
              ),
              const SizedBox(width: 6),
              _ArrowButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next week',
                onTap: onNext,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _DayCell(
                    letter: _letters[i],
                    date: days[i],
                    isToday: days[i] == today,
                    isSelected: selected == days[i],
                    hasShift: daysWithShifts.contains(days[i]),
                    onTap: () => onDay(days[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: KhidmahColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: KhidmahColors.ink),
          ),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.letter,
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.hasShift,
    required this.onTap,
  });

  final String letter;
  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool hasShift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final Border? border;
    if (isToday) {
      bg = KhidmahColors.night;
      fg = Colors.white;
      border = isSelected
          ? Border.all(color: KhidmahColors.amber, width: 2)
          : null;
    } else if (isSelected) {
      bg = KhidmahColors.violetSoft;
      fg = KhidmahColors.violet;
      border = Border.all(color: KhidmahColors.violet, width: 1.5);
    } else {
      bg = Colors.transparent;
      fg = KhidmahColors.ink;
      border = null;
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: DateFormat('EEEE d MMMM').format(date),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Text(
                letter,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KhidmahColors.inkMuted,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: border,
                ),
                child: Text(
                  '${date.day}',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasShift ? KhidmahColors.amber : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KhidmahColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: KhidmahColors.ink,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KhidmahColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// One booked shift: date block, title, time · place, status tag.
class _ShiftRow extends StatelessWidget {
  const _ShiftRow({required this.shift, required this.onTap});
  final UpcomingShift shift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final start = shift.effectiveStart;
    final end = shift.effectiveEnd;
    final place = shift.opportunity.location;
    final when = formatShiftTimeRange(start, end);
    final (label, tone) = shiftStatusTag(shift);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 13, 14, 13),
        child: Row(
          children: [
            NfDateBlock(date: start),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shift.opportunity.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place == null || place.isEmpty ? when : '$when · $place',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: KhidmahColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  NfTag(label: label, tone: tone),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: KhidmahColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWeek extends StatelessWidget {
  const _EmptyWeek({required this.message, required this.showFind});
  final String message;
  final bool showFind;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      dashed: true,
      color: Colors.transparent,
      shadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Row(
        children: [
          const NfIconTile(icon: Icons.event_busy_rounded, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: NfType.meta(size: 14))),
          if (showFind)
            NfLink(label: 'Find a shift', onTap: () => context.go('/discover')),
        ],
      ),
    );
  }
}

/// Dark "streak at stake" card nudging the next booking.
class _StreakNudge extends StatelessWidget {
  const _StreakNudge({
    required this.upcoming,
    required this.streak,
    required this.points,
  });

  final List<UpcomingShift> upcoming;
  final int streak;
  final num points;

  static String _ordinal(int d) {
    if (d >= 11 && d <= 13) return '${d}th';
    return switch (d % 10) {
      1 => '${d}st',
      2 => '${d}nd',
      3 => '${d}rd',
      _ => '${d}th',
    };
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final last = upcoming.isEmpty ? null : upcoming.last.effectiveStart;
    // Only nudge when the calendar runs dry within the next two weeks.
    if (last != null && last.isAfter(now.add(const Duration(days: 14)))) {
      return const SizedBox.shrink();
    }

    final nextLevel = (volunteerLevel(points) + 1).clamp(2, 10);
    final title = last == null
        ? 'Nothing booked yet'
        : 'Nothing booked after the ${_ordinal(last.day)}';
    final body = streak > 0
        ? 'One more shift keeps your $streak-week run alive — and earns '
              'points toward Level $nextLevel.'
        : 'Book a shift this week to start a streak and earn points '
              'toward Level $nextLevel.';

    return NfDarkCard(
      padding: const EdgeInsets.all(18),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: KhidmahColors.amber,
              ),
              const SizedBox(width: 7),
              Text(
                streak > 0 ? 'STREAK AT STAKE' : 'START A STREAK',
                style: NfType.overline(color: KhidmahColors.amber),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: NfType.title(color: Colors.white, size: 17)),
          const SizedBox(height: 4),
          Text(
            body,
            style: NfType.body(color: KhidmahColors.lavender, size: 13.5),
          ),
          const SizedBox(height: 14),
          NfButton(
            label: 'Keep it going',
            icon: Icons.arrow_forward_rounded,
            height: 44,
            fontSize: 14.5,
            expand: false,
            onPressed: () => context.go('/discover'),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: KhidmahColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 20, color: KhidmahColors.violet),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.ink,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: KhidmahColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
