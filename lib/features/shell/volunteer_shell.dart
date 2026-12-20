import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shell/volunteer_bottom_nav.dart';
import 'package:khidmah/features/shell/volunteer_more_drawer.dart';

class VolunteerShell extends ConsumerWidget {
  const VolunteerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxBadge = ref.watch(messagesUnreadProvider);
    final moreOpen = ref.watch(moreMenuOpenProvider);
    final moreBadge =
        ref.watch(onboardingSnapshotProvider).valueOrNull?.pendingActionCount ??
        0;

    void closeMore() => ref.read(moreMenuOpenProvider.notifier).state = false;

    void openMore() => ref.read(moreMenuOpenProvider.notifier).state = true;

    // System back: close the More menu first, then pop pushed pages. At a
    // tab's root, back returns to Home instead of closing the app.
    return PopScope(
      canPop: !moreOpen && navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (moreOpen) {
          closeMore();
          return;
        }
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        backgroundColor: KhidmahColors.page,
        extendBody: true,
        body: Stack(
          children: [
            navigationShell,
            VolunteerMoreDrawer(open: moreOpen, onClose: closeMore),
          ],
        ),
        bottomNavigationBar: VolunteerBottomNav(
          currentIndex: navigationShell.currentIndex,
          inboxBadge: inboxBadge,
          moreBadge: moreBadge,
          moreOpen: moreOpen,
          onTap: (i) {
            if (i == 4) {
              if (moreOpen) {
                closeMore();
              } else {
                openMore();
              }
              return;
            }
            closeMore();
            navigationShell.goBranch(
              i,
              initialLocation: i == navigationShell.currentIndex,
            );
          },
        ),
      ),
    );
  }
}
