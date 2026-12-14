import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

Map<String, dynamic>? _rowMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

String? _isoTimestamp(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  if (value is DateTime) return value.toIso8601String();
  return value.toString();
}

String? _stringId(dynamic value) {
  if (value == null) return null;
  if (value is String) return value;
  return value.toString();
}

class OrganizationMembership {
  const OrganizationMembership({
    required this.id,
    required this.name,
    this.city,
    this.logoUrl,
    this.slug,
    this.publicUrl,
    this.joinedAt,
    required this.shiftCount,
    required this.pointsEarned,
    required this.roleLabel,
  });

  final String id;
  final String name;
  final String? city;
  final String? logoUrl;
  final String? slug;
  final String? publicUrl;
  final String? joinedAt;
  final int shiftCount;
  final int pointsEarned;
  final String roleLabel;
}

class ProfileData {
  const ProfileData({
    required this.profileId,
    required this.volunteerProfileId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.dateOfBirth,
    required this.language,
    required this.skills,
    required this.emergencyName,
    required this.emergencyPhone,
    required this.notificationPreferences,
    this.bio = '',
    this.city = '',
    this.languages = const [],
  });

  final String profileId;
  final String? volunteerProfileId;
  final String fullName;
  final String email;
  final String? phone;
  final String? gender;
  final String? dateOfBirth;
  final String? language;
  final List<String> skills;
  final String? emergencyName;
  final String? emergencyPhone;
  final Map<String, dynamic> notificationPreferences;
  final String bio;
  final String city;
  final List<String> languages;

  ProfileData copyWith({
    String? fullName,
    String? phone,
    String? gender,
    String? dateOfBirth,
    String? language,
    List<String>? skills,
    String? emergencyName,
    String? emergencyPhone,
    Map<String, dynamic>? notificationPreferences,
    String? bio,
    String? city,
    List<String>? languages,
  }) {
    return ProfileData(
      profileId: profileId,
      volunteerProfileId: volunteerProfileId,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      language: language ?? this.language,
      skills: skills ?? this.skills,
      emergencyName: emergencyName ?? this.emergencyName,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      notificationPreferences:
          notificationPreferences ?? this.notificationPreferences,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      languages: languages ?? this.languages,
    );
  }
}

class ProfileRepository {
  ProfileRepository(this._client, this._identity);

  final SupabaseClient _client;
  final VolunteerIdentityRepository _identity;

