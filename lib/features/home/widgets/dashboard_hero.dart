import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/home/widgets/dashboard_insight_cards.dart';

class DashboardHero extends StatelessWidget {
  const DashboardHero({
    super.key,
    required this.hijriDate,
    required this.userName,
    required this.rewardPoints,
    required this.totalHours,
    required this.completedShifts,
    required this.weekStreak,
    required this.nextBadgeTier,
    required this.badgeProgress,
    required this.pointsAway,
    required this.notificationCount,
    required this.profileInitial,
    this.profileAvatarUrl,
    required this.onNotificationsTap,
    required this.onProfileTap,
    required this.onCheckInTap,
    required this.onFindShiftsTap,
  });

  final String hijriDate;
  final String userName;
  final num rewardPoints;
  final double totalHours;
  final int completedShifts;
  final int weekStreak;
  final int nextBadgeTier;
  final double badgeProgress;
  final int pointsAway;
  final int notificationCount;
  final String profileInitial;
  final String? profileAvatarUrl;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProfileTap;
  final VoidCallback onCheckInTap;
  final VoidCallback onFindShiftsTap;

  String get _firstName {
    final trimmed = userName.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: KhidmahColors.homeHeroBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hijriDate,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.85),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  _NotificationButton(
                    count: notificationCount,
                    onTap: onNotificationsTap,
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onProfileTap,
                    child: _ProfileAvatar(
                      initial: profileInitial,
                      avatarUrl: profileAvatarUrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Salaam $_firstName — you\'ve earned',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  color: KhidmahColors.homeMutedOnDark,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatPoints(rewardPoints),
                    style: GoogleFonts.outfit(
                      fontSize: 52,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'points',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.gold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${totalHours.toStringAsFixed(1)} hours • $completedShifts shifts • $kPointsPerHour pts per hour served',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: KhidmahColors.homeMutedOnDark,
                ),
              ),
              const SizedBox(height: 18),
              DashboardInsightCards(
                weekStreak: weekStreak,
                nextBadgeTier: nextBadgeTier,
                pointsAway: pointsAway,
                badgeProgress: badgeProgress,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onCheckInTap,
                      icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                      label: const Text('Check in'),
                      style: FilledButton.styleFrom(
                        backgroundColor: KhidmahColors.gold,
                        foregroundColor: KhidmahColors.homeHeroBg,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: const StadiumBorder(),
                        textStyle: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onFindShiftsTap,
                      icon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                      label: const Text('Find shifts'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: const StadiumBorder(),
                        textStyle: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: onTap,
          icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        ),
        if (count > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: KhidmahColors.gold,
                shape: BoxShape.circle,
              ),
              child: Text(
                count > 9 ? '9+' : '$count',
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.homeHeroBg,
                ),
              ),
            ),
          ),
      ],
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
        radius: 18,
        backgroundColor: KhidmahColors.gold,
        backgroundImage: CachedNetworkImageProvider(avatarUrl!),
      );
    }
    return CircleAvatar(
      radius: 18,
      backgroundColor: KhidmahColors.gold,
      child: Text(
        initial,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: KhidmahColors.homeHeroBg,
        ),
      ),
    );
  }
}
