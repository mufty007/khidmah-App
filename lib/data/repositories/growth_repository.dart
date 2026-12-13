import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:khidmah/data/repositories/volunteer_identity_repository.dart';

class GrowthGoalsData {
  const GrowthGoalsData({
    required this.monthlyHoursGoal,
    required this.weeklyShiftsGoal,
    required this.monthlyHoursProgress,
    required this.weeklyShiftsProgress,
    required this.currentStreak,
    required this.longestStreak,
    required this.volunteerProfileId,
  });

  final int monthlyHoursGoal;
  final int weeklyShiftsGoal;
  final double monthlyHoursProgress;
  final int weeklyShiftsProgress;
  final int currentStreak;
  final int longestStreak;
  final String volunteerProfileId;
}

class RewardsData {
  const RewardsData({
    required this.points,
    required this.catalog,
    required this.redemptions,
  });

  final num points;
  final List<Map<String, dynamic>> catalog;
  final List<Map<String, dynamic>> redemptions;
}

class PointsData {
  const PointsData({required this.totalPoints, required this.history});

  final num totalPoints;
  final List<Map<String, dynamic>> history;
}

class GrowthRepository {
  GrowthRepository(this._client, this._identity);

  final SupabaseClient _client;
  final VolunteerIdentityRepository _identity;

