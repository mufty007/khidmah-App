import 'package:flutter/material.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';

/// A badge on the Profile / Achievements screens, computed from real
/// activity (shifts, hours, streak, kudos, organizations, certificates).
class Achievement {
  const Achievement({
    required this.title,
    required this.detail,
    required this.icon,
    required this.earned,
    this.progress = 0,
  });

  final String title;
  final String detail;
  final IconData icon;
  final bool earned;

  /// 0–1 progress towards a locked badge.
  final double progress;
}

String _plural(num n, String one, [String? many]) =>
    '${n % 1 == 0 ? n.toInt() : n.toStringAsFixed(1)} ${n == 1 ? one : (many ?? '${one}s')}';

Achievement _count(
  String title,
  IconData icon,
  num have,
  num need,
  String unit, [
  String? units,
]) {
  final earned = have >= need;
  return Achievement(
    title: title,
    icon: icon,
    earned: earned,
    progress: need == 0 ? 1 : (have / need).clamp(0, 1).toDouble(),
    detail: earned
        ? _plural(need, unit, units)
        : '${have % 1 == 0 ? have.toInt() : have.toStringAsFixed(1)} / ${_plural(need, unit, units)}',
  );
}

List<Achievement> computeAchievements({
  required int shifts,
  required double hours,
  required num points,
  required int streak,
  required int kudos,
  required int organizations,
  required int certificates,
}) {
  final level = volunteerLevel(points);
  return [
    _count('First Shift', Icons.flag_rounded, shifts, 1, 'shift'),
    _count('Regular', Icons.event_repeat_rounded, shifts, 10, 'shift'),
    _count('Dedicated', Icons.volunteer_activism_rounded, shifts, 25, 'shift'),
    _count('100 Club', Icons.military_tech_rounded, shifts, 100, 'shift'),
    _count('10 Hours', Icons.schedule_rounded, hours, 10, 'hour'),
    _count('50 Hours', Icons.hourglass_bottom_rounded, hours, 50, 'hour'),
    _count('On a Roll', Icons.local_fire_department_rounded, streak, 4, 'week'),
    _count('Unstoppable', Icons.whatshot_rounded, streak, 8, 'week'),
    _count('Appreciated', Icons.favorite_rounded, kudos, 1, 'kudos', 'kudos'),
    Achievement(
      title: 'Team Player',
      icon: Icons.groups_rounded,
      earned: organizations > 0,
      progress: organizations > 0 ? 1 : 0,
      detail: organizations > 0
          ? 'Joined an organization'
          : 'Join an organization',
    ),
    _count(
      'Certified',
      Icons.workspace_premium_rounded,
      certificates,
      1,
      'certificate',
    ),
    Achievement(
      title: 'Level ${level + 1}',
      icon: Icons.star_rounded,
      earned: false,
      progress: levelProgress(points),
      detail: '${formatPoints(pointsToNextLevel(points))} pts to go',
    ),
  ];
}
