import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class KhidmahTabPills extends StatelessWidget {
  const KhidmahTabPills({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.scrollable = false,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// When true, tabs scroll horizontally instead of squeezing into equal widths.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final track = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: scrollable ? _scrollableRow() : _equalRow(),
    );

    if (!scrollable) return track;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: track,
    );
  }

  Widget _equalRow() {
    return Row(
      children: List.generate(tabs.length, _buildTab),
    );
  }

  Widget _scrollableRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(tabs.length, (i) {
        return Padding(
          padding: EdgeInsets.only(right: i < tabs.length - 1 ? 4 : 0),
          child: _tabChip(i, expanded: false),
        );
      }),
    );
  }

  Widget _buildTab(int i) {
    return Expanded(child: _tabChip(i, expanded: true));
  }

  Widget _tabChip(int i, {required bool expanded}) {
    final selected = i == selectedIndex;
    final child = GestureDetector(
      onTap: () => onSelected(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? 8 : 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? KhidmahColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          tabs[i],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : KhidmahColors.muted,
          ),
        ),
      ),
    );
    return expanded ? child : child;
  }
}
