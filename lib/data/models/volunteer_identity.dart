class VolunteerIdentity {
  const VolunteerIdentity({
    required this.userId,
    required this.profileId,
    required this.volunteerProfileId,
    required this.fullName,
    required this.email,
    this.gender,
    this.dateOfBirth,
    this.rewardPoints = 0,
    this.totalHours = 0,
  });

  final String userId;
  final String profileId;
  final String? volunteerProfileId;
  final String fullName;
  final String email;
  final String? gender;
  final String? dateOfBirth;
  final num rewardPoints;
  final double totalHours;

  String get firstName {
    final parts = fullName.trim().split(' ');
    return parts.isNotEmpty ? parts.first : email.split('@').first;
  }

  bool get hasVolunteerProfile => volunteerProfileId != null;
}
