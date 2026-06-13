import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';

class ProfileOrgSummaryCard extends StatelessWidget {
  const ProfileOrgSummaryCard({
    super.key,
    required this.primary,
    required this.orgCount,
    required this.onTap,
  });

  final OrganizationMembership primary;
  final int orgCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initial =
        primary.name.isNotEmpty ? primary.name[0].toUpperCase() : 'O';
    final ptsLabel = formatPoints(primary.pointsEarned);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: KhidmahColors.cardBorder.withValues(alpha: 0.9),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: KhidmahColors.profileIconBg,
                  child: Text(
                    initial,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: KhidmahColors.discoverNavy,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        primary.name,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: KhidmahColors.discoverNavy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Home base • $ptsLabel pts • $orgCount ${orgCount == 1 ? 'organization' : 'organizations'}',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: KhidmahColors.discoverTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: KhidmahColors.discoverTextMuted.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
