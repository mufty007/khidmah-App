import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

class OnboardingRepository {
  OnboardingRepository(this._client, this._identity);

  final SupabaseClient _client;
  final VolunteerIdentityRepository _identity;

  Future<OnboardingSnapshot> fetchSnapshot() async {
    final identity = await _identity.fetch();
    if (identity == null || identity.volunteerProfileId == null) {
      return OnboardingSnapshot.empty;
    }
    final vpId = identity.volunteerProfileId!;

    final memberships = await _safeList(
      () => _client
          .from('organization_volunteers')
          .select('organization_id, organizations ( id, name )')
          .eq('volunteer_profile_id', vpId)
          .eq('status', 'active'),
    );

    final orgs = <OrgRef>[];
    for (final row in memberships) {
      final org = _asMap(row['organizations']);
      final id = (org?['id'] ?? row['organization_id']) as String?;
      if (id == null) continue;
      orgs.add(
        OrgRef(
          id: id,
          name: (org?['name'] as String?)?.trim().isNotEmpty == true
              ? (org!['name'] as String).trim()
              : 'Organization',
        ),
      );
    }
    final orgIds = orgs.map((o) => o.id).toList();

    if (orgIds.isEmpty) {
      return OnboardingSnapshot(
        volunteerProfileId: vpId,
        fullName: identity.fullName,
        organizations: const [],
        requirements: const [],
        progress: const [],
        waivers: const [],
        signatures: const [],
        modules: const [],
        credentials: const [],
        profileLooksComplete: identity.fullName.trim().isNotEmpty,
      );
    }

    final results = await Future.wait([
      _safeList(
        () => _client
            .from('onboarding_requirements')
            .select(
              'id, organization_id, label, description, requirement_type, '
              'reference_id, is_required, blocks_signup, sort_order',
            )
            .inFilter('organization_id', orgIds)
            .eq('is_active', true)
            .order('sort_order'),
      ),
      _safeList(
        () => _client
            .from('volunteer_onboarding_progress')
            .select('requirement_id, status, completed_at')
            .eq('volunteer_profile_id', vpId),
      ),
      _safeList(
        () => _client
            .from('waivers')
            .select(
              'id, organization_id, title, body, version, requires_guardian, '
              'expiry_months, applies_to, department_id, opportunity_id',
            )
            .inFilter('organization_id', orgIds)
            .eq('is_active', true),
      ),
      _safeList(
        () => _client
            .from('waiver_signatures')
            .select(
              'waiver_id, waiver_version, signed_at, signed_name, expires_at, '
              'guardian_name',
            )
            .eq('volunteer_profile_id', vpId),
      ),
      _safeList(
        () => _client
            .from('training_modules')
            .select()
            .inFilter('organization_id', orgIds)
            .eq('is_active', true),
      ),
      _safeList(
        () => _client
            .from('volunteer_training')
            .select(
              'id, training_module_id, status, completed_at, expires_at, '
              'verified_by',
            )
            .eq('volunteer_profile_id', vpId),
      ),
      _safeList(
        () => _client
            .from('volunteer_credentials')
            .select(
              'id, organization_id, name, credential_type, issuer, status, '
              'expires_on, notes',
            )
            .eq('volunteer_profile_id', vpId),
      ),
    ]);

    final completions = <String, Map<String, dynamic>>{};
    for (final row in results[5]) {
      final id = row['training_module_id'] as String?;
      if (id != null) completions[id] = row;
    }

    return OnboardingSnapshot(
      volunteerProfileId: vpId,
      fullName: identity.fullName,
      organizations: orgs,
      requirements: results[0].map(OnboardingRequirement.fromMap).toList(),
      progress: results[1].map(OnboardingProgress.fromMap).toList(),
      waivers: results[2].map(WaiverItem.fromMap).toList(),
      signatures: results[3].map(WaiverSignature.fromMap).toList(),
      modules: [
        for (final m in results[4])
          TrainingModule.fromMaps(
            module: m,
            completion: completions[m['id'] as String],
          ),
      ],
      credentials: results[6].map(CredentialItem.fromMap).toList(),
      profileLooksComplete: identity.fullName.trim().isNotEmpty,
    );
  }

