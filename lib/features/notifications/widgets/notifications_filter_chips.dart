import 'package:flutter/material.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:khidmah/features/shared/widgets/khidmah_filter_chips.dart';

class NotificationsFilterChips extends StatelessWidget {
  const NotificationsFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final InboxCategoryFilter selected;
  final ValueChanged<InboxCategoryFilter> onSelected;

  static const _labels = {
    InboxCategoryFilter.all: 'All',
    InboxCategoryFilter.shifts: 'Shifts',
    InboxCategoryFilter.points: 'Points',
    InboxCategoryFilter.social: 'Social',
  };

  @override
  Widget build(BuildContext context) {
    return KhidmahFilterChips<InboxCategoryFilter>(
      values: InboxCategoryFilter.values,
      selected: selected,
      onSelected: onSelected,
      labelFor: (chip) => _labels[chip]!,
    );
  }
}
