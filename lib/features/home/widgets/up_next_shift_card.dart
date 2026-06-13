import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/shift_status.dart';
import 'package:khidmah/data/models/dashboard_models.dart';

class UpNextShiftCard extends StatelessWidget {
  const UpNextShiftCard({
    super.key,
    required this.shift,
    this.onTap,
  });

  final UpcomingShift shift;
  final VoidCallback? onTap;

  int _shiftPoints() {
    final hours =
        shift.effectiveEnd.difference(shift.effectiveStart).inMinutes / 60.0;
    return (hours * kPointsPerHour).round();
  }

  @override
  Widget build(BuildContext context) {
    final start = shift.effectiveStart;
    final status = getShiftStatus(shift);
    final statusLabel = _homeStatusLabel(shift, status.label);
    final location = shift.opportunity.location ?? '';
    final timeStr = DateFormat('h:mm a').format(start);
    final points = _shiftPoints();
    final metaParts = [
      timeStr,
      if (location.isNotEmpty) location,
      if (points > 0) '+$points pts',
    ];
    final meta = metaParts.join(' • ');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: KhidmahColors.cardBorder.withValues(alpha: 0.9),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _DateBlock(
                weekday: DateFormat('EEE').format(start).toUpperCase(),
                day: DateFormat('d').format(start),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shift.opportunity.title,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverNavy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: KhidmahColors.emerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: KhidmahColors.emerald,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _homeStatusLabel(UpcomingShift shift, String defaultLabel) {
    if (shift.status == 'confirmed' || shift.status == 'pending') {
      return 'SET';
    }
    return defaultLabel.toUpperCase();
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({
    required this.weekday,
    required this.day,
  });

  final String weekday;
  final String day;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      child: Column(
        children: [
          Text(
            weekday,
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: KhidmahColors.discoverTextMuted,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            day,
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: KhidmahColors.discoverNavy,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
