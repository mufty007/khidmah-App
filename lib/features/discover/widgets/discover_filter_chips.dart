import 'package:flutter/material.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/features/shared/widgets/khidmah_filter_chips.dart';

class DiscoverFilterChips extends StatelessWidget {
  const DiscoverFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final DiscoverChip selected;
  final ValueChanged<DiscoverChip> onSelected;

  static const _labels = {
    DiscoverChip.all: 'All',
    DiscoverChip.thisWeek: 'This week',
    DiscoverChip.withTeam: 'With a team',
    DiscoverChip.kitchen: 'Kitchen',
    DiscoverChip.events: 'Events',
  };

  @override
  Widget build(BuildContext context) {
    return KhidmahFilterChips<DiscoverChip>(
      values: DiscoverChip.values,
      selected: selected,
      onSelected: onSelected,
      labelFor: (chip) => _labels[chip]!,
    );
  }
}
