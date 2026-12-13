import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/discover/widgets/discover_filter_chips.dart';
import 'package:khidmah/features/discover/widgets/discover_opportunity_card.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';
import 'package:khidmah/features/shared/widgets/khidmah_page_scaffold.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  String _search = '';
  bool _showFilters = false;

  List<OpportunityItem> _applyFilters(List<OpportunityItem> items) {
    final chip = ref.read(discoverChipFilterProvider);
    final gender = ref.read(discoverGenderFilterProvider);
    final dept = ref.read(discoverDepartmentFilterProvider);
    final age = ref.read(discoverAgeFilterProvider);
    final urgentOnly = ref.read(discoverUrgentOnlyProvider);

    var result = items;

    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      result = result
          .where(
            (o) =>
                o.title.toLowerCase().contains(q) ||
                o.organizationName.toLowerCase().contains(q) ||
                (o.departmentName?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }

    result = switch (chip) {
      DiscoverChip.thisWeek =>
        result.where((o) => isThisWeek(o.startTime)).toList(),
      DiscoverChip.withTeam => result
          .where(
            (o) => o.volunteersNeeded != null && o.volunteersNeeded! >= 2,
          )
          .toList(),
      DiscoverChip.kitchen => result
          .where(
            (o) => o.departmentName?.toLowerCase().contains('kitchen') ?? false,
          )
          .toList(),
      DiscoverChip.events => result
          .where(
            (o) =>
                (o.departmentName?.toLowerCase().contains('event') ?? false) ||
                o.title.toLowerCase().contains('event'),
          )
          .toList(),
      DiscoverChip.all => result,
    };

    if (gender != 'all') {
      result = result
          .where(
            (o) =>
                o.genderPreference == null ||
                o.genderPreference == 'any' ||
                o.genderPreference == gender,
          )
          .toList();
    }

    if (dept != 'all') {
      result = result.where((o) => o.departmentId == dept).toList();
    }

    if (age == 'with_limit') {
      result = result
          .where((o) => o.minAge != null || o.maxAge != null)
          .toList();
    }

    if (urgentOnly) {
      result = result.where((o) => o.isUrgent).toList();
    }

    return result;
  }

  int _weekCount(List<OpportunityItem> items) {
    return items
        .where((o) => !o.isPast && isThisWeek(o.startTime))
        .length;
  }

  Map<String, String> _departmentsFrom(List<OpportunityItem> items) {
    final map = <String, String>{};
    for (final o in items) {
      if (o.departmentId != null && o.departmentName != null) {
        map[o.departmentId!] = o.departmentName!;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final discover = ref.watch(discoverProvider);
    final chipFilter = ref.watch(discoverChipFilterProvider);
    final genderFilter = ref.watch(discoverGenderFilterProvider);
    final deptFilter = ref.watch(discoverDepartmentFilterProvider);
    final ageFilter = ref.watch(discoverAgeFilterProvider);
    final urgentOnly = ref.watch(discoverUrgentOnlyProvider);

    return discover.when(
      loading: () => const KhidmahPageScaffold(
        title: 'Discover',
        body: Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
      ),
      error: (e, _) => KhidmahPageScaffold(
        title: 'Discover',
        body: Center(child: Text('Error: $e')),
      ),
      data: (data) {
          final items = _applyFilters(data.items);
          final departments = _departmentsFrom(data.items);
          final weekCount = _weekCount(items);
          final closingSoon =
              items.where((o) => o.isUrgent && !o.isPast).toList();
          final thisWeek = items
              .where((o) => !o.isUrgent && isThisWeek(o.startTime) && !o.isPast)
              .toList();
          final activeFilters = [
            if (genderFilter != 'all') 1,
            if (deptFilter != 'all') 1,
            if (ageFilter != 'all') 1,
            if (urgentOnly) 1,
          ].length;

          return KhidmahPageScaffold(
            title: 'Discover',
            subtitle: '$weekCount ways to serve this week',
            headerFooter: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Try "kitchen", "eid", "saturday"...',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterButton(
                      activeFilters: activeFilters,
                      isOpen: _showFilters,
                      onTap: () =>
                          setState(() => _showFilters = !_showFilters),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DiscoverFilterChips(
                  selected: chipFilter,
                  onSelected: (chip) {
                    ref.read(discoverChipFilterProvider.notifier).state = chip;
                  },
                ),
                if (_showFilters) ...[
                  const SizedBox(height: 12),
                  if (activeFilters > 0)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          ref
                              .read(discoverGenderFilterProvider.notifier)
                              .state = 'all';
                          ref
                              .read(discoverDepartmentFilterProvider.notifier)
                              .state = 'all';
                          ref.read(discoverAgeFilterProvider.notifier).state =
                              'all';
                          ref.read(discoverUrgentOnlyProvider.notifier).state =
                              false;
                        },
                        child: const Text('Clear filters'),
                      ),
                    ),
                  const SizedBox(height: 4),
                  _FilterDropdown(
                    label: 'Gender',
                    value: genderFilter,
                    items: const {
                      'all': 'Any gender',
                      'male': 'Brothers only',
                      'female': 'Sisters only',
                    },
                    onChanged: (v) => ref
                        .read(discoverGenderFilterProvider.notifier)
                        .state = v,
                  ),
                  const SizedBox(height: 10),
                  _FilterDropdown(
                    label: 'Department',
                    value: deptFilter,
                    items: {
                      'all': 'All departments',
                      ...departments.map((k, v) => MapEntry(k, v)),
                    },
                    onChanged: (v) => ref
                        .read(discoverDepartmentFilterProvider.notifier)
                        .state = v,
                  ),
                  const SizedBox(height: 10),
                  _FilterDropdown(
                    label: 'Age limit',
                    value: ageFilter,
                    items: const {
                      'all': 'All ages',
                      'with_limit': 'Has age requirement',
                    },
                    onChanged: (v) =>
                        ref.read(discoverAgeFilterProvider.notifier).state = v,
                  ),
                ],
              ],
            ),
            body: RefreshIndicator(
              color: KhidmahColors.primary,
              onRefresh: () async => ref.invalidate(discoverProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  const SizedBox(height: 8),
                if (closingSoon.isEmpty && thisWeek.isEmpty)
                  const KhidmahEmptyState(
                    icon: Icons.calendar_month_outlined,
                    title: 'No opportunities found',
                    subtitle: 'Try another filter or check back soon.',
                  )
                else ...[
                  if (closingSoon.isNotEmpty) ...[
                    Text(
                      'Closing soon',
                      style: KhidmahTypography.title(
                        color: KhidmahColors.discoverNavy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...closingSoon.map(
                      (o) => DiscoverOpportunityCard(
                        opportunity: o,
                        variant: DiscoverCardVariant.closingSoon,
                        onTap: () => context.push('/discover/${o.id}'),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (thisWeek.isNotEmpty) ...[
                    Text(
                      'This week',
                      style: KhidmahTypography.title(
                        color: KhidmahColors.discoverNavy,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...thisWeek.map(
                      (o) => DiscoverOpportunityCard(
                        opportunity: o,
                        variant: DiscoverCardVariant.thisWeek,
                        onTap: () => context.push('/discover/${o.id}'),
                      ),
                    ),
                  ],
                ],
                ],
              ),
            ),
          );
        },
      );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.activeFilters,
    required this.isOpen,
    required this.onTap,
  });

  final int activeFilters;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: KhidmahColors.cardBorder),
              ),
              child: Icon(
                isOpen ? Icons.tune : Icons.tune_outlined,
                color: activeFilters > 0
                    ? KhidmahColors.discoverNavy
                    : KhidmahColors.discoverNavy,
                size: 22,
              ),
            ),
          ),
        ),
        if (activeFilters > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: KhidmahColors.discoverOrange,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$activeFilters',
                style: GoogleFonts.outfit(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: items.containsKey(value) ? value : 'all',
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
      items: items.entries
          .map(
            (e) => DropdownMenuItem(
              value: e.key,
              child: Text(e.value),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
