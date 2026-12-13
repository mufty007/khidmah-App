import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/data/models/volunteer_identity.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

class OpportunitiesRepository {
  OpportunitiesRepository(this._client, this._identity);

  final SupabaseClient _client;
  final VolunteerIdentityRepository _identity;

  Future<({List<OpportunityItem> items, DiscoverStats stats})>
  fetchDiscover() async {
    final identity = await _identity.fetch();
    if (identity == null) {
      return (
        items: <OpportunityItem>[],
        stats: const DiscoverStats(available: 0, signedUp: 0, urgent: 0),
      );
    }

    final oppsRes = await _client
        .from('opportunities')
        .select('''
          id, title, description, location, start_time, end_time,
          organization_id, department_id, status, is_recurring,
          recurrence_pattern, volunteers_needed, urgency,
          gender_preference, min_age, max_age,
          organizations ( id, name ),
          departments ( name )
        ''')
        .eq('status', 'published')
        .order('start_time');

    final opps = List<Map<String, dynamic>>.from(oppsRes as List);
    final oppIds = opps.map((o) => o['id'] as String).toList();

    Map<String, int> counts = {};
    if (oppIds.isNotEmpty) {
      final countsRes = await _client.rpc(
        'get_opportunity_signup_counts',
        params: {'opportunity_ids': oppIds},
      );
      for (final row in List<Map<String, dynamic>>.from(countsRes as List)) {
        counts[row['opportunity_id'] as String] =
            (row['signup_count'] as num?)?.toInt() ?? 0;
      }
    }

    Map<String, Map<String, dynamic>> mySignups = {};
    if (identity.volunteerProfileId != null) {
      final signups = await _client
          .from('volunteer_signups')
          .select('id, opportunity_id, status')
          .eq('volunteer_profile_id', identity.volunteerProfileId!)
          .inFilter('status', ['pending', 'confirmed']);
      for (final s in List<Map<String, dynamic>>.from(signups as List)) {
        mySignups[s['opportunity_id'] as String] = s;
      }
    }

    final now = DateTime.now();
    final items = <OpportunityItem>[];
    var available = 0;
    var signedUp = 0;
    var urgent = 0;

    for (final o in opps) {
      final end = DateTime.parse(o['end_time'] as String);

      final org = o['organizations'] as Map<String, dynamic>?;
      final dept = o['departments'] as Map<String, dynamic>?;
      final id = o['id'] as String;
      final my = mySignups[id];
      final isUrgent = o['urgency'] == 'urgent';
      final signupCount = counts[id] ?? 0;
      final isPast = end.isBefore(now);

      if (my != null) {
        signedUp++;
      } else if (!isPast) {
        available++;
      }
      if (isUrgent && !isPast) urgent++;

      items.add(
        OpportunityItem(
          id: id,
          title: o['title'] as String? ?? 'Opportunity',
          description: o['description'] as String?,
          location: o['location'] as String?,
          startTime: DateTime.parse(o['start_time'] as String),
          endTime: end,
          organizationId: o['organization_id'] as String?,
          organizationName: org?['name'] as String? ?? 'Organization',
          departmentId: o['department_id'] as String?,
          departmentName: dept?['name'] as String?,
          status: o['status'] as String? ?? 'published',
          isRecurring: o['is_recurring'] == true,
          recurrencePattern: o['recurrence_pattern'] as Map<String, dynamic>?,
          volunteersNeeded: (o['volunteers_needed'] as num?)?.toInt(),
          isUrgent: isUrgent,
          signupCount: signupCount,
          mySignupId: my?['id'] as String?,
          mySignupStatus: my?['status'] as String?,
          genderPreference: o['gender_preference'] as String?,
          minAge: (o['min_age'] as num?)?.toInt(),
          maxAge: (o['max_age'] as num?)?.toInt(),
        ),
      );
    }

    return (
      items: items,
      stats: DiscoverStats(
        available: available,
        signedUp: signedUp,
        urgent: urgent,
      ),
    );
  }

  Future<void> signUp({
    required OpportunityItem opportunity,
    List<DateTime>? occurrenceDates,
  }) async {
    final identity = await _identity.fetch();
    if (identity == null) throw Exception('Not signed in');

    final volId =
        identity.volunteerProfileId ??
        await _identity.ensureVolunteerProfile(identity.profileId);

    if (opportunity.organizationId != null) {
      final membership = await _client
          .from('organization_volunteers')
          .select('id')
          .eq('volunteer_profile_id', volId)
          .eq('organization_id', opportunity.organizationId!)
          .maybeSingle();
      if (membership == null) {
        await _client.from('organization_volunteers').insert({
          'volunteer_profile_id': volId,
          'organization_id': opportunity.organizationId,
          'status': 'active',
        });
      }
    }

    final rows = <Map<String, dynamic>>[];
    if (opportunity.isRecurring &&
        occurrenceDates != null &&
        occurrenceDates.isNotEmpty) {
      final duration = opportunity.endTime.difference(opportunity.startTime);
      for (final d in occurrenceDates) {
        final end = d.add(duration);
        rows.add({
          'volunteer_profile_id': volId,
          'opportunity_id': opportunity.id,
          'status': 'confirmed',
          'occurrence_start_time': d.toUtc().toIso8601String(),
          'occurrence_end_time': end.toUtc().toIso8601String(),
        });
      }
    } else {
      rows.add({
        'volunteer_profile_id': volId,
        'opportunity_id': opportunity.id,
        'status': 'confirmed',
      });
    }

    await _client.from('volunteer_signups').insert(rows);

    if (opportunity.organizationId != null) {
      await _client.functions.invoke(
        'process-automation',
        body: {
          'trigger_type': 'volunteer_signup',
          'organization_id': opportunity.organizationId,
          'volunteer_user_id': identity.userId,
          'opportunity_id': opportunity.id,
        },
      );
    }
  }

