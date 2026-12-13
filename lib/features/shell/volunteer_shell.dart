import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shell/volunteer_bottom_nav.dart';

class VolunteerShell extends ConsumerWidget {
  const VolunteerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxBadge = ref.watch(messagesUnreadProvider);

    // System back: pushed pages pop first (go_router asks the branch
    // navigator before this route). At a tab's root, back returns to Home
    // instead of closing the app; only Home exits.
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        backgroundColor: KhidmahColors.page,
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: VolunteerBottomNav(
          currentIndex: navigationShell.currentIndex,
          inboxBadge: inboxBadge,
          onTap: (i) => navigationShell.goBranch(
            i,
            initialLocation: i == navigationShell.currentIndex,
          ),
        ),
      ),
    );
  }
}
