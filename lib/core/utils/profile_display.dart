import 'package:khidmah/core/utils/availability_day_keys.dart';
import 'package:khidmah/core/utils/hijri_date.dart';

const _dayLabels = {
  'monday': 'Mon',
  'tuesday': 'Tue',
  'wednesday': 'Wed',
  'thursday': 'Thu',
  'friday': 'Fri',
  'saturday': 'Sat',
  'sunday': 'Sun',
};

const _slotLabels = {
  'am': 'mornings',
  'pm': 'afternoons',
  'evening': 'evenings',
};

String formatMemberSince(String? joinedAtIso) {
  if (joinedAtIso == null) return 'Member';
  final date = DateTime.tryParse(joinedAtIso);
  if (date == null) return 'Member';
  final hijri = gregorianToHijri(date);
  const months = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];
  final monthName = months[(hijri.month - 1).clamp(0, 11)];
  return 'Member · since $monthName ${hijri.year}';
}

String formatVolunteerSince(String? joinedAtIso) {
  if (joinedAtIso == null) return 'Volunteer';
  final date = DateTime.tryParse(joinedAtIso);
  if (date == null) return 'Volunteer';
  final hijri = gregorianToHijri(date);
  const months = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];
  final monthName = months[(hijri.month - 1).clamp(0, 11)];
  return 'Volunteer since $monthName ${hijri.year}';
}

/// Profile header line: "Since Ramadan 1445"
String formatProfileSince(String? joinedAtIso) {
  if (joinedAtIso == null) return 'New volunteer';
  final date = DateTime.tryParse(joinedAtIso);
  if (date == null) return 'New volunteer';
  final hijri = gregorianToHijri(date);
  const months = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];
  final monthName = months[(hijri.month - 1).clamp(0, 11)];
  return 'Since $monthName ${hijri.year}';
}

const kAvailableProfileSkills = [
  'Kitchen & food',
  'Childcare',
  'Events',
  'First aid',
  'Fundraising',
  'Teaching',
  'Drivers',
  'Admin',
  'Cleanup',
  'Tech',
];

const kAvailableProfileLanguages = [
  'Arabic',
  'English',
  'Urdu',
  'French',
  'Somali',
  'Bengali',
];

String formatLanguageList(List<String> languages) {
  if (languages.isEmpty) return 'Add languages';
  return languages.join(' · ');
}

String journeyLevelName(int level) {
  const names = ['New', 'Friend', 'Regular', 'Helper', 'Guide'];
  if (level >= 1 && level <= names.length) return names[level - 1];
  return 'Level $level';
}

String summarizeAvailability(Map<String, dynamic>? raw) {
  if (raw == null || raw.isEmpty) return 'Set your weekly schedule';

  final dayParts = <String>[];
  final slotSet = <String>{};

  for (final entry in raw.entries) {
    final day = entry.key.toLowerCase();
    final slots = entry.value;
    if (slots is! Map) continue;
    final active = slots.entries
        .where((s) => s.value == true)
        .map((s) => s.key.toString())
        .toList();
    if (active.isEmpty) continue;
    final dayLabel = _dayLabels[day] ?? day;
    dayParts.add(dayLabel);
    slotSet.addAll(active);
  }

  if (dayParts.isEmpty) return 'Set your weekly schedule';

  final slotLabels = slotSet.map((s) => _slotLabels[s] ?? s).toList();
  if (dayParts.length <= 2 && slotLabels.length == 1) {
    return '${dayParts.join(' + ')} ${slotLabels.first}';
  }
  if (dayParts.length <= 3) {
    return dayParts.join(' + ');
  }
  return '${dayParts.take(2).join(' + ')} + more';
}

const _dayShort = {
  'monday': 'Mon',
  'tuesday': 'Tue',
  'wednesday': 'Wed',
  'thursday': 'Thu',
  'friday': 'Fri',
  'saturday': 'Sat',
  'sunday': 'Sun',
};

const _slotShort = {'am': 'morning', 'pm': 'afternoon', 'evening': 'evening'};

String formatAvailabilityWindowsSummary(Map<String, Map<String, bool>> grid) {
  var count = 0;
  final highlights = <String>[];

  for (final day in weekdayKeys) {
    final slots = grid[day] ?? {};
    final active = slots.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    if (active.isEmpty) continue;

    count += active.length;
    final dayLabel = _dayShort[day] ?? day;

    if (active.length >= 3) {
      highlights.add('$dayLabel all day');
    } else {
      for (final slot in active) {
        highlights.add('$dayLabel ${_slotShort[slot] ?? slot}');
      }
    }
  }

  if (count == 0) {
    return 'Tap the times you\'re free — we\'ll only suggest shifts that fit.';
  }

  final highlightText = highlights.take(4).join(', ');
  return 'You\'re available $count ${count == 1 ? 'window' : 'windows'} a week • $highlightText';
}
