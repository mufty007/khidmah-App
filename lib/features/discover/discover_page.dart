import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

enum DiscoverWhen { any, today, thisWeek, weekend }

enum DiscoverTime { morning, afternoon, evening }

const _serviceTypes = <(String, IconData, List<String>)>[
  (
    'Kitchen',
    Icons.soup_kitchen_outlined,
    ['kitchen', 'food', 'iftar', 'meal', 'cook', 'pantry'],
  ),
  (
    'Childcare',
    Icons.child_care_outlined,
    ['child', 'kid', 'youth', 'nursery'],
  ),
  (
    'Events',
    Icons.celebration_outlined,
    ['event', 'eid', 'carnival', 'festival', 'family night', 'potluck'],
  ),
  (
    'Teaching',
    Icons.menu_book_outlined,
    ['teach', 'class', 'school', 'tutor', 'quran', 'knowledge'],
  ),
  (
    'Clean-up',
    Icons.cleaning_services_outlined,
    ['clean', 'setup', 'set up', 'janitor'],
  ),
  (
    'Driving',
    Icons.directions_car_outlined,
    ['driv', 'transport', 'parking', 'delivery'],
  ),
];

/// Filters from the Discover filter sheet (the chip row and search live
/// alongside them).
class DiscoverFilters {
  const DiscoverFilters({
    this.when = DiscoverWhen.any,
    this.times = const {},
    this.types = const {},
    this.gender = 'all',
    this.teamOnly = false,
  });

  final DiscoverWhen when;
  final Set<DiscoverTime> times;
  final Set<String> types;
  final String gender;
  final bool teamOnly;

  int get activeCount =>
      (when != DiscoverWhen.any ? 1 : 0) +
      times.length +
      types.length +
      (gender != 'all' ? 1 : 0) +
      (teamOnly ? 1 : 0);

  DiscoverFilters copyWith({
    DiscoverWhen? when,
    Set<DiscoverTime>? times,
    Set<String>? types,
    String? gender,
    bool? teamOnly,
  }) => DiscoverFilters(
    when: when ?? this.when,
    times: times ?? this.times,
    types: types ?? this.types,
    gender: gender ?? this.gender,
    teamOnly: teamOnly ?? this.teamOnly,
  );
}

final discoverFiltersProvider = StateProvider<DiscoverFilters>(
  (ref) => const DiscoverFilters(),
);

int _spotsLeft(OpportunityItem o) =>
    o.volunteersNeeded == null ? 99 : (o.volunteersNeeded! - o.signupCount);

String? _typeOf(OpportunityItem o) {
  final hay = '${o.title} ${o.departmentName ?? ''}'.toLowerCase();
  for (final (label, _, keys) in _serviceTypes) {
    if (keys.any(hay.contains)) return label;
  }
  return null;
}

