import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

class ShiftsRepository {
  ShiftsRepository(this._client, this._identity);

  final SupabaseClient _client;
  final VolunteerIdentityRepository _identity;
  RealtimeChannel? _hoursChannel;
  void Function()? _onHoursChange;
  Timer? _debounce;

  void subscribeHours(void Function() onChange) {
    _onHoursChange = onChange;
    _hoursChannel?.unsubscribe();
    _hoursChannel = _client
        .channel('volunteer-hours-realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'volunteer_signups',
          callback: (_) => _debounceRefetch(),
        )
        .subscribe();
  }

  void _debounceRefetch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _onHoursChange?.call();
    });
  }

  void dispose() {
    _debounce?.cancel();
    if (_hoursChannel != null) {
      _client.removeChannel(_hoursChannel!);
    }
  }

  Future<List<UpcomingShift>> fetchSignups() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    final res = await _client
        .from('volunteer_signups')
        .select('''
          id, checked_in_at, hours_logged, status, hours_status,
          occurrence_start_time, occurrence_end_time,
          opportunity:opportunities (
            id, title, location, start_time, end_time
          )
        ''')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .neq('status', 'cancelled')
        .order('occurrence_start_time', ascending: true);

    final list = <UpcomingShift>[];
    for (final row in res as List) {
      final map = row as Map<String, dynamic>;
      if (map['opportunity'] == null) continue;
      try {
        list.add(UpcomingShift.fromJson(map));
      } catch (_) {}
    }
    return list;
  }

  Future<void> checkIn(String signupId) async {
    await _client
        .from('volunteer_signups')
        .update({
          'checked_in_at': DateTime.now().toUtc().toIso8601String(),
          'status': 'confirmed',
        })
        .eq('id', signupId);
  }

  Future<void> checkOut(String signupId, double hours) async {
    await _client
        .from('volunteer_signups')
        .update({
          'hours_logged': hours,
          'hours_status': 'pending_approval',
          'status': 'completed',
        })
        .eq('id', signupId);
  }

  Future<Map<String, dynamic>?> fetchAvailability() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return null;
    return _client
        .from('volunteer_profiles')
        .select('id, availability, blackout_dates, goals')
        .eq('id', identity!.volunteerProfileId!)
        .maybeSingle();
  }

  Future<void> saveAvailabilityAndPreferences({
    required String volunteerProfileId,
    required Map<String, dynamic> availability,
    required Map<String, dynamic> goalsPatch,
    List<dynamic>? blackoutDates,
  }) async {
    final row = await _client
        .from('volunteer_profiles')
        .select('goals, blackout_dates')
        .eq('id', volunteerProfileId)
        .maybeSingle();

    final existingGoals =
        (row?['goals'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final mergedGoals = {...existingGoals, ...goalsPatch};

    await _client
        .from('volunteer_profiles')
        .update({
          'availability': availability,
          'goals': mergedGoals,
          'blackout_dates': ?blackoutDates,
        })
        .eq('id', volunteerProfileId);
  }

  Future<void> requestLeave({
    required String signupId,
    required String volunteerProfileId,
    required String reason,
  }) async {
    await _client.from('leave_requests').insert({
      'volunteer_signup_id': signupId,
      'volunteer_profile_id': volunteerProfileId,
      'reason': reason,
      'status': 'pending',
    });
  }

  Future<void> saveAvailability({
    required String volunteerProfileId,
    required Map<String, dynamic> availability,
    required List<dynamic> blackoutDates,
  }) async {
    await _client
        .from('volunteer_profiles')
        .update({'availability': availability, 'blackout_dates': blackoutDates})
        .eq('id', volunteerProfileId);
  }

  Future<List<Map<String, dynamic>>> fetchHoursRows() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    final signups = await _client
        .from('volunteer_signups')
        .select('''
          id, hours_logged, hours_status, checked_in_at, occurrence_start_time,
          opportunity:opportunities ( title, organizations ( name ) )
        ''')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .not('checked_in_at', 'is', null);

    return List<Map<String, dynamic>>.from(signups as List);
  }

  Future<List<Map<String, dynamic>>> fetchEvents() async {
    return List<Map<String, dynamic>>.from(
      await _client
          .from('events')
          .select('*')
          .eq('is_active', true)
          .gte('start_time', DateTime.now().toUtc().toIso8601String())
          .order('start_time'),
    );
  }

  Future<List<Map<String, dynamic>>> fetchMyRsvps(
    String volunteerProfileId,
  ) async {
    return List<Map<String, dynamic>>.from(
      await _client
          .from('event_rsvps')
          .select('id, event_id, status')
          .eq('volunteer_profile_id', volunteerProfileId),
    );
  }

  Future<void> rsvpEvent({
    required String eventId,
    required String volunteerProfileId,
    String? existingRsvpId,
    required String status,
  }) async {
    if (existingRsvpId != null) {
      await _client
          .from('event_rsvps')
          .update({'status': status})
          .eq('id', existingRsvpId);
    } else {
      await _client.from('event_rsvps').insert({
        'event_id': eventId,
        'volunteer_profile_id': volunteerProfileId,
        'status': status,
      });
    }
  }

  Future<List<Map<String, dynamic>>> fetchCalendarOpportunities(
    DateTime monthStart,
    DateTime monthEnd,
  ) async {
    return List<Map<String, dynamic>>.from(
      await _client
          .from('opportunities')
          .select('id, title, start_time, end_time, is_recurring, status')
          .eq('status', 'published')
          .gte('start_time', monthStart.toUtc().toIso8601String())
          .lte('start_time', monthEnd.toUtc().toIso8601String()),
    );
  }
}
