import 'package:khidmah/data/repositories/notifications_repository.dart';

class NotificationDateSection {
  const NotificationDateSection({
    required this.label,
    required this.items,
  });

  final String label;
  final List<AppNotification> items;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _sectionLabel(DateTime date, DateTime today) {
  final day = _dateOnly(date);
  if (day == today) return 'TODAY';
  if (day == today.subtract(const Duration(days: 1))) return 'YESTERDAY';
  return 'EARLIER';
}

List<NotificationDateSection> groupNotificationsByDate(
  List<AppNotification> notifications,
) {
  if (notifications.isEmpty) return [];

  final today = _dateOnly(DateTime.now());
  final sections = <String, List<AppNotification>>{};
  final order = <String>[];

  for (final n in notifications) {
    final label = _sectionLabel(n.createdAt, today);
    if (!sections.containsKey(label)) {
      sections[label] = [];
      order.add(label);
    }
    sections[label]!.add(n);
  }

  const preferred = ['TODAY', 'YESTERDAY', 'EARLIER'];
  order.sort((a, b) {
    final ai = preferred.indexOf(a);
    final bi = preferred.indexOf(b);
    return (ai == -1 ? 99 : ai).compareTo(bi == -1 ? 99 : bi);
  });

  return order
      .map(
        (label) => NotificationDateSection(
          label: label,
          items: sections[label]!,
        ),
      )
      .toList();
}
