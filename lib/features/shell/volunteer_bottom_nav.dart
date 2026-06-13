import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class VolunteerBottomNav extends StatelessWidget {
  const VolunteerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.messagesBadge = 0,
    this.notificationsBadge = 0,
    this.moreMenuOpen = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int messagesBadge;
  final int notificationsBadge;
  final bool moreMenuOpen;

  static const labels = [
    'Home',
    'Discover',
    'Schedule',
    'Messages',
    'Alerts',
    'Profile',
    'More',
  ];

  static const icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.calendar_month_outlined,
    Icons.chat_bubble_outline,
    Icons.notifications_outlined,
    Icons.person_outline,
    Icons.apps_outlined,
  ];

  static const activeIcons = [
    Icons.home,
    Icons.explore,
    Icons.calendar_month,
    Icons.chat_bubble,
    Icons.notifications,
    Icons.person,
    Icons.apps,
  ];

  int _badgeForIndex(int i) {
    if (i == 3) return messagesBadge;
    if (i == 4) return notificationsBadge;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KhidmahColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(labels.length, (i) {
              final active = i == 6 ? moreMenuOpen : i == currentIndex;
              final badge = _badgeForIndex(i);
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? KhidmahColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              active ? activeIcons[i] : icons[i],
                              size: 20,
                              color: active ? Colors.white : KhidmahColors.muted,
                            ),
                            if (badge > 0)
                              Positioned(
                                right: -6,
                                top: -4,
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: KhidmahColors.discoverOrange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    badge > 9 ? '9+' : '$badge',
                                    style: const TextStyle(
                                      fontSize: 7,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        labels[i],
                        style: GoogleFonts.outfit(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: active
                              ? KhidmahColors.primary
                              : KhidmahColors.muted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
