import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/shift_status.dart';
import 'package:khidmah/data/models/dashboard_models.dart';

class ShiftCardWidget extends StatelessWidget {
  const ShiftCardWidget({
    super.key,
    required this.shift,
    this.onTap,
    this.onQrTap,
    this.volunteerProfileId,
  });

  final UpcomingShift shift;
  final VoidCallback? onTap;
  final VoidCallback? onQrTap;
  final String? volunteerProfileId;

  @override
  Widget build(BuildContext context) {
    final status = getShiftStatus(shift);
    final time = _formatShiftTime(shift.effectiveStart, shift.effectiveEnd);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: KhidmahColors.cardBorder),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: Color(status.stripeColor),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(12),
                    ),
                  ),
                ),
                Expanded(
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
                                shift.opportunity.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Color(status.backgroundColor),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status.label,
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  color: Color(status.textColor),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _meta(Icons.calendar_today_outlined, time.day),
                        const SizedBox(height: 4),
                        _meta(Icons.schedule, time.time),
                        if (shift.opportunity.location != null) ...[
                          const SizedBox(height: 4),
                          _meta(
                            Icons.location_on_outlined,
                            shift.opportunity.location!,
                          ),
                        ],
                        if ((status.canCheckIn || status.canCheckOut) &&
                            onQrTap != null) ...[
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: onQrTap,
                            icon: const Icon(Icons.qr_code_2, size: 16),
                            label: const Text('Show QR Code'),
                            style: FilledButton.styleFrom(
                              backgroundColor: KhidmahColors.emerald,
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: KhidmahColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.outfit(fontSize: 12, color: KhidmahColors.muted),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

({String day, String time}) _formatShiftTime(DateTime start, DateTime end) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final startDay = DateTime(start.year, start.month, start.day);
  final tomorrow = today.add(const Duration(days: 1));

  String dayLabel = DateFormat('EEE, MMM d').format(start);
  if (startDay == today) dayLabel = 'Today';
  if (startDay == tomorrow) dayLabel = 'Tomorrow';

  final timeLabel =
      '${DateFormat('h:mm a').format(start)} – ${DateFormat('h:mm a').format(end)}';
  return (day: dayLabel, time: timeLabel);
}
