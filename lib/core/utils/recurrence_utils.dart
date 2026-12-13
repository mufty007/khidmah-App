// Mirrors web `src/utils/recurrenceUtils.ts` for recurring opportunity dates.

class RecurrencePattern {
  RecurrencePattern({
    required this.frequency,
    this.interval = 1,
    this.daysOfWeek,
    this.endDate,
    this.count,
  });

  final String frequency;
  final int interval;
  final List<int>? daysOfWeek;
  final String? endDate;
  final int? count;

  factory RecurrencePattern.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return RecurrencePattern(frequency: 'weekly', daysOfWeek: []);
    }
    final dow = json['daysOfWeek'] ?? json['days_of_week'];
    return RecurrencePattern(
      frequency: json['frequency'] as String? ?? 'weekly',
      interval: (json['interval'] as num?)?.toInt() ?? 1,
      daysOfWeek: dow is List
          ? dow.map((e) => (e as num).toInt()).toList()
          : null,
      endDate: json['endDate'] as String? ?? json['end_date'] as String?,
      count: (json['count'] as num?)?.toInt(),
    );
  }
}

String _toLocalDateString(DateTime date) {
  final y = date.year;
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

List<DateTime> generateOccurrences(
  RecurrencePattern pattern,
  DateTime startDate,
  DateTime endDate, {
  int maxOccurrences = 365,
}) {
  final occurrences = <DateTime>[];
  var current = _dateOnly(startDate);

  final seriesEndStr = pattern.endDate;
  final callerEndStr = _toLocalDateString(endDate);
  final effectiveEndStr =
      seriesEndStr != null && seriesEndStr.compareTo(callerEndStr) < 0
      ? seriesEndStr
      : callerEndStr;

  final maxCount = pattern.count ?? maxOccurrences;

  while (occurrences.length < maxCount) {
    final currentStr = _toLocalDateString(current);
    if (currentStr.compareTo(effectiveEndStr) > 0) break;

    if (pattern.frequency == 'weekly' &&
        pattern.daysOfWeek != null &&
        pattern.daysOfWeek!.isNotEmpty) {
      if (pattern.daysOfWeek!.contains(current.weekday % 7)) {
        occurrences.add(current);
      }
      current = current.add(const Duration(days: 1));
      if (current.weekday == DateTime.monday && pattern.interval > 1) {
        current = current.add(Duration(days: (pattern.interval - 1) * 7));
      }
    } else {
      occurrences.add(current);
      switch (pattern.frequency) {
        case 'daily':
          current = current.add(Duration(days: pattern.interval));
        case 'weekly':
          current = current.add(Duration(days: 7 * pattern.interval));
        case 'monthly':
          current = DateTime(
            current.year,
            current.month + pattern.interval,
            current.day,
          );
        default:
          current = current.add(const Duration(days: 7));
      }
    }
  }

  return occurrences;
}
