/// Umm al-Qura-style Hijri conversion (ported from web hijriDate.ts).
class HijriDate {
  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;
}

const _hijriMonths = [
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

const _hijriEpoch = 1948439.5;

int _gregorianToJulianDay(int year, int month, int day) {
  final a = ((14 - month) / 12).floor();
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  return (day +
          ((153 * m + 2) / 5).floor() +
          365 * y +
          (y / 4).floor() -
          (y / 100).floor() +
          (y / 400).floor() -
          32045)
      .toInt();
}

HijriDate _julianDayToHijri(double jd) {
  final l = (jd - _hijriEpoch).floor() + 10632;
  final n = ((l - 1) / 10631).floor();
  final l2 = l - 10631 * n + 354;
  final j = ((10985 - l2) / 5316).floor() * ((50 * l2) / 17719).floor() +
      (l2 / 5670).floor() * ((43 * l2) / 15238).floor();
  final l3 = l2 -
      ((30 - j) / 15).floor() * ((17719 * j) / 50).floor() -
      (j / 16).floor() * ((15238 * j) / 43).floor() +
      29;
  final month = ((24 * l3) / 709).floor();
  final day = l3 - ((709 * month) / 24).floor();
  final year = 30 * n + j - 30;
  return HijriDate(year: year, month: month, day: day);
}

HijriDate gregorianToHijri(DateTime date) {
  final jd = _gregorianToJulianDay(
    date.year,
    date.month,
    date.day,
  );
  return _julianDayToHijri(jd.toDouble());
}

String formatHijriDate(DateTime date, {bool full = true}) {
  final hijri = gregorianToHijri(date);
  if (!full) {
    return '${hijri.day}/${hijri.month}/${hijri.year}';
  }
  final monthName = _hijriMonths[hijri.month - 1];
  return '${hijri.day} $monthName ${hijri.year} AH';
}

/// Uppercase Hijri label for the home dashboard header (no "AH" suffix).
String formatHomeHijriDate(DateTime date) {
  return formatHijriDate(date).replaceAll(' AH', '').toUpperCase();
}
