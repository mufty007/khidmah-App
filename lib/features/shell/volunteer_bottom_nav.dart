import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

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
    Icons.menu_rounded,
  ];

  static const activeIcons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.calendar_today_rounded,
    Icons.chat_bubble_rounded,
    Icons.menu_open_rounded,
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
                  top: 5,
                  left: 0,
                  right: 0,
                  child: Align(
                    alignment: const Alignment(.42, 0),
                    child: NfCountBadge(count: badge),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
