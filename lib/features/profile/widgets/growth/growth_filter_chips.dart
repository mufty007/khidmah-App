import 'package:flutter/material.dart';
import 'package:khidmah/features/shared/widgets/khidmah_filter_chips.dart';

/// Growth-specific alias for the shared filter chip component.
class GrowthFilterChips<T> extends StatelessWidget {
  const GrowthFilterChips({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.labelFor,
    this.activeColor,
    this.activeTextColor,
    this.darkTrack = false,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelFor;
  final Color? activeColor;
  final Color? activeTextColor;
  final bool darkTrack;

  @override
  Widget build(BuildContext context) {
    return KhidmahFilterChips<T>(
      values: values,
      selected: selected,
      onSelected: onSelected,
      labelFor: labelFor,
      activeColor: activeColor,
      activeTextColor: activeTextColor,
      darkTrack: darkTrack,
    );
  }
}
