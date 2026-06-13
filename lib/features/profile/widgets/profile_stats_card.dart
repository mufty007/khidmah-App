import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';

class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard({
    super.key,
    required this.points,
    required this.shifts,
    required this.hours,
  });

  final num points;
  final int shifts;
  final double hours;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 18),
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
      child: Row(
        children: [
          Expanded(
            child: _StatColumn(
              value: formatPoints(points),
              label: 'points',
            ),
          ),
          Container(width: 1, height: 40, color: KhidmahColors.cardBorder),
          Expanded(
            child: _StatColumn(value: '$shifts', label: 'shifts'),
          ),
          Container(width: 1, height: 40, color: KhidmahColors.cardBorder),
          Expanded(
            child: _StatColumn(
              value: hours.toStringAsFixed(1),
              label: 'hours',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: KhidmahColors.discoverNavy,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            color: KhidmahColors.discoverTextMuted,
          ),
        ),
      ],
    );
  }
}
