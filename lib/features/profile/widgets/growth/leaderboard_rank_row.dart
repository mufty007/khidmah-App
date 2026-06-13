import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';

class LeaderboardRankRow extends StatelessWidget {
  const LeaderboardRankRow({
    super.key,
    required this.rank,
    required this.name,
    required this.points,
    required this.isSelf,
    this.showDivider = true,
  });

  final int rank;
  final String name;
  final num points;
  final bool isSelf;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final displayName = isSelf ? '$name (you)' : name;
    final initial = initialsFromName(name);

    return Column(
      children: [
        Container(
          color: isSelf ? const Color(0xFFFFF9E6) : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: KhidmahColors.discoverTextMuted,
                  ),
                ),
              ),
              CircleAvatar(
                radius: 18,
                backgroundColor: isSelf
                    ? KhidmahColors.discoverOrange
                    : const Color(0xFFE8E8EC),
                child: Text(
                  initial,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isSelf
                        ? KhidmahColors.discoverNavy
                        : KhidmahColors.discoverTextMuted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  displayName,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
              ),
              Text(
                formatLeaderboardPoints(points),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: KhidmahColors.cardBorder,
          ),
      ],
    );
  }
}
