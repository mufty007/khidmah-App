import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/schedule/widgets/schedule_shift_row.dart';

class ScheduleSectionCard extends StatelessWidget {
  const ScheduleSectionCard({
    super.key,
    required this.title,
    required this.shifts,
    required this.isPast,
    required this.onShiftTap,
  });

  final String title;
  final List<UpcomingShift> shifts;
  final bool isPast;
  final ValueChanged<UpcomingShift> onShiftTap;

  @override
  Widget build(BuildContext context) {
    if (shifts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: KhidmahColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: KhidmahColors.cardBorder),
          ),
          child: Column(
            children: [
              for (var i = 0; i < shifts.length; i++) ...[
                ScheduleShiftRow(
                  shift: shifts[i],
                  isPast: isPast,
                  onTap: () => onShiftTap(shifts[i]),
                ),
                if (i < shifts.length - 1)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: KhidmahColors.cardBorder,
                    indent: 14,
                    endIndent: 14,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
