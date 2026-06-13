import 'package:khidmah/data/models/dashboard_models.dart';

class ShiftStatusInfo {
  const ShiftStatusInfo({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    required this.stripeColor,
    required this.canCheckIn,
    required this.canCheckOut,
  });

  final String label;
  final int backgroundColor;
  final int textColor;
  final int stripeColor;
  final bool canCheckIn;
  final bool canCheckOut;
}

ShiftStatusInfo getShiftStatus(UpcomingShift shift) {
  const primary = 0xFF140856;
  const emerald = 0xFF059669;
  const amber = 0xFFD97706;
  const gold = 0xFFFAC066;
  const slate = 0xFF94A3B8;

  final now = DateTime.now();
  final start = shift.effectiveStart;
  final end = shift.effectiveEnd;
  final minutesUntilStart = start.difference(now).inMinutes;

  if (shift.hoursLogged != null && shift.hoursLogged! > 0) {
    return const ShiftStatusInfo(
      label: 'Completed',
      backgroundColor: 0x1A059669,
      textColor: emerald,
      stripeColor: emerald,
      canCheckIn: false,
      canCheckOut: false,
    );
  }
  if (shift.checkedInAt != null) {
    return ShiftStatusInfo(
      label: 'Checked In',
      backgroundColor: 0x1A140856,
      textColor: primary,
      stripeColor: primary,
      canCheckIn: false,
      canCheckOut: !now.isAfter(end),
    );
  }
  if (!now.isBefore(start) && !now.isAfter(end)) {
    return const ShiftStatusInfo(
      label: 'In Progress',
      backgroundColor: 0x1AD97706,
      textColor: amber,
      stripeColor: amber,
      canCheckIn: true,
      canCheckOut: false,
    );
  }
  if (minutesUntilStart <= 30 && minutesUntilStart > 0) {
    return const ShiftStatusInfo(
      label: 'Check-In Open',
      backgroundColor: 0x26FAC066,
      textColor: 0xFF92400E,
      stripeColor: gold,
      canCheckIn: true,
      canCheckOut: false,
    );
  }
  if (minutesUntilStart <= 1440) {
    return const ShiftStatusInfo(
      label: 'Coming Soon',
      backgroundColor: 0x1A140856,
      textColor: primary,
      stripeColor: 0x66140856,
      canCheckIn: false,
      canCheckOut: false,
    );
  }
  return const ShiftStatusInfo(
    label: 'Upcoming',
    backgroundColor: 0xFFF1F5F9,
    textColor: 0xFF475569,
    stripeColor: slate,
    canCheckIn: false,
    canCheckOut: false,
  );
}