  Map<String, dynamic> _readProfileMeta(Map<String, dynamic> prefs) {
    final raw = prefs['profile_meta'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  List<String> _languagesFromMeta(
    Map<String, dynamic> meta,
    String? preferredLanguage,
  ) {
    final raw = meta['languages'];
    if (raw is List && raw.isNotEmpty) {
      return raw.map((e) => e.toString()).toList();
    }
    return switch (preferredLanguage) {
      'ar' => const ['Arabic'],
      'fr' => const ['French'],
      'ur' => const ['Urdu'],
      _ => const ['English'],
    };
  }

  Future<ProfileData> fetchProfile() async {
    final identity = await _identity.fetch();
    if (identity == null) throw Exception('Not signed in');

    final profile = await _client
        .from('profiles')
        .select('''
          id, full_name, email, phone, gender, date_of_birth, preferred_language,
          emergency_contact_name, emergency_contact_phone,
          notification_preferences
        ''')
        .eq('user_id', identity.userId)
        .single();

    Map<String, dynamic>? vol;
    if (identity.volunteerProfileId != null) {
      vol = await _client
          .from('volunteer_profiles')
          .select('id, skills')
          .eq('id', identity.volunteerProfileId!)
          .maybeSingle();
    }

    final skillsRaw = vol?['skills'];
    final skills = skillsRaw is List
        ? skillsRaw.map((e) => e.toString()).toList()
        : <String>[];

    final prefs = profile['notification_preferences'];
    final prefsMap = prefs is Map<String, dynamic>
        ? prefs
        : <String, dynamic>{};
    final meta = _readProfileMeta(prefsMap);
    return ProfileData(
      profileId: profile['id'] as String,
      volunteerProfileId: vol?['id'] as String?,
      fullName: profile['full_name'] as String? ?? '',
      email: profile['email'] as String? ?? identity.email,
      phone: profile['phone'] as String?,
      gender: profile['gender'] as String?,
      dateOfBirth: profile['date_of_birth'] as String?,
      language: profile['preferred_language'] as String?,
      skills: skills,
      emergencyName: profile['emergency_contact_name'] as String?,
      emergencyPhone: profile['emergency_contact_phone'] as String?,
      notificationPreferences: prefsMap,
      bio: meta['bio'] as String? ?? '',
      city: meta['city'] as String? ?? '',
      languages: _languagesFromMeta(
        meta,
        profile['preferred_language'] as String?,
      ),
    );
  }

  /// Fields shown on the public profile (Edit profile): name, bio, city,
  /// spoken languages and skills. Touches nothing else, so an older copy of
  /// the profile can never undo a change made on another screen.
  Future<void> savePublicProfile({
    required String profileId,
    required String? volunteerProfileId,
    required String fullName,
    required String bio,
    required String city,
    required List<String> languages,
    required List<String> skills,
  }) async {
    await _client
        .from('profiles')
        .update({'full_name': fullName})
        .eq('id', profileId);
    await setPreferences(profileId, {
      'profile_meta': {'bio': bio, 'city': city, 'languages': languages},
    });
    if (volunteerProfileId != null) {
      await saveSkills(volunteerProfileId, skills);
    }
  }

  /// Private account details (Settings -> Account details). Blank text is
  /// stored as null.
  Future<void> saveAccountDetails({
    required String profileId,
    required String phone,
    required String? gender,
    required String? dateOfBirth,
    required String emergencyName,
    required String emergencyPhone,
  }) async {
    String? orNull(String v) => v.trim().isEmpty ? null : v.trim();
    await _client
        .from('profiles')
        .update({
          'phone': orNull(phone),
          'gender': gender,
          'date_of_birth': dateOfBirth,
          'emergency_contact_name': orNull(emergencyName),
          'emergency_contact_phone': orNull(emergencyPhone),
        })
        .eq('id', profileId);
  }

  Future<void> saveSkills(String volunteerProfileId, List<String> skills) =>
      _client
          .from('volunteer_profiles')
          .update({'skills': skills})
          .eq('id', volunteerProfileId);

  Future<void> setPreferredLanguage(String profileId, String language) =>
      _client
          .from('profiles')
          .update({'preferred_language': language})
          .eq('id', profileId);

  Future<void> _prefsQueue = Future.value();

  /// Merges [changes] into `profiles.notification_preferences`.
  ///
  /// That JSON holds every settings toggle plus `profile_meta`, so it is
  /// never written from a copy a screen loaded earlier: the latest map is
  /// re-read and only [changes] are applied. Writes run one at a time so
  /// quick successive toggles can't overwrite each other.
  Future<void> setPreferences(String profileId, Map<String, dynamic> changes) {
    final write = _prefsQueue.then((_) async {
      final row = await _client
          .from('profiles')
          .select('notification_preferences')
          .eq('id', profileId)
          .single();
      final current = _rowMap(row['notification_preferences']) ?? {};
      await _client
          .from('profiles')
          .update({
            'notification_preferences': {...current, ...changes},
          })
          .eq('id', profileId);
    });
    _prefsQueue = write.then((_) {}, onError: (_) {});
    return write;
  }

  /// Uploads a new profile photo to the `avatars` bucket and stores its
  /// public URL on the profile. Returns the URL.
  Future<String> uploadAvatar({
    required String profileId,
    required List<int> bytes,
    required String extension,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    final ext = extension.toLowerCase().replaceAll('.', '');
    final path =
        '${user.id}/avatar-${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage
        .from('avatars')
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
            upsert: true,
          ),
        );
    final url = _client.storage.from('avatars').getPublicUrl(path);
    await _client
        .from('profiles')
        .update({'avatar_url': url})
        .eq('id', profileId);
    return url;
  }

  /// Clears the profile photo.
  Future<void> removeAvatar(String profileId) async {
    await _client
        .from('profiles')
        .update({'avatar_url': null})
        .eq('id', profileId);
  }

  Future<void> updatePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<List<Map<String, dynamic>>> fetchOrganizations() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    final res = await _client
        .from('organization_volunteers')
        .select('''
          status, joined_at,
          organizations ( id, name, city, logo_url, slug, public_url )
        ''')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .eq('status', 'active');

    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<List<OrganizationMembership>> fetchOrganizationMemberships() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    final vpId = identity!.volunteerProfileId!;

    final memberships = List<Map<String, dynamic>>.from(
      await _client
          .from('organization_volunteers')
          .select('''
            joined_at,
            organizations ( id, name, city, logo_url, slug, public_url )
          ''')
          .eq('volunteer_profile_id', vpId)
          .eq('status', 'active'),
    );

    if (memberships.isEmpty) return [];

    List<Map<String, dynamic>> signups = [];
    try {
      signups = List<Map<String, dynamic>>.from(
        await _client
            .from('volunteer_signups')
            .select('''
            status,
            opportunity:opportunities (
              organization_id,
              department:departments ( name )
            )
          ''')
            .eq('volunteer_profile_id', vpId)
            .eq('status', 'completed'),
      );
    } catch (_) {
      signups = [];
    }

    List<Map<String, dynamic>> pointsRows = [];
    try {
      pointsRows = List<Map<String, dynamic>>.from(
        await _client
            .from('points_history')
            .select('organization_id, points')
            .eq('volunteer_profile_id', vpId),
      );
    } catch (_) {
      pointsRows = [];
    }

    final shiftCounts = <String, int>{};
    final deptCounts = <String, Map<String, int>>{};
    final pointsByOrg = <String, int>{};

    for (final row in signups) {
      final opp = _rowMap(row['opportunity']);
      if (opp == null) continue;
      final orgId = _stringId(opp['organization_id']);
      if (orgId == null) continue;
      shiftCounts[orgId] = (shiftCounts[orgId] ?? 0) + 1;

      final dept = _rowMap(opp['department']);
      final deptName = dept?['name'] as String?;
      if (deptName != null) {
        deptCounts.putIfAbsent(orgId, () => {});
        deptCounts[orgId]![deptName] = (deptCounts[orgId]![deptName] ?? 0) + 1;
      }
    }

    for (final row in pointsRows) {
      final orgId = _stringId(row['organization_id']);
      if (orgId == null) continue;
      final pts = row['points'] as num? ?? 0;
      if (pts > 0) {
        pointsByOrg[orgId] = (pointsByOrg[orgId] ?? 0) + pts.round();
      }
    }

    String roleLabelFor(String orgId) {
      final counts = deptCounts[orgId];
      if (counts == null || counts.isEmpty) return 'Member';
      final top = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
      return '${top.key} team regular';
    }

    final list = <OrganizationMembership>[];
    for (final row in memberships) {
      final org = _rowMap(row['organizations']);
      if (org == null) continue;
      final orgId = _stringId(org['id']);
      if (orgId == null) continue;
      final shifts = shiftCounts[orgId] ?? 0;
      var pts = pointsByOrg[orgId] ?? 0;
      if (pts == 0 && shifts > 0) {
        pts = shifts * kPointsPerHour;
      }

      list.add(
        OrganizationMembership(
          id: orgId,
          name: org['name'] as String? ?? 'Organization',
          city: org['city'] as String?,
          logoUrl: org['logo_url'] as String?,
          slug: org['slug'] as String?,
          publicUrl: org['public_url'] as String?,
          joinedAt: _isoTimestamp(row['joined_at']),
          shiftCount: shifts,
          pointsEarned: pts,
          roleLabel: roleLabelFor(orgId),
        ),
      );
    }

    return list;
  }
}
