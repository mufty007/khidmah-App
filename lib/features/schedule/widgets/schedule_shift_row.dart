import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/models/dashboard_models.dart';

class ScheduleShiftStatus {
  const ScheduleShiftStatus({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
}

ScheduleShiftStatus scheduleSignupStatus(UpcomingShift shift) {
  final status = shift.status?.toLowerCase() ?? '';
  if (status == 'confirmed') {
    return ScheduleShiftStatus(
      label: 'CONFIRMED',
      backgroundColor: KhidmahColors.emerald.withValues(alpha: 0.12),
      textColor: KhidmahColors.emerald,
    );
  }
  if (status == 'pending') {
    return ScheduleShiftStatus(
      label: 'PENDING',
      backgroundColor: KhidmahColors.amber.withValues(alpha: 0.15),
      textColor: KhidmahColors.amber,
    );
  }
  if (status == 'waitlisted' || status == 'waitlist') {
    return ScheduleShiftStatus(
      label: 'WAITLIST',
      backgroundColor: const Color(0xFF6B46C1).withValues(alpha: 0.12),
      textColor: const Color(0xFF6B46C1),
    );
  }
  return ScheduleShiftStatus(
    label: status.isEmpty ? 'UPCOMING' : status.toUpperCase(),
    backgroundColor: KhidmahColors.primary.withValues(alpha: 0.08),
    textColor: KhidmahColors.primary,
  );
}

int estimateShiftPoints(UpcomingShift shift) {
  final hours = shiftDurationHours(shift);
  return (hours * kPointsPerHour).round();
}

double shiftDurationHours(UpcomingShift shift) {
  if (shift.hoursLogged != null && shift.hoursLogged! > 0) {
    return shift.hoursLogged!.toDouble();
  }
  final minutes =
      shift.effectiveEnd.difference(shift.effectiveStart).inMinutes;
  return minutes / 60.0;
}

String formatShiftTimeRange(UpcomingShift shift) {
  final start = shift.effectiveStart;
  final end = shift.effectiveEnd;
  return '${DateFormat('h:mm').format(start)} – ${DateFormat('h:mm a').format(end)}';
}

class ScheduleShiftRow extends StatelessWidget {
  const ScheduleShiftRow({
    super.key,
    required this.shift,
    required this.isPast,
    this.onTap,
  });

  final UpcomingShift shift;
  final bool isPast;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final start = shift.effectiveStart;
    final location = shift.opportunity.location ?? '';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScheduleDateColumn(
              day: DateFormat('d').format(start),
              weekday: DateFormat('EEE').format(start).toUpperCase(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shift.opportunity.title,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.primary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isPast ? _pastMeta(location) : _upcomingMeta(location),
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: KhidmahColors.muted,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isPast)
              Text(
                '+${estimateShiftPoints(shift)}',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.emerald,
                ),
              )
            else
              _StatusBadge(status: scheduleSignupStatus(shift)),
          ],
        ),
      ),
    );
  }

  String _upcomingMeta(String location) {
    final parts = [
      formatShiftTimeRange(shift),
      if (location.isNotEmpty) location,
      '+${estimateShiftPoints(shift)} pts',
    ];
    return parts.join(' · ');
  }

  String _pastMeta(String location) {
    final hours = shiftDurationHours(shift);
    final hoursLabel = hours == hours.roundToDouble()
        ? '${hours.toInt()}h'
        : '${hours.toStringAsFixed(1)}h';
    final parts = [
      '$hoursLabel served',
      if (location.isNotEmpty) location,
    ];
    return parts.join(' · ');
  }
}

class ScheduleDateColumn extends StatelessWidget {
  const ScheduleDateColumn({
    super.key,
    required this.day,
    required this.weekday,
  });

  final String day;
  final String weekday;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Column(
        children: [
          Text(
            day,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: KhidmahColors.primary,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            weekday,
            style: GoogleFonts.outfit(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: KhidmahColors.muted,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ScheduleShiftStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: GoogleFonts.outfit(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: status.textColor,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
