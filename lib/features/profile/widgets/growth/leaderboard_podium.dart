import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';

class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({super.key, required this.topThree});

  final List<Map<String, dynamic>> topThree;

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    final second = topThree.length > 1 ? topThree[1] : null;
    final first = topThree[0];
    final third = topThree.length > 2 ? topThree[2] : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(child: _PodiumSlot(rank: 2, row: second, height: 72))
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: _PodiumSlot(rank: 1, row: first, height: 96, isWinner: true),
          ),
          const SizedBox(width: 8),
          if (third != null)
            Expanded(child: _PodiumSlot(rank: 3, row: third, height: 56))
          else
            const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.rank,
    required this.row,
    required this.height,
    this.isWinner = false,
  });

  final int rank;
  final Map<String, dynamic> row;
  final double height;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    final name = row['full_name'] as String? ?? 'Volunteer';
    final shortName = name.split(' ').take(2).join(' ');
    final points = formatLeaderboardPoints(row['reward_points'] as num?);
    final initial = initialsFromName(name);
    final pillarColor =
        isWinner ? KhidmahColors.discoverOrange : const Color(0xFF3D3560);

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: isWinner ? 26 : 22,
              backgroundColor:
                  isWinner ? KhidmahColors.discoverOrange : Colors.white24,
              child: Text(
                initial,
                style: GoogleFonts.outfit(
                  fontSize: isWinner ? 18 : 15,
                  fontWeight: FontWeight.w800,
                  color: isWinner ? KhidmahColors.discoverNavy : Colors.white,
                ),
              ),
            ),
            if (isWinner)
              const Positioned(
                right: -4,
                top: -6,
                child: Icon(
                  Icons.auto_awesome,
                  color: KhidmahColors.gold,
                  size: 18,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          shortName,
          style: GoogleFonts.outfit(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          '$points pts',
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: KhidmahColors.discoverOrange,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: height,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: pillarColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Text(
            '$rank',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: isWinner ? KhidmahColors.discoverNavy : Colors.white54,
            ),
          ),
        ),
      ],
    );
  }
}
