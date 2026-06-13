import 'package:flutter/material.dart';
import 'package:khidmah/features/profile/widgets/profile_hero_header.dart';
import 'package:khidmah/features/profile/widgets/profile_stats_card.dart';

/// Hero + stats — stats slightly overlaps the dark padding below the level badge.
class ProfileHeaderSection extends StatelessWidget {
  const ProfileHeaderSection({
    super.key,
    required this.name,
    required this.city,
    required this.memberSince,
    required this.level,
    required this.levelName,
    required this.initial,
    required this.rewardPoints,
    required this.completedShifts,
    required this.totalHours,
    required this.onEditProfile,
    this.avatarUrl,
  });

  /// Overlap into the reserved dark strip below the level badge (not the badge).
  static const _statsOverlap = 16.0;

  final String name;
  final String city;
  final String memberSince;
  final int level;
  final String levelName;
  final String initial;
  final num rewardPoints;
  final int completedShifts;
  final double totalHours;
  final VoidCallback onEditProfile;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfileHeroHeader(
          name: name,
          city: city,
          memberSince: memberSince,
          level: level,
          levelName: levelName,
          initial: initial,
          avatarUrl: avatarUrl,
          onEditProfile: onEditProfile,
        ),
        Transform.translate(
          offset: const Offset(0, -_statsOverlap),
          child: ProfileStatsCard(
            points: rewardPoints,
            shifts: completedShifts,
            hours: totalHours,
          ),
        ),
        SizedBox(height: 56 - _statsOverlap),
      ],
    );
  }
}
