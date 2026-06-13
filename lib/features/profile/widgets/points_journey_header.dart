import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/home/widgets/islamic_pattern_painter.dart';
import 'package:khidmah/features/schedule/widgets/schedule_day_timeline.dart';

class PointsJourneyHeader extends StatelessWidget {
  const PointsJourneyHeader({
    super.key,
    required this.totalPoints,
    required this.level,
    required this.levelName,
    required this.pointsToNext,
    required this.progress,
    this.onBack,
  });

  final num totalPoints;
  final int level;
  final String levelName;
  final int pointsToNext;
  final double progress;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final nextLevel = level + 1;
    final nextName = volunteerLevelName(nextLevel.clamp(1, 10));

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: KhidmahColors.primary),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: IslamicPatternPainter(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onBack != null) ...[
                    TextButton.icon(
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: Text(
                        'Profile',
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR JOURNEY',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white54,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              formatPoints(totalPoints),
                              style: GoogleFonts.outfit(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'pts',
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: KhidmahColors.gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Level $level $levelName · $pointsToNext pts to Level $nextLevel $nextName',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: Colors.white60,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _LevelMilestoneTrack(
                          currentLevel: level,
                          progress: progress,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelMilestoneTrack extends StatelessWidget {
  const _LevelMilestoneTrack({
    required this.currentLevel,
    required this.progress,
  });

  final int currentLevel;
  final double progress;

  static const _visibleLevels = 5;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              height: 28,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: 14,
                    right: 14,
                    top: 13,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ((currentLevel - 1) + progress) /
                            (_visibleLevels - 1),
                        minHeight: 4,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(
                          KhidmahColors.gold,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(_visibleLevels, (i) {
                      final lvl = i + 1;
                      final isCurrent = lvl == currentLevel;
                      final isComplete = lvl < currentLevel;
                      return _MilestoneDot(
                        level: lvl,
                        isCurrent: isCurrent,
                        isComplete: isComplete,
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _MilestoneLabel(
              label: 'NEW',
              align: Alignment.centerLeft,
              width: 48,
            ),
            const Spacer(),
            _MilestoneLabel(
              label: volunteerLevelName(currentLevel).toUpperCase(),
              align: Alignment.center,
              width: 80,
            ),
            const Spacer(),
            _MilestoneLabel(
              label: volunteerLevelName(
                (currentLevel + 1).clamp(1, 10),
              ).toUpperCase(),
              align: Alignment.centerRight,
              width: 48,
            ),
          ],
        ),
      ],
    );
  }
}

class _MilestoneDot extends StatelessWidget {
  const _MilestoneDot({
    required this.level,
    required this.isCurrent,
    required this.isComplete,
  });

  final int level;
  final bool isCurrent;
  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    final filled = isComplete || isCurrent;
    return Container(
      width: isCurrent ? 28 : 24,
      height: isCurrent ? 28 : 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled
            ? KhidmahColors.gold
            : KhidmahColors.primary.withValues(alpha: 0.5),
        border: isCurrent
            ? Border.all(color: Colors.white, width: 3)
            : Border.all(
                color: filled ? KhidmahColors.gold : Colors.white24,
                width: 2,
              ),
      ),
      child: Text(
        '$level',
        style: GoogleFonts.outfit(
          fontSize: isCurrent ? 11 : 10,
          fontWeight: FontWeight.w800,
          color: filled ? KhidmahColors.primary : Colors.white54,
        ),
      ),
    );
  }
}

class _MilestoneLabel extends StatelessWidget {
  const _MilestoneLabel({
    required this.label,
    required this.align,
    required this.width,
  });

  final String label;
  final Alignment align;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Align(
        alignment: align,
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: Colors.white54,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

enum PointsHistoryPeriod { thisMonth, thisWeek, allTime }

extension PointsHistoryPeriodLabel on PointsHistoryPeriod {
  String get label => switch (this) {
        PointsHistoryPeriod.thisMonth => 'This month',
        PointsHistoryPeriod.thisWeek => 'This week',
        PointsHistoryPeriod.allTime => 'All time',
      };
}

List<Map<String, dynamic>> filterPointsHistory(
  List<Map<String, dynamic>> history,
  PointsHistoryPeriod period,
) {
  if (period == PointsHistoryPeriod.allTime) return history;

  final now = DateTime.now();
  final cutoff = period == PointsHistoryPeriod.thisMonth
      ? DateTime(now.year, now.month)
      : startOfWeekSunday(now);

  return history.where((h) {
    final raw = h['created_at'] as String?;
    if (raw == null) return false;
    return !DateTime.parse(raw).isBefore(cutoff);
  }).toList();
}

class PointsHistoryEntry {
  const PointsHistoryEntry({
    required this.date,
    required this.title,
    this.subtitle,
    required this.points,
  });

  final DateTime date;
  final String title;
  final String? subtitle;
  final int points;

  factory PointsHistoryEntry.fromMap(Map<String, dynamic> map) {
    final pts = (map['points'] as num?)?.toInt() ?? 0;
    final reason = map['reason'] as String? ?? 'Points';
    final date = DateTime.parse(map['created_at'] as String);
    final metadata = map['metadata'];

    String title = reason;
    String? subtitle;

    if (metadata is Map<String, dynamic>) {
      final hours = metadata['hours'] ?? metadata['hours_logged'];
      if (hours != null) {
        final h = (hours as num).toDouble();
        subtitle = h == h.roundToDouble()
            ? '${h.toInt()}h served'
            : '${h.toStringAsFixed(1)}h served';
      }
    }

    if (subtitle == null && reason.contains(' · ')) {
      final parts = reason.split(' · ');
      if (parts.first.toLowerCase().contains('streak')) {
        title = reason;
      } else {
        title = parts.first;
        subtitle = parts.sublist(1).join(' · ');
      }
    }

    return PointsHistoryEntry(
      date: date,
      title: title,
      subtitle: subtitle,
      points: pts,
    );
  }

  String get shortDate => DateFormat('MMM d').format(date);
}
