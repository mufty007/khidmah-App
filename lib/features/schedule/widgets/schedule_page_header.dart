import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class SchedulePageHeader extends StatelessWidget {
  const SchedulePageHeader({
    super.key,
    required this.onAvailabilityTap,
    required this.onMenuSelected,
  });

  final VoidCallback onAvailabilityTap;
  final ValueChanged<String> onMenuSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              'My Schedule',
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: KhidmahColors.discoverNavy,
              ),
            ),
          ),
          TextButton(
            onPressed: onAvailabilityTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Availability',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: KhidmahColors.discoverNavy,
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: KhidmahColors.discoverNavy),
            onSelected: onMenuSelected,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'hours', child: Text('Hours')),
              PopupMenuItem(value: 'calendar', child: Text('Calendar')),
              PopupMenuItem(value: 'events', child: Text('Events')),
            ],
          ),
        ],
      ),
    );
  }
}

class ScheduleSubViewHeader extends StatelessWidget {
  const ScheduleSubViewHeader({
    super.key,
    required this.title,
    required this.onBack,
  });

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: KhidmahColors.discoverNavy),
            onPressed: onBack,
          ),
          Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KhidmahColors.discoverNavy,
            ),
          ),
        ],
      ),
    );
  }
}
