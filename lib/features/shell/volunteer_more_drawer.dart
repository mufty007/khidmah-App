import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Left-hand menu opened from the More tab. Lists every page that is not
/// already on the floating nav.
class VolunteerMoreDrawer extends ConsumerWidget {
  const VolunteerMoreDrawer({
    super.key,
    required this.open,
    required this.onClose,
  });

  final bool open;
  final VoidCallback onClose;

  void _go(BuildContext context, String route) {
    onClose();
    context.go(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final header = ref.watch(headerProfileProvider).valueOrNull;
    final snap = ref.watch(onboardingSnapshotProvider).valueOrNull;
    final pending = snap?.pendingActionCount ?? 0;
    final width = MediaQuery.sizeOf(context).width;
    final panelWidth = width < 400 ? width * .86 : 320.0;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return IgnorePointer(
      ignoring: !open,
      child: Stack(
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 240),
            opacity: open ? 1 : 0,
            child: GestureDetector(
              onTap: onClose,
              child: const ColoredBox(
                color: Color(0x990F0A24),
                child: SizedBox.expand(),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            top: 0,
            bottom: 0,
            left: open ? 0 : -panelWidth - 12,
            width: panelWidth,
            child: Material(
              color: KhidmahColors.night,
              elevation: 18,
              shadowColor: Colors.black54,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, top > 0 ? 8 : 18, 12, 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _go(context, '/profile'),
                            child: NfAvatar(
                              name:
                                  header?['name'] ?? header?['initial'] ?? 'U',
                              imageUrl: header?['avatar_url'],
                              size: 48,
                              tone: KhidmahTone.amber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _go(context, '/profile'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    header?['name'] ?? 'Volunteer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: NfType.title(
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'View profile',
                                    style: NfType.meta(
                                      color: KhidmahColors.lavender,
                                      size: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close menu',
                            onPressed: onClose,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (pending > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Material(
                          color: KhidmahColors.amber,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _go(context, '/profile/onboarding'),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                12,
                                12,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.assignment_late_outlined,
                                    color: KhidmahColors.onAmber,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      pending == 1
                                          ? '1 item needs your attention'
                                          : '$pending items need your attention',
                                      style: NfType.rowTitle(
                                        color: KhidmahColors.onAmber,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: KhidmahColors.onAmber,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          10,
                          8,
                          10,
                          24 + bottom + kNfNavClearance,
                        ),
                        children: [
                          _section('Required'),
                          _item(
                            context,
                            icon: Icons.fact_check_outlined,
                            label: 'Onboarding',
                            subtitle: pending > 0
                                ? 'Waivers, steps and forms to finish'
                                : 'Your organization’s checklist',
                            badge: pending,
                            onTap: () => _go(context, '/profile/onboarding'),
                          ),
                          _item(
                            context,
                            icon: Icons.school_outlined,
                            label: 'Training',
                            subtitle: 'Modules assigned to you',
                            badge: snap?.actionableModules.length ?? 0,
                            onTap: () => _go(context, '/profile/training'),
                          ),
                          _section('You'),
                          _item(
                            context,
                            icon: Icons.person_outline_rounded,
                            label: 'Profile',
                            onTap: () => _go(context, '/profile'),
                          ),
                          _item(
                            context,
                            icon: Icons.mosque_outlined,
                            label: 'My organizations',
                            onTap: () => _go(context, '/profile/organizations'),
                          ),
                          _item(
                            context,
                            icon: Icons.event_available_outlined,
                            label: 'Availability',
                            onTap: () => _go(context, '/profile/availability'),
                          ),
                          _item(
                            context,
                            icon: Icons.qr_code_rounded,
                            label: 'Check-in pass',
                            onTap: () {
                              onClose();
                              context.push('/share/qr');
                            },
                          ),
                          _section('Serve'),
                          _item(
                            context,
                            icon: Icons.celebration_outlined,
                            label: 'Community events',
                            onTap: () => _go(context, '/schedule/events'),
                          ),
                          _item(
                            context,
                            icon: Icons.history_rounded,
                            label: 'Past shifts',
                            onTap: () => _go(context, '/schedule/past'),
                          ),
                          _section('Growth'),
                          _item(
                            context,
                            icon: Icons.redeem_outlined,
                            label: 'Points & rewards',
                            onTap: () => _go(context, '/profile/growth'),
                          ),
                          _item(
                            context,
                            icon: Icons.workspace_premium_outlined,
                            label: 'Certificates',
                            onTap: () => _go(context, '/profile/certificates'),
                          ),
                          _item(
                            context,
                            icon: Icons.leaderboard_outlined,
                            label: 'Leaderboard',
                            onTap: () => _go(context, '/profile/leaderboard'),
                          ),
                          _item(
                            context,
                            icon: Icons.military_tech_outlined,
                            label: 'Achievements',
                            onTap: () => _go(context, '/profile/achievements'),
                          ),
                          _section('Account'),
                          _item(
                            context,
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            onTap: () => _go(context, '/profile/settings'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 6),
      child: Text(
        label.toUpperCase(),
        style: NfType.overline(color: KhidmahColors.lavender, size: 11),
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    int badge = 0,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: KhidmahColors.amber),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: NfType.rowTitle(color: Colors.white)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NfType.meta(
                            color: KhidmahColors.lavender,
                            size: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (badge > 0) ...[
                  NfCountBadge(count: badge, ring: KhidmahColors.night),
                  const SizedBox(width: 6),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: .35),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
