import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/availability_day_keys.dart';

const _dayLabels = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

const _slotRows = [
  ('am', 'Morning', 'Fajr – Dhuhr'),
  ('pm', 'Afternoon', 'Dhuhr – Asr'),
  ('evening', 'Evening', 'Asr – Isha'),
];

class AvailabilityGridCard extends StatelessWidget {
  const AvailabilityGridCard({
    super.key,
    required this.grid,
    required this.onToggle,
  });

  final Map<String, Map<String, bool>> grid;
  final void Function(String day, String slot) onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 72),
              for (final label in _dayLabels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final slot in _slotRows) ...[
            _SlotRow(
              slotKey: slot.$1,
              label: slot.$2,
              subtitle: slot.$3,
              grid: grid,
              onToggle: onToggle,
            ),
            if (slot.$1 != 'evening') const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slotKey,
    required this.label,
    required this.subtitle,
    required this.grid,
    required this.onToggle,
  });

  final String slotKey;
  final String label;
  final String subtitle;
  final Map<String, Map<String, bool>> grid;
  final void Function(String day, String slot) onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              Text(
                subtitle,
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  color: KhidmahColors.discoverTextMuted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        for (final day in weekdayKeys)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: _GridCell(
                selected: grid[day]?[slotKey] ?? false,
                onTap: () => onToggle(day, slotKey),
              ),
            ),
          ),
      ],
    );
  }
}

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? KhidmahColors.discoverOrange.withValues(alpha: 0.2)
          : KhidmahColors.discoverBackground,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 1,
          child: selected
              ? const Icon(
                  Icons.check_rounded,
                  color: KhidmahColors.discoverOrange,
                  size: 18,
                )
              : null,
        ),
      ),
    );
  }
}
