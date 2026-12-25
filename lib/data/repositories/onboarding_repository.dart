import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/data/models/training_content.dart';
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
        guardianRequests: const [],
      );
    }

    final results = await Future.wait([
      _safeList(
        () => _client
            .from('onboarding_requirements')
            .select(
              'id, organization_id, label, description, requirement_type, '
              'reference_id, is_required, blocks_signup, sort_order, '
              'assign_all, fields',
            )
            .inFilter('organization_id', orgIds)
            .eq('is_active', true)
            .order('sort_order'),
      ),
      _safeList(
        () => _client
            .from('volunteer_onboarding_progress')
            .select('requirement_id, status, completed_at, notes')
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
            .select(
              'id, organization_id, name, description, content, pass_score, '
              'requires_verification, required_for_skills, expires_after_days, '
              'is_active',
            )
            .inFilter('organization_id', orgIds)
            .eq('is_active', true),
      ),
      _safeList(
        () => _client
            .from('volunteer_training')
            .select(
              'id, training_module_id, status, completed_at, expires_at, '
              'verified_by, quiz_score',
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
      _safeList(
        () => _client
            .from('onboarding_requirement_assignees')
            .select('requirement_id')
            .eq('volunteer_profile_id', vpId),
      ),
      _safeList(
        () => _client
            .from('waiver_guardian_requests')
            .select(
              'waiver_id, waiver_version, student_signed_name, guardian_email, status, expires_at',
            )
            .eq('volunteer_profile_id', vpId)
            .eq('status', 'pending'),
      ),
    ]);

    final assignedIds = {
      for (final row in results[7])
        if (row['requirement_id'] is String) row['requirement_id'] as String,
    };

    final completions = <String, Map<String, dynamic>>{};
    for (final row in results[5]) {
      final id = row['training_module_id'] as String?;
      if (id != null) completions[id] = row;
    }

    final requirements = results[0]
        .map(OnboardingRequirement.fromMap)
        .where((r) => r.assignAll || assignedIds.contains(r.id))
        .toList();

    return OnboardingSnapshot(
      volunteerProfileId: vpId,
      fullName: identity.fullName,
      organizations: orgs,
      requirements: requirements,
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
      guardianRequests: results[8].map(GuardianWaiverRequest.fromMap).toList(),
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
    final lesson = await fetchLesson(moduleId);
    if (lesson == null) return null;
    return TrainingModule(
      id: lesson.id,
      organizationId: lesson.organizationId,
      name: lesson.name,
      description: lesson.description,
      content: lesson.content,
      requiredForSkills: lesson.requiredForSkills,
      expiresAfterDays: lesson.expiresAfterDays,
      completionStatus: lesson.status,
      completedAt: lesson.completedAt,
      expiresAt: lesson.expiresAt,
      verifiedBy: lesson.verifiedBy,
      passScore: lesson.passScore,
      requiresVerification: lesson.requiresVerification,
      quizScore: lesson.quizScore,
      hasQuiz: lesson.hasQuiz,
      completionId: lesson.status == null && lesson.completedAt == null
          ? null
          : lesson.id,
    );
  }

  Future<TrainingLesson?> fetchLesson(String moduleId) async {
    try {
      final payload = await _client.rpc(
        'get_volunteer_training_module',
        params: {'_module_id': moduleId},
      );
      final map = _asMap(payload);
      if (map == null) return null;
      final lesson = TrainingLesson.fromRpc(map);
      if (lesson.organizationId.isNotEmpty) return lesson;
      final row = await _client
          .from('training_modules')
          .select('organization_id')
          .eq('id', moduleId)
          .maybeSingle();
      return TrainingLesson(
        id: lesson.id,
        organizationId: (row?['organization_id'] as String?) ?? '',
        name: lesson.name,
        description: lesson.description,
        content: lesson.content,
        quiz: lesson.quiz,
        passScore: lesson.passScore,
        requiresVerification: lesson.requiresVerification,
        requiredForSkills: lesson.requiredForSkills,
        expiresAfterDays: lesson.expiresAfterDays,
        status: lesson.status,
        completedAt: lesson.completedAt,
        expiresAt: lesson.expiresAt,
        quizScore: lesson.quizScore,
        verifiedBy: lesson.verifiedBy,
      );
    } catch (e) {
      debugPrint('fetchLesson failed: $e');
      return _fetchLessonFallback(moduleId);
    }
  }

  Future<TrainingLesson?> _fetchLessonFallback(String moduleId) async {
    try {
      final row = await _client
          .from('training_modules')
          .select(
            'id, organization_id, name, description, content, quiz, pass_score, '
            'requires_verification, required_for_skills, expires_after_days',
          )
          .eq('id', moduleId)
          .maybeSingle();
      if (row == null) return null;
      final identity = await _identity.fetch();
      Map<String, dynamic>? completion;
      if (identity?.volunteerProfileId != null) {
        completion = await _client
            .from('volunteer_training')
            .select(
              'id, status, completed_at, expires_at, quiz_score, verified_by',
            )
            .eq('volunteer_profile_id', identity!.volunteerProfileId!)
            .eq('training_module_id', moduleId)
            .maybeSingle();
      }
      return TrainingLesson.fromRpc({
        ...row,
        'quiz': parsePublicQuiz(row['quiz'])
            .map(
              (q) => {
                'id': q.id,
                'prompt': q.prompt,
                'options': q.options,
              },
            )
            .toList(),
        'record': completion,
      });
    } catch (e) {
      debugPrint('fetchLesson fallback failed: $e');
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
    if (waiver.requiresGuardian) {
      throw StateError(
        'This waiver needs a parent or guardian to sign from their email.',
      );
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

    await _markMatchingRequirements(
      organizationId: waiver.organizationId,
      volunteerProfileId: vpId,
      requirementType: 'waiver',
      referenceId: waiver.id,
      notes: 'Signed by $name',
      status: 'complete',
    );

    await notifyStaff(
      organizationId: waiver.organizationId,
      title: 'Waiver signed',
      message:
          '${identity?.fullName.trim().isNotEmpty == true ? identity!.fullName.trim() : 'A volunteer'} signed ${waiver.title}.',
      type: 'waiver_signed',
      adminLink: '/admin/onboarding',
      coordinatorLink: '/coordinator/onboarding',
    );
  }

  Future<void> requestGuardianSignature({
    required WaiverItem waiver,
    required String studentName,
    required String guardianEmail,
  }) async {
    if (!waiver.requiresGuardian) {
      throw StateError('This waiver does not need a parent signature.');
    }
    final name = studentName.trim();
    final email = guardianEmail.trim();
    if (name.length < 2) {
      throw StateError('Enter the student name.');
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw StateError('Enter the parent or guardian email.');
    }
    try {
      final response = await _client.functions.invoke(
        'request-guardian-waiver',
        body: {
          'waiverId': waiver.id,
          'signedName': name,
          'guardianEmail': email,
          'agreed': true,
          'origin': 'https://khidmahapp.com',
        },
      );
      final message = _functionError(response.data);
      if (message != null) throw StateError(message);
    } on FunctionException catch (e) {
      throw StateError(
        _functionError(e.details) ?? 'Could not send the parent email.',
      );
    }
  }

  String? _functionError(dynamic data) {
    if (data is Map && data['error'] is String) {
      final message = (data['error'] as String).trim();
      return message.isEmpty ? null : message;
    }
    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        return _functionError(decoded);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<TrainingSubmitResult> submitTraining({
    required TrainingLesson lesson,
    required Map<String, int> answers,
    required bool confirmedReading,
    required bool confirmedVideos,
  }) async {
    if (lesson.hasReading && !confirmedReading) {
      throw StateError('Confirm that you finished the reading.');
    }
    if (lesson.hasVideo && !confirmedVideos) {
      throw StateError('Watch each required video before you submit.');
    }
    if (lesson.hasQuiz) {
      for (final question in lesson.quiz) {
        if (!answers.containsKey(question.id)) {
          throw StateError('Answer every quiz question before you submit.');
        }
      }
    }

    final raw = await _client.rpc(
      'submit_training_quiz',
      params: {
        '_module_id': lesson.id,
        '_answers': answers,
        '_confirm_read': true,
      },
    );
    final map = _asMap(raw);
    if (map == null) {
      throw StateError('Could not submit this training.');
    }
    final result = TrainingSubmitResult.fromMap(map);
    if (!result.passed) return result;

    final identity = await _identity.fetch();
    final who = identity?.fullName.trim().isNotEmpty == true
        ? identity!.fullName.trim()
        : 'A volunteer';
    final scoreBit = lesson.hasQuiz ? ' Score ${result.score}%.' : '';
    await notifyStaff(
      organizationId: lesson.organizationId,
      title: result.requiresVerification
          ? 'Training ready to verify'
          : 'Training completed',
      message: result.requiresVerification
          ? '$who submitted ${lesson.name} for review.$scoreBit'
          : '$who completed ${lesson.name}.$scoreBit',
      type: 'training_submitted',
      adminLink: '/admin/training/${lesson.id}',
      coordinatorLink: '/coordinator/training/${lesson.id}',
    );

    if (identity?.volunteerProfileId != null && lesson.organizationId.isNotEmpty) {
      await _markMatchingRequirements(
        organizationId: lesson.organizationId,
        volunteerProfileId: identity!.volunteerProfileId!,
        requirementType: 'training',
        referenceId: lesson.id,
        notes: 'Submitted ${lesson.name}',
        status: 'complete',
      );
    }
    return result;
  }

  Future<void> submitOnboardingStep({
    required OnboardingRequirement requirement,
    String? notes,
  }) async {
    final identity = await _identity.fetch();
    final vpId = identity?.volunteerProfileId;
    if (vpId == null) {
      throw StateError('Volunteer profile is missing.');
    }

    if (requirement.requirementType == 'questionnaire') {
      final answers = _decodeAnswers(notes);
      for (final field in requirement.fields) {
        if (field.required && (answers[field.id] ?? '').trim().isEmpty) {
          throw StateError('Answer “${field.label}” before you submit.');
        }
      }
    }

    await _client.from('volunteer_onboarding_progress').upsert({
      'organization_id': requirement.organizationId,
      'volunteer_profile_id': vpId,
      'requirement_id': requirement.id,
      'status': 'complete',
      'completed_at': DateTime.now().toUtc().toIso8601String(),
      'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
    }, onConflict: 'volunteer_profile_id,requirement_id');

    final who = identity?.fullName.trim().isNotEmpty == true
        ? identity!.fullName.trim()
        : 'A volunteer';
    await notifyStaff(
      organizationId: requirement.organizationId,
      title: 'Onboarding step submitted',
      message: '$who submitted ${requirement.label} for review.',
      type: 'onboarding_submitted',
      adminLink: '/admin/onboarding',
      coordinatorLink: '/coordinator/onboarding',
    );
  }

  Future<void> notifyStaff({
    required String organizationId,
    required String title,
    required String message,
    required String type,
    required String adminLink,
    String? coordinatorLink,
  }) async {
    if (organizationId.isEmpty) return;
    try {
      await _client.rpc(
        'notify_org_staff',
        params: {
          '_organization_id': organizationId,
          '_title': title,
          '_message': message,
          '_type': type,
          '_admin_link': adminLink,
          '_coordinator_link': coordinatorLink,
        },
      );
    } catch (e) {
      debugPrint('notifyStaff failed: $e');
    }
  }

  Future<void> _markMatchingRequirements({
    required String organizationId,
    required String volunteerProfileId,
    required String requirementType,
    required String referenceId,
    required String status,
    String? notes,
  }) async {
    try {
      final rows = await _client
          .from('onboarding_requirements')
          .select('id, reference_id, requirement_type, assign_all')
          .eq('organization_id', organizationId)
          .eq('requirement_type', requirementType)
          .eq('is_active', true);
      for (final row in List<Map<String, dynamic>>.from(rows as List)) {
        final ref = row['reference_id'] as String?;
        if (ref != null && ref != referenceId) continue;
        if (ref == null && requirementType == 'training') continue;
        await _client.from('volunteer_onboarding_progress').upsert({
          'organization_id': organizationId,
          'volunteer_profile_id': volunteerProfileId,
          'requirement_id': row['id'],
          'status': status,
          'completed_at': DateTime.now().toUtc().toIso8601String(),
          'notes': notes,
        }, onConflict: 'volunteer_profile_id,requirement_id');
      }
    } catch (e) {
      debugPrint('markMatchingRequirements failed: $e');
    }
  }

  Map<String, String> _decodeAnswers(String? notes) {
    if (notes == null || notes.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(notes);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          entry.key.toString(): entry.value?.toString() ?? '',
      };
    } catch (_) {
      return {};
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
