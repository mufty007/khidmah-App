import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class ProfileHeroHeader extends StatelessWidget {
  const ProfileHeroHeader({
    super.key,
    required this.name,
    required this.city,
    required this.memberSince,
    required this.level,
    required this.levelName,
    required this.initial,
    required this.onEditProfile,
    this.avatarUrl,
  });

  final String name;
  final String city;
  final String memberSince;
  final int level;
  final String levelName;
  final String initial;
  final VoidCallback onEditProfile;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KhidmahColors.profileHeroBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Spacer(),
                  Material(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: onEditProfile,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.tune_rounded,
                              size: 16,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit profile',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _Avatar(initial: initial, avatarUrl: avatarUrl),
              const SizedBox(height: 16),
              Text(
                name,
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.15,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: KhidmahColors.homeMutedOnDark,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      city.isNotEmpty ? city : 'Add your city',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: KhidmahColors.homeMutedOnDark,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '  •  ',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: KhidmahColors.homeMutedOnDark,
                    ),
                  ),
                  Text(
                    memberSince,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: KhidmahColors.homeMutedOnDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: KhidmahColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Level $level • $levelName',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.profileHeroBg,
                  ),
                ),
              ),
              // Dark strip below the badge — stats card overlaps here only.
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, this.avatarUrl});

  final String initial;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (avatarUrl != null && avatarUrl!.isNotEmpty)
          CircleAvatar(
            radius: 48,
            backgroundColor: KhidmahColors.gold,
            backgroundImage: CachedNetworkImageProvider(avatarUrl!),
          )
        else
          CircleAvatar(
            radius: 48,
            backgroundColor: KhidmahColors.gold,
            child: Text(
              initial,
              style: GoogleFonts.outfit(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: KhidmahColors.profileHeroBg,
              ),
            ),
          ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: KhidmahColors.profileHeroBg, width: 2),
            ),
            child: const Icon(
              Icons.add,
              size: 16,
              color: KhidmahColors.profileHeroBg,
            ),
          ),
        ),
      ],
    );
  }
}
