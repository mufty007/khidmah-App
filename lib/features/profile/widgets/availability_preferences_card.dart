import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

class AvailabilityPreferences {
  const AvailabilityPreferences({
    this.maxShiftsPerWeek = 2,
    this.travelDistanceMiles = 5,
    this.advanceNoticeDays = 1,
    this.ramadanMode = false,
  });

  final int maxShiftsPerWeek;
  final int travelDistanceMiles;
  final int advanceNoticeDays;
  final bool ramadanMode;

  AvailabilityPreferences copyWith({
    int? maxShiftsPerWeek,
    int? travelDistanceMiles,
    int? advanceNoticeDays,
    bool? ramadanMode,
  }) {
    return AvailabilityPreferences(
      maxShiftsPerWeek: maxShiftsPerWeek ?? this.maxShiftsPerWeek,
      travelDistanceMiles: travelDistanceMiles ?? this.travelDistanceMiles,
      advanceNoticeDays: advanceNoticeDays ?? this.advanceNoticeDays,
      ramadanMode: ramadanMode ?? this.ramadanMode,
    );
  }

  Map<String, dynamic> toGoalsPatch() => {
        'max_shifts_per_week': maxShiftsPerWeek,
        'travel_distance_miles': travelDistanceMiles,
        'advance_notice_days': advanceNoticeDays,
        'ramadan_mode': ramadanMode,
      };

  static AvailabilityPreferences fromGoals(Map<String, dynamic>? goals) {
    if (goals == null) return const AvailabilityPreferences();
    return AvailabilityPreferences(
      maxShiftsPerWeek: (goals['max_shifts_per_week'] as num?)?.toInt() ?? 2,
      travelDistanceMiles:
          (goals['travel_distance_miles'] as num?)?.toInt() ?? 5,
      advanceNoticeDays: (goals['advance_notice_days'] as num?)?.toInt() ?? 1,
      ramadanMode: goals['ramadan_mode'] == true,
    );
  }
}

class AvailabilityPreferencesCard extends StatelessWidget {
  const AvailabilityPreferencesCard({
    super.key,
    required this.prefs,
    required this.onChanged,
  });

  final AvailabilityPreferences prefs;
  final ValueChanged<AvailabilityPreferences> onChanged;

  static const _maxShiftOptions = [1, 2, 3, 4, 5];
  static const _distanceOptions = [2, 5, 10, 15, 25];
  static const _noticeOptions = [0, 1, 2, 3, 7];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
          _PrefRow(
            label: 'Max shifts per week',
            child: _PrefDropdown<int>(
              value: prefs.maxShiftsPerWeek,
              items: _maxShiftOptions,
              labelBuilder: (v) => '$v',
              onChanged: (v) =>
                  onChanged(prefs.copyWith(maxShiftsPerWeek: v)),
            ),
          ),
          _divider(),
          _PrefRow(
            label: 'Travel distance',
            child: _PrefDropdown<int>(
              value: prefs.travelDistanceMiles,
              items: _distanceOptions,
              labelBuilder: (v) => '$v mi',
              onChanged: (v) =>
                  onChanged(prefs.copyWith(travelDistanceMiles: v)),
            ),
          ),
          _divider(),
          _PrefRow(
            label: 'Advance notice',
            child: _PrefDropdown<int>(
              value: prefs.advanceNoticeDays,
              items: _noticeOptions,
              labelBuilder: (v) => v == 0 ? 'Same day' : '$v day${v == 1 ? '' : 's'}',
              onChanged: (v) =>
                  onChanged(prefs.copyWith(advanceNoticeDays: v)),
            ),
          ),
          _divider(),
          Container(
            color: KhidmahColors.discoverBadgeBg.withValues(alpha: 0.5),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ramadan mode',
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: KhidmahColors.discoverNavy,
                        ),
                      ),
                      Text(
                        'Prefer evening shifts during Ramadan',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: KhidmahColors.discoverTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: prefs.ramadanMode,
                  activeThumbColor: KhidmahColors.discoverOrange,
                  onChanged: (v) => onChanged(prefs.copyWith(ramadanMode: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
        height: 1,
        color: KhidmahColors.cardBorder.withValues(alpha: 0.6),
      );
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: KhidmahColors.discoverNavy,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _PrefDropdown<T> extends StatelessWidget {
  const _PrefDropdown({
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: KhidmahColors.discoverBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: KhidmahColors.discoverNavy,
          ),
          items: items
              .map(
                (v) => DropdownMenuItem(
                  value: v,
                  child: Text(labelBuilder(v)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
