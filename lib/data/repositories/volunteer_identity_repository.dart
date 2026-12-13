import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/volunteer_identity.dart';

class VolunteerIdentityRepository {
  VolunteerIdentityRepository(this._client);

  final SupabaseClient _client;

  Future<VolunteerIdentity?> fetch() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('id, full_name, email, gender, date_of_birth')
        .eq('user_id', user.id)
        .maybeSingle();

    if (profile == null) {
      return VolunteerIdentity(
        userId: user.id,
        profileId: '',
        volunteerProfileId: null,
        fullName: (user.userMetadata?['full_name'] as String?) ?? '',
        email: user.email ?? '',
      );
    }

    final profileId = profile['id'] as String;
    final volProfile = await _client
        .from('volunteer_profiles')
        .select('id, total_hours, reward_points')
        .eq('profile_id', profileId)
        .maybeSingle();

    return VolunteerIdentity(
      userId: user.id,
      profileId: profileId,
      volunteerProfileId: volProfile?['id'] as String?,
      fullName:
          (profile['full_name'] as String?)?.trim() ??
          (user.userMetadata?['full_name'] as String?) ??
          '',
      email: (profile['email'] as String?) ?? user.email ?? '',
      gender: profile['gender'] as String?,
      dateOfBirth: profile['date_of_birth'] as String?,
      rewardPoints: (volProfile?['reward_points'] as num?) ?? 0,
      totalHours: (volProfile?['total_hours'] as num?)?.toDouble() ?? 0,
    );
  }

  Future<String> ensureVolunteerProfile(String profileId) async {
    final existing = await _client
        .from('volunteer_profiles')
        .select('id')
        .eq('profile_id', profileId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final inserted = await _client
        .from('volunteer_profiles')
        .insert({'profile_id': profileId})
        .select('id')
        .single();
    return inserted['id'] as String;
  }
}
