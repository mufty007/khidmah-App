import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

/// Floating night-navy pill nav: Home · Discover · Schedule · Inbox · More.
class VolunteerBottomNav extends StatelessWidget {
  const VolunteerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.inboxBadge = 0,
    this.moreBadge = 0,
    this.moreOpen = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int inboxBadge;
  final int moreBadge;
  final bool moreOpen;

  static const labels = ['Home', 'Discover', 'Schedule', 'Inbox', 'More'];

  static const icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.calendar_today_outlined,
    Icons.chat_bubble_outline_rounded,
    Icons.grid_view_outlined,
  ];

  static const activeIcons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.calendar_today_rounded,
    Icons.chat_bubble_rounded,
    Icons.grid_view_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        bottomInset > 0 ? bottomInset : 18,
      ),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: KhidmahColors.night,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: KhidmahColors.night.withValues(alpha: .55),
              blurRadius: 30,
              spreadRadius: -10,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(child: _item(i)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _item(int i) {
    final onMoreBranch = currentIndex >= 4;
    final active = moreOpen
        ? i == 4
        : (i == 4 ? onMoreBranch : i == currentIndex);
    final badge = i == 3
        ? inboxBadge
        : i == 4
        ? moreBadge
        : 0;
    final fg = active ? KhidmahColors.onAmber : KhidmahColors.lavender;
    return Semantics(
      selected: active,
      button: true,
      label: badge > 0 ? '${labels[i]}, $badge unread' : labels[i],
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 54,
          decoration: BoxDecoration(
            color: active ? KhidmahColors.amber : Colors.transparent,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(active ? activeIcons[i] : icons[i], size: 21, color: fg),
                  const SizedBox(height: 4),
                  Text(
                    labels[i],
                    maxLines: 1,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .22,
                      color: fg,
                    ),
                  ),
                ],
              ),
              if (badge > 0)
                Positioned(
                  top: 4,
                  right: 10,
                  child: _NavBadge(count: badge, onAmberTab: active),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact count that stays readable on both the night bar and the amber
/// selected tab. Never stretches to the width of the tab.
class _NavBadge extends StatelessWidget {
  const _NavBadge({required this.count, required this.onAmberTab});

  final int count;
  final bool onAmberTab;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: onAmberTab ? KhidmahColors.night : KhidmahColors.amber,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: onAmberTab ? KhidmahColors.amber : KhidmahColors.night,
          width: 1.5,
        ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          count > 9 ? '9+' : '$count',
          style: GoogleFonts.outfit(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            height: 1,
            color: onAmberTab ? Colors.white : KhidmahColors.onAmber,
          ),
        ),
      ),
    );
  }
}
