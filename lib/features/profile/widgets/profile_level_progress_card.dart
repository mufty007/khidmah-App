import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class ProfileLevelProgressCard extends StatelessWidget {
  const ProfileLevelProgressCard({
    super.key,
    required this.level,
    required this.levelName,
    required this.pointsToNext,
    required this.progress,
    required this.completedShifts,
    required this.totalHours,
    required this.weekStreak,
  });

  final int level;
  final String levelName;
  final int pointsToNext;
  final double progress;
  final int completedShifts;
  final double totalHours;
  final int weekStreak;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KhidmahColors.cardBorder.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
              Text(
                '$pointsToNext pts to Level ${level + 1}',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: KhidmahColors.profileProgressTrack,
              color: KhidmahColors.discoverOrange,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                '$completedShifts shifts',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: KhidmahColors.discoverTextMuted,
                ),
              ),
              const SizedBox(width: 18),
              Text(
                '${totalHours.toStringAsFixed(1)} hours',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: KhidmahColors.discoverTextMuted,
                ),
              ),
              const SizedBox(width: 18),
              const Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: KhidmahColors.discoverOrange,
              ),
              const SizedBox(width: 4),
              Text(
                '$weekStreak-wk streak',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
