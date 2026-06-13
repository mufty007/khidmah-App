import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/data/models/opportunity_models.dart';

enum DiscoverCardVariant { closingSoon, thisWeek }

class DiscoverOpportunityCard extends StatelessWidget {
  const DiscoverOpportunityCard({
    super.key,
    required this.opportunity,
    required this.variant,
    required this.onTap,
  });

  final OpportunityItem opportunity;
  final DiscoverCardVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = staffingRatio(opportunity);
    final points = computeOpportunityPoints(opportunity);
    final timeBadge = formatOpportunityTimeBadge(opportunity.startTime);
    final subtitle = formatOpportunitySubtitle(opportunity);
    final borderColor = variant == DiscoverCardVariant.closingSoon
        ? KhidmahColors.discoverOrange
        : KhidmahColors.cardBorder;
    final borderWidth = variant == DiscoverCardVariant.closingSoon ? 2.0 : 1.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        opportunity.title,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: KhidmahColors.discoverNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _TimeBadge(
                      label: timeBadge,
                      filled: variant == DiscoverCardVariant.closingSoon,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: KhidmahColors.discoverTextMuted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _PointsBadge(points: points),
                    if (ratio != null) ...[
                      const SizedBox(width: 12),
                      Expanded(child: _StaffingProgress(ratio: ratio, opportunity: opportunity)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  const _TimeBadge({required this.label, required this.filled});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? KhidmahColors.discoverBadgeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: filled
              ? KhidmahColors.discoverBadgeText
              : KhidmahColors.discoverNavy,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _PointsBadge extends StatelessWidget {
  const _PointsBadge({required this.points});

  final int points;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: KhidmahColors.discoverBadgeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '+$points pts',
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: KhidmahColors.discoverBadgeText,
        ),
      ),
    );
  }
}

class _StaffingProgress extends StatelessWidget {
  const _StaffingProgress({
    required this.ratio,
    required this.opportunity,
  });

  final double ratio;
  final OpportunityItem opportunity;

  @override
  Widget build(BuildContext context) {
    final needed = opportunity.volunteersNeeded!;
    final signed = opportunity.signupCount;
    final color = staffingProgressColor(ratio);

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: const Color(0xFFE8E8EC),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$signed/$needed',
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: KhidmahColors.discoverTextMuted,
          ),
        ),
      ],
    );
  }
}
