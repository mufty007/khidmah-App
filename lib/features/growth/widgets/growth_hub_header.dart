import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';

class GrowthHubHeader extends StatelessWidget {
  const GrowthHubHeader({
    super.key,
    required this.rewardPoints,
    required this.level,
    required this.levelName,
    required this.weekStreak,
    required this.selectedTab,
    required this.onTabSelected,
    required this.profileInitial,
    this.profileAvatarUrl,
  });

  final num rewardPoints;
  final int level;
  final String levelName;
  final int weekStreak;
  final GrowthHubTab selectedTab;
  final ValueChanged<GrowthHubTab> onTabSelected;
  final String profileInitial;
  final String? profileAvatarUrl;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        color: KhidmahColors.growthHeroBg,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Growth & Rewards',
                        style: GoogleFonts.outfit(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/profile'),
                      child: _ProfileAvatar(
                        initial: profileInitial,
                        avatarUrl: profileAvatarUrl,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatPoints(rewardPoints),
                      style: GoogleFonts.outfit(
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'pts',
                      style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'Level $level • $levelName',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: KhidmahColors.homeMutedOnDark,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 16,
                      color: KhidmahColors.gold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$weekStreak-week streak',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: KhidmahColors.homeMutedOnDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: GrowthHubTab.values.map((tab) {
                      final active = tab == selectedTab;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => onTabSelected(tab),
                          behavior: HitTestBehavior.opaque,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: active
                                  ? KhidmahColors.gold
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              tab.label,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? KhidmahColors.growthHeroBg
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.initial,
    this.avatarUrl,
  });

  final String initial;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: KhidmahColors.gold,
        backgroundImage: CachedNetworkImageProvider(avatarUrl!),
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: KhidmahColors.gold,
      child: Text(
        initial,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.w800,
          fontSize: 16,
          color: KhidmahColors.growthHeroBg,
        ),
      ),
    );
  }
}
