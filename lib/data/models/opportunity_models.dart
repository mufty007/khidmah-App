class OpportunityItem {
  const OpportunityItem({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startTime,
    required this.endTime,
    required this.organizationId,
    required this.organizationName,
    required this.departmentId,
    required this.departmentName,
    required this.status,
    required this.isRecurring,
    required this.recurrencePattern,
    required this.volunteersNeeded,
    required this.isUrgent,
    required this.signupCount,
    required this.mySignupId,
    required this.mySignupStatus,
    this.genderPreference,
    this.minAge,
    this.maxAge,
  });

  final String id;
  final String title;
  final String? description;
  final String? location;
  final DateTime startTime;
  final DateTime endTime;
  final String? organizationId;
  final String organizationName;
  final String? departmentId;
  final String? departmentName;
  final String status;
  final bool isRecurring;
  final Map<String, dynamic>? recurrencePattern;
  final int? volunteersNeeded;
  final bool isUrgent;
  final int signupCount;
  final String? mySignupId;
  final String? mySignupStatus;
  final String? genderPreference;
  final int? minAge;
  final int? maxAge;

  bool get isSignedUp => mySignupId != null;
  bool get isPast => endTime.isBefore(DateTime.now());
  bool get isFull =>
      volunteersNeeded != null &&
      volunteersNeeded! > 0 &&
      signupCount >= volunteersNeeded!;
}

class DiscoverStats {
  const DiscoverStats({
    required this.available,
    required this.signedUp,
    required this.urgent,
  });

  final int available;
  final int signedUp;
  final int urgent;
}