  Future<WaiverItem?> fetchWaiver(String waiverId) async {
    try {
      final row = await _client
          .from('waivers')
          .select(
            'id, organization_id, title, body, version, requires_guardian, '
            'expiry_months, applies_to, department_id, opportunity_id',
          )
          .eq('id', waiverId)
          .maybeSingle();
      if (row == null) return null;
      return WaiverItem.fromMap(row);
    } catch (e) {
      debugPrint('fetchWaiver failed: $e');
      return null;
    }
  }

  Future<TrainingModule?> fetchModule(String moduleId) async {
    final snap = await fetchSnapshot();
    for (final m in snap.modules) {
      if (m.id == moduleId) return m;
    }
    try {
      final row = await _client
          .from('training_modules')
          .select()
          .eq('id', moduleId)
          .maybeSingle();
      if (row == null) return null;
      Map<String, dynamic>? completion;
      if (snap.volunteerProfileId != null) {
        completion = await _client
            .from('volunteer_training')
            .select(
              'id, training_module_id, status, completed_at, expires_at, '
              'verified_by',
            )
            .eq('volunteer_profile_id', snap.volunteerProfileId!)
            .eq('training_module_id', moduleId)
            .maybeSingle();
      }
      return TrainingModule.fromMaps(module: row, completion: completion);
    } catch (e) {
      debugPrint('fetchModule failed: $e');
      return null;
    }
  }

  Future<void> signWaiver({
    required WaiverItem waiver,
    required String signedName,
    String? guardianName,
  }) async {
    final identity = await _identity.fetch();
    final vpId = identity?.volunteerProfileId;
    if (vpId == null) {
      throw StateError('Volunteer profile is missing.');
    }
    final name = signedName.trim();
    if (name.isEmpty) {
      throw StateError('Type your full legal name to sign.');
    }
    if (waiver.requiresGuardian && (guardianName ?? '').trim().isEmpty) {
      throw StateError('A parent or guardian name is required.');
    }

    String? expires;
    if (waiver.expiryMonths != null && waiver.expiryMonths! > 0) {
      expires = DateTime.now()
          .add(Duration(days: waiver.expiryMonths! * 30))
          .toUtc()
          .toIso8601String();
    }

    await _client.from('waiver_signatures').insert({
      'waiver_id': waiver.id,
      'waiver_version': waiver.version,
      'organization_id': waiver.organizationId,
      'volunteer_profile_id': vpId,
      'signed_name': name,
      'guardian_name': (guardianName ?? '').trim().isEmpty
          ? null
          : guardianName!.trim(),
      'expires_at': expires,
      'user_agent': 'Khidmah Volunteer/${defaultTargetPlatform.name}',
    });
  }

  Future<void> markTrainingComplete(TrainingModule module) async {
    final identity = await _identity.fetch();
    final vpId = identity?.volunteerProfileId;
    if (vpId == null) {
      throw StateError('Volunteer profile is missing.');
    }

    String? expires;
    if (module.expiresAfterDays != null && module.expiresAfterDays! > 0) {
      expires = DateTime.now()
          .add(Duration(days: module.expiresAfterDays!))
          .toUtc()
          .toIso8601String();
    }

    final payload = {
      'volunteer_profile_id': vpId,
      'training_module_id': module.id,
      'status': 'pending',
      'completed_at': DateTime.now().toUtc().toIso8601String(),
      'expires_at': expires,
    };

    try {
      await _client.from('volunteer_training').insert(payload);
    } on PostgrestException catch (e) {
      final duplicate =
          e.code == '23505' ||
          (e.message.toLowerCase().contains('duplicate') ||
              e.message.toLowerCase().contains('unique'));
      if (!duplicate) rethrow;
      await _client
          .from('volunteer_training')
          .update({
            'status': 'pending',
            'completed_at': payload['completed_at'],
            'expires_at': expires,
            'verified_by': null,
          })
          .eq('volunteer_profile_id', vpId)
          .eq('training_module_id', module.id);
    }
  }

  Future<List<Map<String, dynamic>>> _safeList(
    Future<dynamic> Function() query,
  ) async {
    try {
      final res = await query();
      return List<Map<String, dynamic>>.from(res as List);
    } catch (e) {
      debugPrint('Onboarding query failed: $e');
      return [];
    }
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}
