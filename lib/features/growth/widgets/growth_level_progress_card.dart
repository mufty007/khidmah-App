import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';

/// Five-step level track shown on the Points tab (mockup white card).
class GrowthLevelProgressCard extends StatelessWidget {
  const GrowthLevelProgressCard({
    super.key,
    required this.level,
    required this.levelName,
    required this.pointsToNext,
    required this.progress,
  });

  final int level;
  final String levelName;
  final int pointsToNext;
  final double progress;

  static const _visibleLevels = 5;
  static const _journeyLabels = [
    'NEW',
    'FRIEND',
    'REGULAR',
    'HELPER',
    'GUIDE',
  ];

  @override
  Widget build(BuildContext context) {
    final nextLevel = (level + 1).clamp(1, _visibleLevels);
    final nextName = volunteerLevelName(nextLevel);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KhidmahColors.cardBorder.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'LEVEL $level • ${levelName.toUpperCase()}',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.discoverTextMuted,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  '$pointsToNext pts to Level $nextLevel • $nextName',
                  textAlign: TextAlign.end,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 28,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  left: 14,
                  right: 14,
                  top: 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: ((level - 1) + progress) / (_visibleLevels - 1),
                      minHeight: 4,
                      backgroundColor: KhidmahColors.profileProgressTrack,
                      color: KhidmahColors.discoverOrange,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_visibleLevels, (i) {
                    final lvl = i + 1;
                    return _MilestoneDot(
                      level: lvl,
                      isCurrent: lvl == level,
                      isComplete: lvl < level,
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_visibleLevels, (i) {
              final lbl = _journeyLabels[i];
              final isCurrent = i + 1 == level;
              return Text(
                lbl,
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: isCurrent
                      ? KhidmahColors.discoverNavy
                      : KhidmahColors.discoverTextMuted,
                  letterSpacing: 0.3,
                ),
              );
            }),
          ),
        ],
      ),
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
            ? KhidmahColors.discoverOrange
            : KhidmahColors.profileProgressTrack,
        border: isCurrent
            ? Border.all(color: KhidmahColors.discoverOrange, width: 3)
            : null,
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: KhidmahColors.discoverOrange.withValues(alpha: 0.35),
                  blurRadius: 0,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Text(
        '$level',
        style: GoogleFonts.outfit(
          fontSize: isCurrent ? 11 : 10,
          fontWeight: FontWeight.w800,
          color: filled ? KhidmahColors.growthHeroBg : KhidmahColors.discoverTextMuted,
        ),
      ),
    );
  }
}
