import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/models/dashboard_models.dart';

class VolunteerDashboardRepository {
  VolunteerDashboardRepository(this._client);

  final SupabaseClient _client;
  RealtimeChannel? _channel;
  void Function()? _onRealtimeChange;
  Timer? _debounce;

  void subscribe(void Function() onChange) {
    _onRealtimeChange = onChange;
    _channel?.unsubscribe();
    _channel = _client
        .channel('volunteer-dashboard-signups')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'volunteer_signups',
          callback: (_) => _scheduleRefetch(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'volunteer_profiles',
          callback: (_) => _scheduleRefetch(),
        )
        .subscribe();
  }

  void _scheduleRefetch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _onRealtimeChange?.call();
    });
  }

  void dispose() {
    _debounce?.cancel();
    if (_channel != null) {
      _client.removeChannel(_channel!);
      _channel = null;
    }
  }

  Future<DashboardData> fetch() async {
    const defaultData = DashboardData.empty;

    final user = _client.auth.currentUser;
    if (user == null) return defaultData;

    final metadata = user.userMetadata;
    final firstName =
        (metadata?['full_name'] as String?)?.split(' ').firstOrNull ?? '';
    final userName = firstName.isNotEmpty ? firstName : '';

    final profileRes = await _client
        .from('profiles')
        .select('id, full_name')
        .eq('user_id', user.id)
        .maybeSingle();

    if (profileRes == null) {
      return DashboardData(
        upcomingShifts: const [],
        stats: VolunteerStats.zero,
        userName: _nameFromProfile(null, userName, user),
        volunteerProfileId: null,
        rewardPoints: 0,
        currentStreak: 0,
      );
    }

    final profileId = profileRes['id'] as String;
    final displayName = _nameFromProfile(profileRes, userName, user);

    final volProfile = await _client
        .from('volunteer_profiles')
        .select('id, total_hours, reward_points, current_streak')
        .eq('profile_id', profileId)
        .maybeSingle();

    if (volProfile == null) {
      return DashboardData(
        upcomingShifts: const [],
        stats: VolunteerStats.zero,
        userName: displayName,
        volunteerProfileId: null,
        rewardPoints: 0,
        currentStreak: 0,
      );
    }

    final volunteerProfileId = volProfile['id'] as String;
    final totalHours = (volProfile['total_hours'] as num?)?.toDouble() ?? 0;
    final rewardPoints = volProfile['reward_points'] as num? ?? 0;
    final currentStreak = (volProfile['current_streak'] as num?)?.toInt() ?? 0;

    final signupsRes = await _client
        .from('volunteer_signups')
        .select('''
          id,
          checked_in_at,
          hours_logged,
          status,
          hours_status,
          occurrence_start_time,
          occurrence_end_time,
          opportunity:opportunities (
            id, title, location, start_time, end_time
          )
        ''')
        .eq('volunteer_profile_id', volunteerProfileId)
        .order('occurrence_start_time', ascending: true);

    final now = DateTime.now();
    final validSignups = <UpcomingShift>[];

    for (final row in signupsRes as List) {
      final map = row as Map<String, dynamic>;
      if (map['opportunity'] == null) continue;
      try {
        validSignups.add(UpcomingShift.fromJson(map));
      } catch (_) {
        continue;
      }
    }

    final upcomingAll =
        validSignups
            .where(
              (s) => s.effectiveEnd.isAfter(now) && s.status != 'cancelled',
            )
            .toList()
          ..sort((a, b) => a.effectiveStart.compareTo(b.effectiveStart));

    // Served shifts only: a past signup that was cancelled or never worked
    // must not count toward shift badges and totals.
    final completed = validSignups
        .where(
          (s) =>
              s.status != 'cancelled' &&
              (s.status == 'completed' || (s.hoursLogged ?? 0) > 0),
        )
        .length;

    final pendingApproval = validSignups
        .where((s) => s.hoursStatus == 'pending_approval')
        .length;

    final staffingCallout = await _fetchStaffingCallout(volunteerProfileId);

    return DashboardData(
      upcomingShifts: upcomingAll.take(5).toList(),
      stats: VolunteerStats(
        upcomingShifts: upcomingAll.length,
        completedShifts: completed,
        totalHours: (totalHours * 100).round() / 100,
        pendingApproval: pendingApproval,
      ),
      userName: displayName,
      volunteerProfileId: volunteerProfileId,
      rewardPoints: rewardPoints,
      currentStreak: currentStreak,
      staffingCallout: staffingCallout,
    );
  }

  Future<StaffingCallout?> _fetchStaffingCallout(
    String volunteerProfileId,
  ) async {
    final oppsRes = await _client
        .from('opportunities')
        .select(
          'id, title, location, start_time, end_time, volunteers_needed, urgency',
        )
        .eq('status', 'published')
        .order('start_time');

    final opps = List<Map<String, dynamic>>.from(oppsRes as List);
    if (opps.isEmpty) return null;

    final oppIds = opps.map((o) => o['id'] as String).toList();

    final countsRes = await _client.rpc(
      'get_opportunity_signup_counts',
      params: {'opportunity_ids': oppIds},
    );
    final counts = <String, int>{};
    for (final row in List<Map<String, dynamic>>.from(countsRes as List)) {
      counts[row['opportunity_id'] as String] =
          (row['signup_count'] as num?)?.toInt() ?? 0;
    }

    final mySignups = await _client
        .from('volunteer_signups')
        .select('opportunity_id')
        .eq('volunteer_profile_id', volunteerProfileId)
        .inFilter('status', ['pending', 'confirmed']);
    final signedUpIds = (mySignups as List)
        .map((s) => s['opportunity_id'] as String)
        .toSet();

    final now = DateTime.now();
    StaffingCallout? best;
    var bestScore = -1;

    for (final o in opps) {
      final id = o['id'] as String;
      if (signedUpIds.contains(id)) continue;

      final end = DateTime.parse(o['end_time'] as String);
      if (end.isBefore(now)) continue;

      final needed = (o['volunteers_needed'] as num?)?.toInt();
      if (needed == null || needed <= 0) continue;

      final signupCount = counts[id] ?? 0;
      final remaining = needed - signupCount;
      if (remaining <= 0) continue;

      final isUrgent = o['urgency'] == 'urgent';
      final score = (isUrgent ? 1000 : 0) + remaining;
      if (score > bestScore) {
        bestScore = score;
        best = StaffingCallout(
          opportunityId: id,
          title: o['title'] as String? ?? 'Opportunity',
          location: o['location'] as String?,
          startTime: DateTime.parse(o['start_time'] as String),
          spotsRemaining: remaining,
        );
      }
    }

    return best;
  }

  String _nameFromProfile(
    Map<String, dynamic>? profile,
    String fallback,
    User user,
  ) {
    final full = profile?['full_name'] as String?;
    if (full != null && full.trim().isNotEmpty) {
      return full.trim().split(' ').first;
    }
    if (fallback.isNotEmpty) return fallback;
    final meta = user.userMetadata?['full_name'] as String?;
    if (meta != null && meta.trim().isNotEmpty) {
      return meta.trim().split(' ').first;
    }
    return user.email?.split('@').first ?? '';
  }
}
