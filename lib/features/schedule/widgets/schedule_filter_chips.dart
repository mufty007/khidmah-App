import 'package:flutter/material.dart';
import 'package:khidmah/features/shared/widgets/khidmah_filter_chips.dart';

class ScheduleFilterChips extends StatelessWidget {
  const ScheduleFilterChips({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _labels = ['All', 'This week', 'Upcoming', 'Past'];

  @override
  Widget build(BuildContext context) {
    return KhidmahFilterChips<int>(
      values: List.generate(_labels.length, (i) => i),
      selected: selectedIndex,
      onSelected: onSelected,
      labelFor: (i) => _labels[i],
    );
  }
}
