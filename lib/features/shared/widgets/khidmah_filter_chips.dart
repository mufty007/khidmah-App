import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_spacing.dart';

/// Unified horizontal filter chip row used across Discover, Notifications,
/// Schedule, Growth, and Leaderboard surfaces.
class KhidmahFilterChips<T> extends StatelessWidget {
  const KhidmahFilterChips({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.labelFor,
    this.activeColor,
    this.activeTextColor,
    this.inactiveTextColor,
    this.darkTrack = false,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelFor;
  final Color? activeColor;
  final Color? activeTextColor;
  final Color? inactiveTextColor;
  final bool darkTrack;

  @override
  Widget build(BuildContext context) {
    final active = activeColor ?? KhidmahColors.discoverNavy;
    final activeText = activeTextColor ?? Colors.white;
    final inactiveText =
        inactiveTextColor ?? KhidmahColors.discoverNavy;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values.map((value) {
          final isActive = value == selected;
          return Padding(
            padding: EdgeInsets.only(
              right: value == values.last ? 0 : KhidmahSpacing.chipGap,
            ),
            child: GestureDetector(
              onTap: () => onSelected(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: KhidmahSpacing.pageHorizontal,
                  vertical: KhidmahSpacing.headerTop,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? active
                      : (darkTrack
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.white),
                  borderRadius: BorderRadius.circular(20),
                  border: isActive
                      ? null
                      : Border.all(
                          color: darkTrack
                              ? Colors.white24
                              : KhidmahColors.cardBorder,
                        ),
                ),
                child: Text(
                  labelFor(value),
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive
                        ? activeText
                        : (darkTrack ? Colors.white70 : inactiveText),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
