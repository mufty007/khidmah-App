import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/profile/widgets/points_journey_header.dart';

class PointsHistoryList extends StatelessWidget {
  const PointsHistoryList({
    super.key,
    required this.entries,
    required this.period,
    required this.onPeriodChanged,
  });

  final List<PointsHistoryEntry> entries;
  final PointsHistoryPeriod period;
  final ValueChanged<PointsHistoryPeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Points history',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              const Spacer(),
              _PeriodDropdown(
                period: period,
                onChanged: onPeriodChanged,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KhidmahColors.cardBorder),
              ),
              child: Text(
                'No points in this period',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: KhidmahColors.muted,
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KhidmahColors.cardBorder),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    PointsHistoryRow(entry: entries[i]),
                    if (i < entries.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: KhidmahColors.cardBorder,
                        indent: 14,
                        endIndent: 14,
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodDropdown extends StatelessWidget {
  const _PeriodDropdown({
    required this.period,
    required this.onChanged,
  });

  final PointsHistoryPeriod period;
  final ValueChanged<PointsHistoryPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openMenu(context),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                period.label,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: KhidmahColors.authMuted,
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down,
                size: 20,
                color: KhidmahColors.authMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final anchor = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(
          box.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final selected = await showMenu<PointsHistoryPeriod>(
      context: context,
      position: anchor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      items: PointsHistoryPeriod.values
          .map(
            (p) => PopupMenuItem(
              value: p,
              child: Text(
                p.label,
                style: GoogleFonts.outfit(
                  fontWeight: p == period ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          )
          .toList(),
    );

    if (selected != null) {
      onChanged(selected);
    }
  }
}

class PointsHistoryRow extends StatelessWidget {
  const PointsHistoryRow({super.key, required this.entry});

  final PointsHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final isPositive = entry.points >= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: Text(
              entry.shortDate,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KhidmahColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
                if (entry.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.subtitle!,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: KhidmahColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isPositive ? '+' : ''}${entry.points}',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isPositive ? const Color(0xFF27AE60) : KhidmahColors.amber,
            ),
          ),
        ],
      ),
    );
  }
}
