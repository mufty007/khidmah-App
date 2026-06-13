import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shell/more_menu_sheet.dart';
import 'package:khidmah/features/shell/volunteer_bottom_nav.dart';

class VolunteerShell extends ConsumerWidget {
  const VolunteerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messagesBadge = ref.watch(messagesUnreadProvider);
    final notificationsBadge =
        ref.watch(nonMessageNotificationsUnreadProvider);
    final moreMenuOpen = ref.watch(moreMenuOpenProvider);

    return Scaffold(
      backgroundColor: KhidmahColors.pageBackground,
      body: navigationShell,
      bottomNavigationBar: VolunteerBottomNav(
        currentIndex: navigationShell.currentIndex,
        messagesBadge: messagesBadge,
        notificationsBadge: notificationsBadge,
        moreMenuOpen: moreMenuOpen,
        onTap: (i) {
          if (i == 6) {
            showMoreMenuSheet(context, ref);
            return;
          }
          navigationShell.goBranch(i);
        },
      ),
    );
  }
}
