const weekdayKeys = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

const _legacyToFull = {
  'mon': 'monday',
  'tue': 'tuesday',
  'wed': 'wednesday',
  'thu': 'thursday',
  'fri': 'friday',
  'sat': 'saturday',
  'sun': 'sunday',
};

String normalizeAvailabilityDayKey(String key) =>
    _legacyToFull[key] ?? key;

Map<String, Map<String, bool>> normalizeAvailabilityMap(
  Map<String, dynamic>? raw,
  List<String> slotKeys,
) {
  if (raw == null) return {};
  final out = <String, Map<String, bool>>{};
  for (final entry in raw.entries) {
    final day = normalizeAvailabilityDayKey(entry.key);
    final slots = entry.value as Map<String, dynamic>? ?? {};
    out[day] = {for (final s in slotKeys) s: slots[s] == true};
  }
  return out;
}
