import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/schedule/widgets/schedule_day_timeline.dart';

class ScheduleGroups {
  const ScheduleGroups({
    required this.thisWeek,
    required this.upcoming,
    required this.past,
  });

  final List<UpcomingShift> thisWeek;
  final List<UpcomingShift> upcoming;
  final List<UpcomingShift> past;
}

ScheduleGroups groupScheduleShifts(List<UpcomingShift> all) {
  final now = DateTime.now();
  final weekStart = startOfWeekSunday(now);
  final weekEnd = weekStart.add(const Duration(days: 7));

  final thisWeek = <UpcomingShift>[];
  final upcoming = <UpcomingShift>[];
  final past = <UpcomingShift>[];

  for (final s in all) {
    if (s.effectiveEnd.isBefore(now) || s.status == 'completed') {
      past.add(s);
      continue;
    }

    final start = s.effectiveStart;
    if (!start.isBefore(weekStart) && start.isBefore(weekEnd)) {
      thisWeek.add(s);
    } else if (!start.isBefore(weekEnd)) {
      upcoming.add(s);
    } else {
      past.add(s);
    }
  }

  int compareShifts(UpcomingShift a, UpcomingShift b) {
    return a.effectiveStart.compareTo(b.effectiveStart);
  }

  thisWeek.sort(compareShifts);
  upcoming.sort(compareShifts);
  past.sort((a, b) => b.effectiveStart.compareTo(a.effectiveStart));

  return ScheduleGroups(
    thisWeek: thisWeek,
    upcoming: upcoming,
    past: past,
  );
}
