import 'package:khidmah/data/models/opportunity_models.dart';

class EligibilityResult {
  const EligibilityResult({
    required this.eligible,
    this.reason,
    this.needsGender = false,
    this.needsAge = false,
  });

  final bool eligible;
  final String? reason;
  final bool needsGender;
  final bool needsAge;
}

int calculateAgeFromDob(String dateOfBirth) {
  final today = DateTime.now();
  final birth = DateTime.parse(dateOfBirth);
  var age = today.year - birth.year;
  if (today.month < birth.month ||
      (today.month == birth.month && today.day < birth.day)) {
    age--;
  }
  return age;
}

EligibilityResult checkSignupEligibility({
  required OpportunityItem opportunity,
  String? gender,
  String? dateOfBirth,
}) {
  final pref = opportunity.genderPreference;
  final needsGender =
      pref != null && pref != 'any' && (gender == null || gender.isEmpty);

  final needsAge =
      (opportunity.minAge != null || opportunity.maxAge != null) &&
      (dateOfBirth == null || dateOfBirth.isEmpty);

  if (needsGender || needsAge) {
    return EligibilityResult(
      eligible: false,
      needsGender: needsGender,
      needsAge: needsAge,
      reason: 'Please provide additional information to sign up.',
    );
  }

  if (pref != null && pref != 'any' && gender != null && gender != pref) {
    final label = pref == 'male' ? 'brothers' : 'sisters';
    return EligibilityResult(
      eligible: false,
      reason: 'This opportunity is only for $label.',
    );
  }

  if (dateOfBirth != null &&
      (opportunity.minAge != null || opportunity.maxAge != null)) {
    final age = calculateAgeFromDob(dateOfBirth);
    if (opportunity.minAge != null && age < opportunity.minAge!) {
      return EligibilityResult(
        eligible: false,
        reason:
            'You must be at least ${opportunity.minAge} years old for this opportunity.',
      );
    }
    if (opportunity.maxAge != null && age > opportunity.maxAge!) {
      return EligibilityResult(
        eligible: false,
        reason:
            'This opportunity is for volunteers ${opportunity.maxAge} years old or younger.',
      );
    }
  }

  return const EligibilityResult(eligible: true);
}
