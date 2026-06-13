import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/shared/widgets/shift_card_widget.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Sunday-based start of week (matches web WeeklySchedule).
DateTime startOfWeekSunday(DateTime d) {
  return dateOnly(d.subtract(Duration(days: d.weekday % 7)));
}

List<DateTime> weekDaysFromSunday(DateTime weekStartSunday) {
  return List.generate(
    7,
    (i) => weekStartSunday.add(Duration(days: i)),
  );
}

Map<DateTime, List<UpcomingShift>> groupShiftsByDay(List<UpcomingShift> shifts) {
  final map = <DateTime, List<UpcomingShift>>{};
  for (final s in shifts) {
    final day = dateOnly(s.effectiveStart);
    map.putIfAbsent(day, () => []).add(s);
  }
  for (final list in map.values) {
    list.sort((a, b) => a.effectiveStart.compareTo(b.effectiveStart));
  }
  return map;
}

class ScheduleDayTimeline extends StatelessWidget {
  const ScheduleDayTimeline({
    super.key,
    required this.shiftsByDay,
    required this.weekDays,
    required this.volunteerProfileId,
    this.onQrTap,
    this.onShiftTap,
    this.showAllDays = true,
  });

  final Map<DateTime, List<UpcomingShift>> shiftsByDay;
  final List<DateTime>? weekDays;
  final String? volunteerProfileId;
  final VoidCallback? onQrTap;
  final ValueChanged<UpcomingShift>? onShiftTap;
  final bool showAllDays;

  @override
  Widget build(BuildContext context) {
    final days = weekDays ??
        (shiftsByDay.keys.toList()..sort((a, b) => a.compareTo(b)));

    if (days.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: days.map((day) {
        final shifts = shiftsByDay[day] ?? [];
        if (!showAllDays && shifts.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                children: [
                  Text(
                    DateFormat('EEEE, MMM d').format(day),
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: KhidmahColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    shifts.isEmpty
                        ? 'No shifts'
                        : '${shifts.length} shift${shifts.length == 1 ? '' : 's'}',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: KhidmahColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (shifts.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Nothing scheduled',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: KhidmahColors.muted,
                  ),
                ),
              )
            else
              ...shifts.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ShiftCardWidget(
                    shift: s,
                    volunteerProfileId: volunteerProfileId,
                    onTap: onShiftTap != null ? () => onShiftTap!(s) : null,
                    onQrTap: onQrTap,
                  ),
                ),
              ),
          ],
        );
      }).toList(),
    );
  }
}