bool _matches(
  OpportunityItem o,
  DiscoverFilters f,
  DiscoverChip chip,
  String q,
) {
  if (o.isPast) return false;
  final local = o.startTime.toLocal();
  if (q.isNotEmpty) {
    final hay =
        '${o.title} ${o.organizationName} ${o.departmentName ?? ''} ${o.location ?? ''}'
            .toLowerCase();
    if (!hay.contains(q)) return false;
  }
  final type = _typeOf(o);
  final chipOk = switch (chip) {
    DiscoverChip.all => true,
    DiscoverChip.thisWeek => isThisWeek(o.startTime),
    DiscoverChip.withTeam =>
      (o.volunteersNeeded ?? 0) >= 2 && _spotsLeft(o) >= 2,
    DiscoverChip.kitchen => type == 'Kitchen',
    DiscoverChip.events => type == 'Events',
  };
  if (!chipOk) return false;

  final now = DateTime.now();
  final whenOk = switch (f.when) {
    DiscoverWhen.any => true,
    DiscoverWhen.today =>
      local.year == now.year &&
          local.month == now.month &&
          local.day == now.day,
    DiscoverWhen.thisWeek => isThisWeek(o.startTime),
    DiscoverWhen.weekend =>
      (local.weekday == DateTime.saturday ||
              local.weekday == DateTime.sunday) &&
          local.difference(now).inDays < 7,
  };
  if (!whenOk) return false;

  if (f.times.isNotEmpty) {
    final slot = local.hour < 12
        ? DiscoverTime.morning
        : local.hour < 17
        ? DiscoverTime.afternoon
        : DiscoverTime.evening;
    if (!f.times.contains(slot)) return false;
  }
  if (f.types.isNotEmpty && !f.types.contains(type)) return false;
  if (f.gender != 'all') {
    final g = o.genderPreference;
    if (!(g == null || g == 'any' || g == 'all' || g == f.gender)) return false;
  }
  if (f.teamOnly && !((o.volunteersNeeded ?? 0) >= 2 && _spotsLeft(o) >= 2)) {
    return false;
  }
  return true;
}

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters(List<OpportunityItem> items) async {
    final chip = ref.read(discoverChipFilterProvider);
    final q = _search.text.trim().toLowerCase();
    final result = await showNfSheet<DiscoverFilters>(
      context,
      builder: (ctx) => _FilterSheet(
        initial: ref.read(discoverFiltersProvider),
        countFor: (f) => items.where((o) => _matches(o, f, chip, q)).length,
      ),
    );
    if (result != null) {
      ref.read(discoverFiltersProvider.notifier).state = result;
    }
  }

  @override
  Widget build(BuildContext context) {
    final discover = ref.watch(discoverProvider);
    final chip = ref.watch(discoverChipFilterProvider);
    final filters = ref.watch(discoverFiltersProvider);
    final items = discover.valueOrNull?.items ?? const <OpportunityItem>[];
    final q = _search.text.trim().toLowerCase();
    final weekCount = items
        .where((o) => !o.isPast && isThisWeek(o.startTime))
        .length;

    final shown = items.where((o) => _matches(o, filters, chip, q)).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final now = DateTime.now();
    final closing = shown
        .where(
          (o) =>
              !o.isSignedUp &&
              !o.isFull &&
              (o.isUrgent ||
                  (o.startTime.difference(now).inHours < 48 &&
                      _spotsLeft(o) <= 3)),
        )
        .take(3)
        .toList();
    final rest = shown.where((o) => !closing.contains(o)).toList();

    return NfPage(
      title: 'Discover',
      subtitle: discover.isLoading
          ? 'Finding ways to serve…'
          : '$weekCount ${weekCount == 1 ? 'way' : 'ways'} to serve this week',
      inShell: true,
      onRefresh: () async {
        ref.invalidate(discoverProvider);
        await ref.read(discoverProvider.future);
      },
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: NfSearchField(
                controller: _search,
                hint: 'Search shifts',
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Material(
                  color: KhidmahColors.night,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openFilters(items),
                    child: const SizedBox(
                      width: 52,
                      height: 52,
                      child: Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ),
                ),
                if (filters.activeCount > 0)
                  Positioned(
                    top: -5,
                    right: -5,
                    child: NfCountBadge(
                      count: filters.activeCount,
                      ring: KhidmahColors.page,
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        NfFullBleed(
          child: NfChipBar(
            labels: const [
              'All',
              'This week',
              'With a team',
              'Kitchen',
              'Events',
            ],
            selected: chip.index,
            onSelected: (i) =>
                ref.read(discoverChipFilterProvider.notifier).state =
                    DiscoverChip.values[i],
          ),
        ),
        ...discover.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: NfLoading(),
            ),
          ],
          error: (_, _) => [
            const SizedBox(height: 24),
            NfError(onRetry: () => ref.invalidate(discoverProvider)),
          ],
          data: (_) {
            if (shown.isEmpty) {
              return [
                const SizedBox(height: 24),
                NfCard(
                  child: NfEmpty(
                    icon: Icons.search_off_rounded,
                    title: 'No shifts match',
                    message: 'Try another search, or loosen your filters.',
                    actionLabel: filters.activeCount > 0
                        ? 'Clear filters'
                        : null,
                    onAction: filters.activeCount > 0
                        ? () =>
                              ref.read(discoverFiltersProvider.notifier).state =
                                  const DiscoverFilters()
                        : null,
                  ),
                ),
              ];
            }
            return [
              if (closing.isNotEmpty) ...[
                const NfSectionHeader(title: 'Closing soon'),
                for (final o in closing) _ShiftCard(o: o, urgent: true),
              ],
              if (rest.isNotEmpty) ...[
                NfSectionHeader(
                  title: chip == DiscoverChip.thisWeek
                      ? 'This week'
                      : 'Coming up',
                  padding: EdgeInsets.only(
                    top: closing.isEmpty ? 24 : 16,
                    bottom: 12,
                  ),
                ),
                for (final o in rest) _ShiftCard(o: o),
              ],
            ];
          },
        ),
      ],
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard({required this.o, this.urgent = false});
  final OpportunityItem o;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final type = _typeOf(o);
    final icon =
        _serviceTypes.where((t) => t.$1 == type).map((t) => t.$2).firstOrNull ??
        Icons.volunteer_activism_outlined;
    final tone = urgent
        ? KhidmahTone.amber
        : switch (type) {
            'Kitchen' => KhidmahTone.violet,
            'Childcare' => KhidmahTone.blue,
            'Events' => KhidmahTone.rose,
            'Teaching' => KhidmahTone.green,
            _ => KhidmahTone.violet,
          };
    final hours = o.endTime.difference(o.startTime).inMinutes / 60;
    final pts = (hours * kPointsPerHour).round();
    final need = o.volunteersNeeded;
    final fill = need == null || need == 0
        ? 0.0
        : (o.signupCount / need).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NfCard(
        onTap: () => context.push('/discover/${o.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NfIconTile(icon: icon, tone: tone, size: 46, radius: 15),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: NfType.title(),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatOpportunitySubtitle(o),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: NfType.meta(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                NfTag(
                  label: formatOpportunityTimeBadge(o.startTime).toUpperCase(),
                  tone: urgent ? KhidmahTone.amber : KhidmahTone.violet,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                NfPointsPill(points: pts),
                const SizedBox(width: 10),
                Expanded(
                  child: need == null
                      ? const SizedBox.shrink()
                      : NfProgressBar(
                          value: fill,
                          height: 7,
                          color: fill >= .7
                              ? KhidmahColors.green
                              : KhidmahColors.amber,
                        ),
                ),
                const SizedBox(width: 10),
                Text(
                  o.isSignedUp
                      ? 'You’re in'
                      : need == null
                      ? 'Open'
                      : o.isFull
                      ? 'Full'
                      : '${o.signupCount}/$need spots',
                  style: NfType.meta(
                    size: 12.5,
                    color: o.isSignedUp
                        ? KhidmahColors.green
                        : KhidmahColors.inkMuted,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.countFor});
  final DiscoverFilters initial;
  final int Function(DiscoverFilters) countFor;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late DiscoverFilters _f = widget.initial;

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(text, style: NfType.overline()),
  );

  Widget _wrap(List<Widget> chips) =>
      Wrap(spacing: 8, runSpacing: 8, children: chips);

  @override
  Widget build(BuildContext context) {
    final count = widget.countFor(_f);
    return NfSheetBody(
      title: 'Filters',
      trailing: NfLink(
        label: 'Reset',
        chevron: false,
        onTap: () => setState(() => _f = const DiscoverFilters()),
      ),
      footer: NfButton(
        label: count == 0
            ? 'No shifts match'
            : 'Show $count ${count == 1 ? 'shift' : 'shifts'}',
        style: NfButtonStyle.night,
        onPressed: () => Navigator.of(context).pop(_f),
      ),
      children: [
        _label('WHEN'),
        _wrap([
          for (final (w, l) in const [
            (DiscoverWhen.any, 'Any time'),
            (DiscoverWhen.today, 'Today'),
            (DiscoverWhen.thisWeek, 'This week'),
            (DiscoverWhen.weekend, 'Weekend'),
          ])
            NfChip(
              label: l,
              selected: _f.when == w,
              onTap: () => setState(() => _f = _f.copyWith(when: w)),
            ),
        ]),
        _label('TIME OF DAY'),
        _wrap([
          for (final (t, l, i) in const [
            (DiscoverTime.morning, 'Morning', Icons.wb_twilight_rounded),
            (DiscoverTime.afternoon, 'Afternoon', Icons.wb_sunny_outlined),
            (DiscoverTime.evening, 'Evening', Icons.nightlight_outlined),
          ])
            NfChip(
              label: l,
              icon: i,
              selected: _f.times.contains(t),
              onTap: () => setState(() {
                final next = {..._f.times};
                if (!next.remove(t)) next.add(t);
                _f = _f.copyWith(times: next);
              }),
            ),
        ]),
        _label('TYPE OF SERVICE'),
        _wrap([
          for (final (l, i, _) in _serviceTypes)
            NfChip(
              label: l,
              icon: i,
              selected: _f.types.contains(l),
              onTap: () => setState(() {
                final next = {..._f.types};
                if (!next.remove(l)) next.add(l);
                _f = _f.copyWith(types: next);
              }),
            ),
        ]),
        _label('SHIFT IS FOR'),
        NfSegmented(
          labels: const ['Everyone', 'Sisters', 'Brothers'],
          selected: switch (_f.gender) {
            'female' => 1,
            'male' => 2,
            _ => 0,
          },
          onSelected: (i) => setState(
            () => _f = _f.copyWith(gender: const ['all', 'female', 'male'][i]),
          ),
        ),
        const SizedBox(height: 18),
        NfListCard(
          children: [
            NfSwitchRow(
              icon: Icons.groups_2_outlined,
              title: 'Team-friendly only',
              subtitle: 'Shifts with room for your whole team',
              value: _f.teamOnly,
              onChanged: (v) => setState(() => _f = _f.copyWith(teamOnly: v)),
            ),
          ],
        ),
      ],
    );
  }
}
