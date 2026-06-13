import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';
import 'package:khidmah/features/growth/widgets/certificates_tab_content.dart';
import 'package:khidmah/features/growth/widgets/growth_hub_header.dart';
import 'package:khidmah/features/growth/widgets/kudos_tab_content.dart';
import 'package:khidmah/features/growth/widgets/points_tab_content.dart';
import 'package:khidmah/features/growth/widgets/rewards_tab_content.dart';

class GrowthHubPage extends ConsumerStatefulWidget {
  const GrowthHubPage({
    super.key,
    this.initialTab,
    this.certificatesOnly = false,
  });

  final GrowthHubTab? initialTab;
  final bool certificatesOnly;

  @override
  ConsumerState<GrowthHubPage> createState() => _GrowthHubPageState();
}

class _GrowthHubPageState extends ConsumerState<GrowthHubPage> {
  @override
  void initState() {
    super.initState();
    if (widget.initialTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(growthHubTabProvider.notifier).state = widget.initialTab!;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.certificatesOnly) {
      return Scaffold(
        backgroundColor: KhidmahColors.pageBackground,
        appBar: AppBar(
          backgroundColor: KhidmahColors.pageBackground,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: KhidmahColors.discoverNavy),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/profile');
              }
            },
          ),
          title: Text(
            'My Certificates',
            style: GoogleFonts.outfit(
              color: KhidmahColors.discoverNavy,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ),
        body: const CertificatesTabContent(),
      );
    }

    final tab = ref.watch(growthHubTabProvider);
    final dashboard = ref.watch(dashboardProvider);
    final header = ref.watch(headerProfileProvider);

    final dash = dashboard.valueOrNull;
    final rewardPoints = dash?.rewardPoints ?? 0;
    final level = volunteerLevel(rewardPoints);
    final levelName = volunteerLevelName(level);
    final weekStreak = dash?.currentStreak ?? 0;
    final headerData = header.valueOrNull;
    final initial = headerData?['initial']?.toString() ?? 'U';
    final avatarUrl = headerData?['avatar_url']?.toString();

    return Scaffold(
      backgroundColor: KhidmahColors.growthHeroBg,
      body: Column(
        children: [
          GrowthHubHeader(
            rewardPoints: rewardPoints,
            level: level,
            levelName: levelName,
            weekStreak: weekStreak,
            selectedTab: tab,
            onTabSelected: (t) {
              ref.read(growthHubTabProvider.notifier).state = t;
              context.go('/profile/growth?tab=${t.queryParam}');
            },
            profileInitial: initial,
            profileAvatarUrl: avatarUrl,
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -8),
              child: Container(
                decoration: const BoxDecoration(
                  color: KhidmahColors.discoverBackground,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                clipBehavior: Clip.antiAlias,
                child: switch (tab) {
                  GrowthHubTab.points => const PointsTabContent(),
                  GrowthHubTab.rewards => const RewardsTabContent(),
                  GrowthHubTab.kudos => const KudosTabContent(),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