  Future<void> cancelSignup(String opportunityId) async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return;

    final signups = await _client
        .from('volunteer_signups')
        .select('id')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .eq('opportunity_id', opportunityId)
        .inFilter('status', ['pending', 'confirmed']);

    final list = List<Map<String, dynamic>>.from(signups as List);
    if (list.isEmpty) return;

    await _client
        .from('leave_requests')
        .insert(
          list
              .map(
                (s) => {
                  'volunteer_signup_id': s['id'],
                  'volunteer_profile_id': identity.volunteerProfileId,
                  'reason': 'Volunteer requested cancellation',
                  'status': 'pending',
                },
              )
              .toList(),
        );
  }

  Future<OpportunityItem?> fetchById(String opportunityId) async {
    final identity = await _identity.fetch();
    if (identity == null) return null;

    final row = await _client
        .from('opportunities')
        .select('''
          id, title, description, location, start_time, end_time,
          organization_id, department_id, status, is_recurring,
          recurrence_pattern, volunteers_needed, urgency, gender_preference,
          min_age, max_age,
          organizations ( id, name ),
          departments ( name )
        ''')
        .eq('id', opportunityId)
        .maybeSingle();

    if (row == null) return null;
    return _mapOpportunity(row, identity);
  }

  Future<Map<String, int>> fetchOccurrenceSignupCounts(
    String opportunityId,
  ) async {
    final signups = await _client
        .from('volunteer_signups')
        .select('occurrence_start_time')
        .eq('opportunity_id', opportunityId)
        .inFilter('status', ['pending', 'confirmed', 'completed']);

    final counts = <String, int>{};
    for (final s in List<Map<String, dynamic>>.from(signups as List)) {
      final t = s['occurrence_start_time'] as String?;
      if (t == null) continue;
      final key = DateTime.parse(t).toUtc().toIso8601String().substring(0, 10);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  Future<Set<String>> fetchMySignedOccurrenceDateKeys(
    String opportunityId,
  ) async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return {};

    final signups = await _client
        .from('volunteer_signups')
        .select('occurrence_start_time')
        .eq('opportunity_id', opportunityId)
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .inFilter('status', ['pending', 'confirmed']);

    return signups
        .map((s) {
          final t = s['occurrence_start_time'] as String?;
          if (t == null) return null;
          return DateTime.parse(t).toUtc().toIso8601String().substring(0, 10);
        })
        .whereType<String>()
        .toSet();
  }

  Future<OpportunityItem> _mapOpportunity(
    Map<String, dynamic> o,
    VolunteerIdentity identity,
  ) async {
    final id = o['id'] as String;
    final countsRes = await _client.rpc(
      'get_opportunity_signup_counts',
      params: {
        'opportunity_ids': [id],
      },
    );
    var signupCount = 0;
    for (final row in List<Map<String, dynamic>>.from(countsRes as List)) {
      if (row['opportunity_id'] == id) {
        signupCount = (row['signup_count'] as num?)?.toInt() ?? 0;
      }
    }

    Map<String, dynamic>? my;
    if (identity.volunteerProfileId != null) {
      my = await _client
          .from('volunteer_signups')
          .select('id, status')
          .eq('volunteer_profile_id', identity.volunteerProfileId!)
          .eq('opportunity_id', id)
          .inFilter('status', ['pending', 'confirmed'])
          .maybeSingle();
    }

    final org = o['organizations'] as Map<String, dynamic>?;
    final dept = o['departments'] as Map<String, dynamic>?;

    return OpportunityItem(
      id: id,
      title: o['title'] as String? ?? 'Opportunity',
      description: o['description'] as String?,
      location: o['location'] as String?,
      startTime: DateTime.parse(o['start_time'] as String),
      endTime: DateTime.parse(o['end_time'] as String),
      organizationId: o['organization_id'] as String?,
      organizationName: org?['name'] as String? ?? 'Organization',
      departmentId: o['department_id'] as String?,
      departmentName: dept?['name'] as String?,
      status: o['status'] as String? ?? 'published',
      isRecurring: o['is_recurring'] == true,
      recurrencePattern: o['recurrence_pattern'] as Map<String, dynamic>?,
      volunteersNeeded: (o['volunteers_needed'] as num?)?.toInt(),
      isUrgent: o['urgency'] == 'urgent',
      signupCount: signupCount,
      mySignupId: my?['id'] as String?,
      mySignupStatus: my?['status'] as String?,
      genderPreference: o['gender_preference'] as String?,
      minAge: (o['min_age'] as num?)?.toInt(),
      maxAge: (o['max_age'] as num?)?.toInt(),
    );
  }

  Future<void> updateProfileEligibility({
    required String profileId,
    String? gender,
    String? dateOfBirth,
  }) async {
    await _client
        .from('profiles')
        .update({'gender': ?gender, 'date_of_birth': ?dateOfBirth})
        .eq('id', profileId);
  }
}
