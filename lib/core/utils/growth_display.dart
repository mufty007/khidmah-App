import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

enum RewardCategory { all, vouchers, gear, donate }

enum LeaderboardPeriod { thisMonth, allTime, teams }

extension RewardCategoryLabel on RewardCategory {
  String get label => switch (this) {
        RewardCategory.all => 'All',
        RewardCategory.vouchers => 'Vouchers',
        RewardCategory.gear => 'Gear',
        RewardCategory.donate => 'Donate',
      };
}

extension LeaderboardPeriodLabel on LeaderboardPeriod {
  String get label => switch (this) {
        LeaderboardPeriod.thisMonth => 'This month',
        LeaderboardPeriod.allTime => 'All time',
        LeaderboardPeriod.teams => 'Teams',
      };
}

RewardCategory rewardCategoryForItem(Map<String, dynamic> item) {
  final name = (item['name'] as String? ?? '').toLowerCase();
  final category = (item['category'] as String? ?? '').toLowerCase();

  if (name.contains('voucher') ||
      name.contains('meal') ||
      name.contains('bazaar') ||
      category.contains('voucher')) {
    return RewardCategory.vouchers;
  }
  if (name.contains('hoodie') ||
      name.contains('shirt') ||
      name.contains('gear') ||
      name.contains('store') ||
      category.contains('gear')) {
    return RewardCategory.gear;
  }
  if (name.contains('donate') ||
      name.contains('sponsor') ||
      name.contains('gift') ||
      name.contains('raffle') ||
      name.contains('umrah') ||
      name.contains('iftar') ||
      category.contains('donate')) {
    return RewardCategory.donate;
  }
  return RewardCategory.vouchers;
}

/// Flag on catalog rows that are UI placeholders when Supabase has no rewards yet.
const kDemoRewardKey = 'is_demo';

/// Mockup-aligned sample catalog for empty/error states during development.
List<Map<String, dynamic>> demoRewardsCatalog() => [
      {
        'id': 'demo-eid-voucher',
        'name': 'Eid Bazaar Meal Voucher',
        'points_required': 800,
        'category': 'voucher',
        'organizations': {'name': 'Masjid An-Noor'},
        kDemoRewardKey: true,
      },
      {
        'id': 'demo-hoodie',
        'name': 'Khidmah Store Hoodie',
        'points_required': 5000,
        'category': 'gear',
        'organizations': {'name': 'Khidmah Store'},
        kDemoRewardKey: true,
      },
      {
        'id': 'demo-iftar',
        'name': 'Sponsor an Iftar Box',
        'points_required': 600,
        'category': 'donate',
        'organizations': {'name': 'Outreach · donate your pts'},
        kDemoRewardKey: true,
      },
      {
        'id': 'demo-umrah',
        'name': 'Umrah Fund Raffle Entry',
        'points_required': 5000,
        'category': 'donate',
        'organizations': {'name': 'Umrah Fund'},
        kDemoRewardKey: true,
      },
    ];

bool isDemoReward(Map<String, dynamic> item) => item[kDemoRewardKey] == true;

Color rewardIconBgForCategory(RewardCategory category) {
  return switch (category) {
    RewardCategory.donate => const Color(0xFFEDE7F6),
    _ => KhidmahColors.discoverBadgeBg,
  };
}

Color rewardIconColorForCategory(RewardCategory category) {
  return switch (category) {
    RewardCategory.donate => const Color(0xFF5E35B1),
    _ => KhidmahColors.discoverBadgeText,
  };
}

IconData rewardIconForCategory(RewardCategory category) {
  return switch (category) {
    RewardCategory.vouchers => Icons.wb_sunny_outlined,
    RewardCategory.gear => Icons.auto_awesome_outlined,
    RewardCategory.donate => Icons.nightlight_round,
    RewardCategory.all => Icons.card_giftcard_outlined,
  };
}

String rewardSubtitleForItem(Map<String, dynamic> item) {
  final org = item['organizations'] as Map<String, dynamic>?;
  final orgName = org?['name'] as String?;
  if (orgName != null && orgName.isNotEmpty) return orgName;

  final category = rewardCategoryForItem(item);
  return switch (category) {
    RewardCategory.vouchers => 'Community reward',
    RewardCategory.gear => 'Khidmah Store',
    RewardCategory.donate => 'Outreach · donate your pts',
    RewardCategory.all => 'Reward',
  };
}

int kudosPointsForCategory(String? category) {
  final c = (category ?? '').toLowerCase();
  if (c.contains('team')) return 30;
  if (c.contains('event')) return 25;
  return 50;
}

String formatKudosDate(String? iso) {
  if (iso == null) return '';
  final date = DateTime.tryParse(iso);
  if (date == null) return '';
  final now = DateTime.now();
  final diff = now.difference(date).inDays;
  if (diff == 0) return DateFormat('EEE').format(date);
  if (diff < 7) return DateFormat('EEE').format(date);
  return DateFormat('MMM d').format(date);
}

String formatLeaderboardPoints(num? points) {
  final n = (points ?? 0).toInt();
  if (n >= 1000) {
    return '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}';
  }
  return '$n';
}

String initialsFromName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    return parts.first.isNotEmpty ? parts.first[0].toUpperCase() : '?';
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

List<Map<String, dynamic>> sortLeaderboard(List<Map<String, dynamic>> list) {
  final sorted = List<Map<String, dynamic>>.from(list);
  sorted.sort((a, b) {
    final ap = (a['reward_points'] as num?)?.toInt() ?? 0;
    final bp = (b['reward_points'] as num?)?.toInt() ?? 0;
    return bp.compareTo(ap);
  });
  return sorted;
}

int pointsFromKudosHistory(List<Map<String, dynamic>> history) {
  var total = 0;
  for (final h in history) {
    final reason = (h['reason'] as String? ?? '').toLowerCase();
    if (reason.contains('kudos')) {
      total += (h['points'] as num?)?.toInt() ?? 0;
    }
  }
  return total;
}
