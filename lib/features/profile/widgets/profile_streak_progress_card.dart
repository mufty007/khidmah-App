import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/profile_display.dart';

class ProfileStreakProgressCard extends StatelessWidget {
  const ProfileStreakProgressCard({
    super.key,
    required this.level,
    required this.pointsToNext,
    required this.progress,
    required this.weekStreak,
  });

  final int level;
  final int pointsToNext;
  final double progress;
  final int weekStreak;

  @override
  Widget build(BuildContext context) {
    final nextLevel = level + 1;
    final nextName = journeyLevelName(nextLevel);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KhidmahColors.cardBorder.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: KhidmahColors.discoverOrange,
              ),
              const SizedBox(width: 6),
              Text(
                '$weekStreak-week streak',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  '$pointsToNext pts to Level $nextLevel • $nextName',
                  textAlign: TextAlign.end,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: KhidmahColors.discoverTextMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: KhidmahColors.profileProgressTrack,
              color: KhidmahColors.discoverOrange,
            ),
          ),
        ],
      ),
    );
  }
}
