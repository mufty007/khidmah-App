class OpportunitySummary {
  const OpportunitySummary({
    required this.id,
    required this.title,
    required this.location,
    required this.startTime,
    required this.endTime,
  });

  final String id;
  final String title;
  final String? location;
  final DateTime startTime;
  final DateTime endTime;

  factory OpportunitySummary.fromJson(Map<String, dynamic> json) {
    return OpportunitySummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Shift',
      location: json['location'] as String?,
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: DateTime.parse(json['end_time'] as String),
    );
  }
}

class UpcomingShift {
  const UpcomingShift({
    required this.id,
    required this.checkedInAt,
    required this.hoursLogged,
    required this.status,
    required this.hoursStatus,
    required this.occurrenceStartTime,
    required this.occurrenceEndTime,
    required this.opportunity,
  });

  final String id;
  final DateTime? checkedInAt;
  final num? hoursLogged;
  final String? status;
  final String? hoursStatus;
  final DateTime? occurrenceStartTime;
  final DateTime? occurrenceEndTime;
  final OpportunitySummary opportunity;

  DateTime get effectiveStart =>
      occurrenceStartTime ?? opportunity.startTime;

  DateTime get effectiveEnd => occurrenceEndTime ?? opportunity.endTime;

  factory UpcomingShift.fromJson(Map<String, dynamic> json) {
    final opp = json['opportunity'];
    if (opp == null || opp is! Map<String, dynamic>) {
      throw const FormatException('Missing opportunity');
    }
    return UpcomingShift(
      id: json['id'] as String,
      checkedInAt: json['checked_in_at'] != null
          ? DateTime.parse(json['checked_in_at'] as String)
          : null,
      hoursLogged: json['hours_logged'] as num?,
      status: json['status'] as String?,
      hoursStatus: json['hours_status'] as String?,
      occurrenceStartTime: json['occurrence_start_time'] != null
          ? DateTime.parse(json['occurrence_start_time'] as String)
          : null,
      occurrenceEndTime: json['occurrence_end_time'] != null
          ? DateTime.parse(json['occurrence_end_time'] as String)
          : null,
      opportunity: OpportunitySummary.fromJson(opp),
    );
  }
}

class StaffingCallout {
  const StaffingCallout({
    required this.opportunityId,
    required this.title,
    required this.location,
    required this.startTime,
    required this.spotsRemaining,
  });

  final String opportunityId;
  final String title;
  final String? location;
  final DateTime startTime;
  final int spotsRemaining;
}

class VolunteerStats {
  const VolunteerStats({
    required this.upcomingShifts,
    required this.completedShifts,
    required this.totalHours,
    required this.pendingApproval,
  });

  final int upcomingShifts;
  final int completedShifts;
  final double totalHours;
  final int pendingApproval;

  static const zero = VolunteerStats(
    upcomingShifts: 0,
    completedShifts: 0,
    totalHours: 0,
    pendingApproval: 0,
  );
}

class DashboardData {
  const DashboardData({
    required this.upcomingShifts,
    required this.stats,
    required this.userName,
    required this.volunteerProfileId,
    required this.rewardPoints,
    required this.currentStreak,
    this.staffingCallout,
  });

  final List<UpcomingShift> upcomingShifts;
  final VolunteerStats stats;
  final String userName;
  final String? volunteerProfileId;
  final num rewardPoints;
  final int currentStreak;
  final StaffingCallout? staffingCallout;

  static const empty = DashboardData(
    upcomingShifts: [],
    stats: VolunteerStats.zero,
    userName: '',
    volunteerProfileId: null,
    rewardPoints: 0,
    currentStreak: 0,
    staffingCallout: null,
  );
}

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
