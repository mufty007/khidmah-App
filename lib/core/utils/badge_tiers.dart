const kPointsPerHour = 100;

const _badgeTiers = [1000, 3000, 5000, 10000];

class BadgeProgress {
  const BadgeProgress({
    required this.nextTier,
    required this.pointsAway,
    required this.progress,
  });

  final int nextTier;
  final int pointsAway;
  final double progress;
}

BadgeProgress computeBadgeProgress(num rewardPoints) {
  final points = rewardPoints.toInt();
  final nextTier = _badgeTiers.firstWhere(
    (t) => t > points,
    orElse: () => _badgeTiers.last,
  );
  final previousTier = _badgeTiers
      .where((t) => t <= points)
      .fold(0, (prev, t) => t > prev ? t : prev);

  final range = nextTier - previousTier;
  final progress = range > 0
      ? ((points - previousTier) / range).clamp(0.0, 1.0)
      : 1.0;
  final away = (nextTier - points).clamp(0, nextTier);

  return BadgeProgress(
    nextTier: nextTier,
    pointsAway: away,
    progress: progress,
  );
}

String formatPoints(num points) {
  final n = points.toInt();
  if (n >= 1000) {
    return '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}';
  }
  return '$n';
}

const _levelNames = [
  'Newcomer',
  'Volunteer',
  'Contributor',
  'Helper',
  'Champion',
  'Leader',
  'Mentor',
  'Expert',
  'Master',
  'Legend',
];

int volunteerLevel(num points) =>
    ((points.toInt() / 750).floor() + 1).clamp(1, 10);

String volunteerLevelName(int level) =>
    _levelNames[(level - 1).clamp(0, _levelNames.length - 1)];

int pointsToNextLevel(num points) {
  final current = volunteerLevel(points);
  final nextThreshold = current * 750;
  return (nextThreshold - points.toInt()).clamp(0, nextThreshold);
}

double levelProgress(num points) {
  final level = volunteerLevel(points);
  final start = (level - 1) * 750;
  final end = level * 750;
  final range = end - start;
  if (range <= 0) return 1.0;
  return ((points.toInt() - start) / range).clamp(0.0, 1.0);
}
