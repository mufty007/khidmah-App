import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/media_url.dart';
import 'package:khidmah/core/utils/profile_display.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/features/profile/widgets/certificate_helpers.dart';
import 'package:khidmah/features/shared/widgets/khidmah_dashed_border.dart';

class OrganizationFeaturedCard extends StatelessWidget {
  const OrganizationFeaturedCard({
    super.key,
    required this.membership,
    required this.onOpen,
  });

  final OrganizationMembership membership;
  final VoidCallback onOpen;

  static const _cardRadius = 24.0;
  static const _subtitleColor = Color(0xFFB8B5CC);
  static const _chipBg = Color(0xFF3D3558);

  @override
  Widget build(BuildContext context) {
    final initial = membership.name.isNotEmpty
        ? membership.name[0].toUpperCase()
        : 'O';
    final logoUrl = resolveMediaUrl(membership.logoUrl);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: KhidmahColors.discoverNavy,
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OrgAvatar(
                  initial: initial,
                  logoUrl: logoUrl,
                  size: 52,
                  backgroundColor: KhidmahColors.discoverOrange,
                  textColor: KhidmahColors.discoverNavy,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              membership.name,
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'HOME BASE',
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatMemberSince(membership.joinedAt),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: _subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _StatChip(
                  label: '${formatPoints(membership.pointsEarned)} pts',
                  background: _chipBg,
                  foreground: KhidmahColors.discoverOrange,
                ),
                const SizedBox(width: 8),
                _StatChip(
                  label: '${membership.shiftCount} shifts',
                  background: _chipBg,
                  foreground: Colors.white,
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onOpen,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Open ›',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverOrange,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OrganizationListCard extends StatelessWidget {
  const OrganizationListCard({
    super.key,
    required this.membership,
    required this.onOpen,
  });

  final OrganizationMembership membership;
  final VoidCallback onOpen;

  static const _avatarBg = Color(0xFFE8E7F2);
  static const _shiftsBg = Color(0xFFE8E7F2);

  @override
  Widget build(BuildContext context) {
    final initial = membership.name.isNotEmpty
        ? membership.name[0].toUpperCase()
        : 'O';
    final logoUrl = resolveMediaUrl(membership.logoUrl);

    return GestureDetector(
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: KhidmahColors.cardBorder.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OrgAvatar(
                  initial: initial,
                  logoUrl: logoUrl,
                  size: 48,
                  backgroundColor: _avatarBg,
                  textColor: KhidmahColors.discoverNavy,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        membership.name,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: KhidmahColors.discoverNavy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        membership.roleLabel,
                        style: certificateMutedStyle(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatPill(
                  label: '${formatPoints(membership.pointsEarned)} pts',
                  background: KhidmahColors.discoverBadgeBg,
                  foreground: KhidmahColors.discoverBadgeText,
                ),
                const SizedBox(width: 8),
                _StatPill(
                  label: '${membership.shiftCount} shifts',
                  background: _shiftsBg,
                  foreground: KhidmahColors.discoverNavy,
                ),
                const Spacer(),
                Text(
                  'Open ›',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OrganizationFindCard extends StatelessWidget {
  const OrganizationFindCard({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _iconBg = Color(0xFFE8E7F2);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: KhidmahDashedBorder(
        radius: 20,
        color: KhidmahColors.discoverTextMuted.withValues(alpha: 0.35),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.search_rounded,
                    color: KhidmahColors.discoverNavy,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Find organizations near you',
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: KhidmahColors.discoverNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Discover mosques and community groups near you',
                        style: certificateMutedStyle(),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: KhidmahColors.discoverTextMuted.withValues(
                    alpha: 0.55,
                  ),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrgAvatar extends StatelessWidget {
  const _OrgAvatar({
    required this.initial,
    required this.logoUrl,
    this.size = 52,
    this.backgroundColor,
    this.textColor,
  });

  final String initial;
  final String? logoUrl;
  final double size;
  final Color? backgroundColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl != null
          ? CachedNetworkImage(
              imageUrl: logoUrl!,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => _initial(),
            )
          : _initial(),
    );
  }

  Widget _initial() => Center(
    child: Text(
      initial,
      style: GoogleFonts.outfit(
        fontSize: size * 0.38,
        fontWeight: FontWeight.w800,
        color: textColor ?? Colors.white,
      ),
    ),
  );
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
