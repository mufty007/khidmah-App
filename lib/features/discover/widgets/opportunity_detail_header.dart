import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/home/widgets/islamic_pattern_painter.dart';

class OpportunityDetailHeader extends StatelessWidget {
  const OpportunityDetailHeader({
    super.key,
    required this.opportunity,
    required this.onBack,
  });

  final OpportunityItem opportunity;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final points = computeOpportunityPoints(opportunity);
    final chips = <String>[
      formatOpportunityDateChip(opportunity.startTime),
      formatOpportunityTimeRangeChip(opportunity.startTime, opportunity.endTime),
      if (hasMaghribContext(opportunity)) 'Ends before Maghrib',
    ];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: KhidmahColors.discoverNavy,
      ),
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: onBack,
                        icon: const Icon(
                          Icons.chevron_left,
                          color: Colors.white,
                          size: 22,
                        ),
                        label: Text(
                          'Back',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: KhidmahColors.discoverOrange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '+$points pts',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (opportunity.departmentName != null &&
                      opportunity.departmentName!.isNotEmpty)
                    Text(
                      opportunity.departmentName!.toUpperCase(),
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                        color: Colors.white54,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    opportunity.title,
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: chips
                        .map(
                          (label) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              label,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                        .toList(),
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
