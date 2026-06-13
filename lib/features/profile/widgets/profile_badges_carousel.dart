import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/khidmah_dashed_border.dart';

class ProfileBadgeItem {
  const ProfileBadgeItem({
    required this.label,
    required this.earned,
    this.locked = false,
  });

  final String label;
  final bool earned;
  final bool locked;
}

class ProfileBadgesCarousel extends StatelessWidget {
  const ProfileBadgesCarousel({
    super.key,
    required this.badges,
    required this.totalCount,
  });

  final List<ProfileBadgeItem> badges;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Text(
                'Achievements',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => context.go('/profile/growth?tab=points'),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'All $totalCount',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KhidmahColors.authMuted,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: KhidmahColors.authMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: badges.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final badge = badges[i];
              if (badge.locked) {
                return KhidmahDashedBorder(
                  color: KhidmahColors.cardBorder,
                  strokeWidth: 1.5,
                  radius: 16,
                  child: Container(
                    width: 92,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.star_outline_rounded,
                          size: 24,
                          color: KhidmahColors.discoverTextMuted
                              .withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          badge.label,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: KhidmahColors.discoverTextMuted,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Container(
                width: 92,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: KhidmahColors.cardBorder.withValues(alpha: 0.9),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 24,
                      color: badge.earned
                          ? KhidmahColors.gold
                          : KhidmahColors.cardBorder,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      badge.label,
                      style: GoogleFonts.outfit(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badge.earned
                            ? KhidmahColors.discoverNavy
                            : KhidmahColors.discoverTextMuted,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