  Future<GrowthGoalsData> fetchGoals() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) {
      throw Exception('No volunteer profile');
    }

    final vp = await _client
        .from('volunteer_profiles')
        .select('id, goals, current_streak, longest_streak')
        .eq('id', identity!.volunteerProfileId!)
        .single();

    final goals = vp['goals'] as Map<String, dynamic>? ?? {};
    final monthStart = DateTime(DateTime.now().year, DateTime.now().month);
    final weekStart = DateTime.now().subtract(
      Duration(days: DateTime.now().weekday - 1),
    );

    final hoursSignups = await _client
        .from('volunteer_signups')
        .select('hours_logged')
        .eq('volunteer_profile_id', identity.volunteerProfileId!)
        .eq('hours_status', 'approved')
        .gte('created_at', monthStart.toUtc().toIso8601String());

    final shiftSignups = await _client
        .from('volunteer_signups')
        .select('id')
        .eq('volunteer_profile_id', identity.volunteerProfileId!)
        .inFilter('status', ['confirmed', 'completed'])
        .gte('created_at', weekStart.toUtc().toIso8601String());

    final hoursProgress = (hoursSignups as List).fold<double>(
      0,
      (s, r) => s + ((r['hours_logged'] as num?)?.toDouble() ?? 0),
    );

    return GrowthGoalsData(
      monthlyHoursGoal: (goals['monthly_hours'] as num?)?.toInt() ?? 10,
      weeklyShiftsGoal: (goals['weekly_shifts'] as num?)?.toInt() ?? 2,
      monthlyHoursProgress: hoursProgress,
      weeklyShiftsProgress: (shiftSignups as List).length,
      currentStreak: (vp['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (vp['longest_streak'] as num?)?.toInt() ?? 0,
      volunteerProfileId: identity.volunteerProfileId!,
    );
  }

  Future<void> saveGoals({
    required String volunteerProfileId,
    required int monthlyHours,
    required int weeklyShifts,
  }) async {
    await _client
        .from('volunteer_profiles')
        .update({
          'goals': {
            'monthly_hours': monthlyHours,
            'weekly_shifts': weeklyShifts,
          },
        })
        .eq('id', volunteerProfileId);
  }

  Future<List<Map<String, dynamic>>> fetchKudos() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    final kudos = await _client
        .from('volunteer_kudos')
        .select('id, category, message, created_at, given_by')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .order('created_at', ascending: false)
        .limit(50);

    final list = List<Map<String, dynamic>>.from(kudos as List);
    final giverIds = list
        .map((k) => k['given_by'] as String?)
        .whereType<String>()
        .toSet()
        .toList();

    if (giverIds.isEmpty) return list;

    final profiles = await _client
        .from('profiles')
        .select('user_id, full_name')
        .inFilter('user_id', giverIds);

    final nameMap = {
      for (final p in List<Map<String, dynamic>>.from(profiles as List))
        p['user_id'] as String: p['full_name'] as String? ?? 'Staff',
    };

    return list.map((k) {
      return {...k, 'giver_name': nameMap[k['given_by']] ?? 'Staff'};
    }).toList();
  }

  Future<RewardsData> fetchRewards() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) {
      return const RewardsData(points: 0, catalog: [], redemptions: []);
    }

    final vp = await _client
        .from('volunteer_profiles')
        .select('reward_points')
        .eq('id', identity!.volunteerProfileId!)
        .maybeSingle();

    final points = vp?['reward_points'] as num? ?? 0;

    final orgs = await _client
        .from('organization_volunteers')
        .select('organization_id')
        .eq('volunteer_profile_id', identity.volunteerProfileId!)
        .eq('status', 'active');

    final orgIds = (orgs as List)
        .map((o) => o['organization_id'] as String)
        .toList();

    List<Map<String, dynamic>> catalog = [];
    if (orgIds.isNotEmpty) {
      try {
        catalog = List<Map<String, dynamic>>.from(
          await _client
              .from('rewards_catalog')
              .select('*, organizations ( name )')
              .inFilter('organization_id', orgIds)
              .eq('is_active', true),
        );
      } catch (_) {
        catalog = [];
      }
    }

    if (catalog.isNotEmpty) {
      catalog.sort(
        (a, b) => ((a['points_required'] as num?) ?? 0).compareTo(
          (b['points_required'] as num?) ?? 0,
        ),
      );
    }

    List<Map<String, dynamic>> redemptions = [];
    try {
      redemptions = List<Map<String, dynamic>>.from(
        await _client
            .from('reward_redemptions')
            .select('*, rewards_catalog ( name, points_required )')
            .eq('volunteer_profile_id', identity.volunteerProfileId!)
            .order('created_at', ascending: false)
            .limit(20),
      );
    } catch (_) {
      redemptions = [];
    }

    return RewardsData(
      points: points,
      catalog: catalog,
      redemptions: redemptions,
    );
  }

  Future<void> redeemReward({
    required String rewardId,
    required String organizationId,
    required int pointsCost,
    required String volunteerProfileId,
  }) async {
    await _client.from('reward_redemptions').insert({
      'volunteer_profile_id': volunteerProfileId,
      'reward_id': rewardId,
      'organization_id': organizationId,
      'points_spent': pointsCost,
      'status': 'pending',
    });

    final vp = await _client
        .from('volunteer_profiles')
        .select('reward_points')
        .eq('id', volunteerProfileId)
        .single();

    final current = (vp['reward_points'] as num?) ?? 0;
    await _client
        .from('volunteer_profiles')
        .update({'reward_points': current - pointsCost})
        .eq('id', volunteerProfileId);
  }

  Future<PointsData> fetchPoints() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) {
      return const PointsData(totalPoints: 0, history: []);
    }

    final vp = await _client
        .from('volunteer_profiles')
        .select('reward_points')
        .eq('id', identity!.volunteerProfileId!)
        .single();

    final history = List<Map<String, dynamic>>.from(
      await _client
          .from('points_history')
          .select('*, organizations ( name )')
          .eq('volunteer_profile_id', identity.volunteerProfileId!)
          .order('created_at', ascending: false)
          .limit(50),
    );

    return PointsData(
      totalPoints: vp['reward_points'] as num? ?? 0,
      history: history,
    );
  }

  Future<List<Map<String, dynamic>>> fetchCertificates() async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];

    return List<Map<String, dynamic>>.from(
      await _client
          .from('volunteer_certificates')
          .select('*, organizations ( name )')
          .eq('volunteer_profile_id', identity!.volunteerProfileId!)
          .order('generated_at', ascending: false),
    );
  }

  Future<void> requestCertificate({
    required String organizationId,
    required String volunteerName,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    final admins = await _client
        .from('user_roles')
        .select('user_id')
        .eq('organization_id', organizationId)
        .eq('role', 'admin');

    for (final row in List<Map<String, dynamic>>.from(admins as List)) {
      await _client.from('notifications').insert({
        'user_id': row['user_id'],
        'title': 'Certificate Request',
        'message': '$volunteerName has requested a volunteer certificate.',
        'type': 'certificate_request',
        'organization_id': organizationId,
        'link': '/admin/certificates',
      });
    }
  }

  Future<List<Map<String, dynamic>>> fetchLeaderboard({
    String? organizationId,
  }) async {
    final identity = await _identity.fetch();
    if (identity?.volunteerProfileId == null) return [];
    if (organizationId != null) {
      final res = await _client.rpc(
        'get_leaderboard',
        params: {
          'org_ids': [organizationId],
        },
      );
      return List<Map<String, dynamic>>.from(res as List);
    }

    final orgs = await _client
        .from('organization_volunteers')
        .select('organization_id')
        .eq('volunteer_profile_id', identity!.volunteerProfileId!)
        .eq('status', 'active');

    final orgIds = (orgs as List)
        .map((o) => o['organization_id'] as String)
        .toList();
    if (orgIds.isEmpty) return [];

    final res = await _client.rpc(
      'get_leaderboard',
      params: {'org_ids': orgIds},
    );
    return List<Map<String, dynamic>>.from(res as List);
  }

  /// Fellow active volunteers in the user's organizations.
  Future<List<Teammate>> fetchTeammates() async {
    final identity = await _identity.fetch();
    final me = identity?.volunteerProfileId;
    if (me == null) return [];
    final orgIds = List<Map<String, dynamic>>.from(
      await _client
              .from('organization_volunteers')
              .select('organization_id')
              .eq('volunteer_profile_id', me)
              .eq('status', 'active')
          as List,
    ).map((o) => o['organization_id'] as String).toList();
    if (orgIds.isEmpty) return [];

    final rows = List<Map<String, dynamic>>.from(
      await _client
              .from('organization_volunteers')
              .select('''
                organization_id,
                volunteer_profiles!inner (
                  id,
                  profiles:profile_id ( full_name, avatar_url )
                )
              ''')
              .inFilter('organization_id', orgIds)
              .eq('status', 'active')
          as List,
    );
    final seen = <String>{};
    final out = <Teammate>[];
    for (final r in rows) {
      final vp = r['volunteer_profiles'] as Map<String, dynamic>?;
      final id = vp?['id'] as String?;
      if (id == null || id == me || !seen.add(id)) continue;
      final profile = vp?['profiles'] as Map<String, dynamic>?;
      out.add(
        Teammate(
          volunteerProfileId: id,
          organizationId: r['organization_id'] as String,
          fullName: profile?['full_name'] as String? ?? 'Volunteer',
          avatarUrl: profile?['avatar_url'] as String?,
        ),
      );
    }
    out.sort((a, b) => a.fullName.compareTo(b.fullName));
    return out;
  }

  /// Records kudos for a teammate and notifies them.
  Future<void> sendKudos({
    required Teammate to,
    required String category,
    String? message,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');
    final text = message?.trim();
    await _client.from('volunteer_kudos').insert({
      'volunteer_profile_id': to.volunteerProfileId,
      'organization_id': to.organizationId,
      'given_by': user.id,
      'category': category,
      'message': (text == null || text.isEmpty) ? null : text,
    });
    try {
      final vp = await _client
          .from('volunteer_profiles')
          .select('profiles:profile_id(user_id)')
          .eq('id', to.volunteerProfileId)
          .maybeSingle();
      final profiles = vp?['profiles'];
      final userId = profiles is Map ? profiles['user_id'] as String? : null;
      if (userId != null) {
        await _client.from('notifications').insert({
          'user_id': userId,
          'organization_id': to.organizationId,
          'type': 'kudos',
          'title': 'You received kudos!',
          'message': (text == null || text.isEmpty)
              ? 'A teammate recognized your service.'
              : '"$text"',
          'link': '/volunteer/growth/kudos',
        });
      }
    } catch (_) {
      // The kudos itself is saved; the notification is best-effort.
    }
  }

  /// How many kudos the user has given, or null when not visible.
  Future<int?> fetchKudosGivenCount() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    try {
      final rows = await _client
          .from('volunteer_kudos')
          .select('id')
          .eq('given_by', user.id);
      return (rows as List).length;
    } catch (_) {
      return null;
    }
  }
}

class Teammate {
  const Teammate({
    required this.volunteerProfileId,
    required this.organizationId,
    required this.fullName,
    this.avatarUrl,
  });
  final String volunteerProfileId;
  final String organizationId;
  final String fullName;
  final String? avatarUrl;
}
