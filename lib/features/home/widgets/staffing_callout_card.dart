import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';

class StaffingCalloutCard extends StatelessWidget {
  const StaffingCalloutCard({
    super.key,
    required this.callout,
    required this.onTap,
  });

  final StaffingCallout callout;
  final VoidCallback onTap;

  static const _cardBg = Color(0xFFFFF8E7);
  static const _borderColor = Color(0xFFF9E4A8);

  @override
  Widget build(BuildContext context) {
    final start = callout.startTime;
    final dayLabel = DateFormat('EEE').format(start);
    final timeLabel = DateFormat('h a').format(start);
    final location = callout.location ?? '';

    return Material(
      color: _cardBg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: KhidmahColors.gold.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    '🤲',
                    style: TextStyle(fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${callout.title} needs ${callout.spotsRemaining} more',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverNavy,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        '$dayLabel $timeLabel',
                        if (location.isNotEmpty) location,
                      ].join(' • '),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: KhidmahColors.discoverTextMuted.withValues(alpha: 0.55),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
