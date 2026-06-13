import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/availability_day_keys.dart';
import 'package:khidmah/core/utils/profile_display.dart';
import 'package:khidmah/features/profile/widgets/availability_grid_card.dart';
import 'package:khidmah/features/profile/widgets/availability_preferences_card.dart';
import 'package:khidmah/features/profile/widgets/profile_subpage_header.dart';

const _slotKeys = ['am', 'pm', 'evening'];

class AvailabilityPage extends ConsumerStatefulWidget {
  const AvailabilityPage({super.key});

  @override
  ConsumerState<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends ConsumerState<AvailabilityPage> {
  Map<String, Map<String, bool>> _grid = {};
  AvailabilityPreferences _prefs = const AvailabilityPreferences();
  String? _volunteerProfileId;
  List<dynamic> _blackoutDates = [];
  bool _initialized = false;
  bool _saving = false;

  void _initFromData(Map<String, dynamic>? data) {
    if (data == null || _initialized) return;
    _volunteerProfileId = data['id'] as String?;
    _grid = normalizeAvailabilityMap(
      data['availability'] as Map<String, dynamic>?,
      _slotKeys,
    );
    for (final day in weekdayKeys) {
      _grid.putIfAbsent(
        day,
        () => {for (final s in _slotKeys) s: false},
      );
    }
    final goals = data['goals'] as Map<String, dynamic>?;
    _prefs = AvailabilityPreferences.fromGoals(goals);
    final bd = data['blackout_dates'];
    if (bd is List) _blackoutDates = List<dynamic>.from(bd);
    _initialized = true;
  }

  void _toggle(String day, String slot) {
    setState(() {
      final slots = Map<String, bool>.from(_grid[day] ?? {});
      slots[slot] = !(slots[slot] ?? false);
      _grid[day] = slots;
    });
  }

  Future<void> _save() async {
    if (_volunteerProfileId == null || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(shiftsRepositoryProvider).saveAvailabilityAndPreferences(
            volunteerProfileId: _volunteerProfileId!,
            availability: Map<String, dynamic>.from(
              _grid.map(
                (k, v) => MapEntry(k, Map<String, dynamic>.from(v)),
              ),
            ),
            goalsPatch: _prefs.toGoalsPatch(),
            blackoutDates: _blackoutDates,
          );
      ref.invalidate(availabilityProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Availability saved')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avail = ref.watch(availabilityProvider);

    return ColoredBox(
      color: KhidmahColors.discoverBackground,
      child: avail.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
        error: (e, _) => Center(child: Text('$e')),
        data: (data) {
          _initFromData(data);

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: KhidmahColors.primary,
                  onRefresh: () async => ref.invalidate(availabilityProvider),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: ProfileSubpageHeader(
                          title: 'My Availability',
                          subtitle:
                              'Set when you\'re free — we\'ll match you with shifts that fit.',
                          onBack: () => context.pop(),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                      SliverToBoxAdapter(
                        child: AvailabilityGridCard(
                          grid: _grid,
                          onToggle: _toggle,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          child: Text(
                            formatAvailabilityWindowsSummary(_grid),
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              color: KhidmahColors.discoverTextMuted,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                          child: Text(
                            'Preferences',
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: KhidmahColors.discoverNavy,
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: AvailabilityPreferencesCard(
                          prefs: _prefs,
                          onChanged: (p) => setState(() => _prefs = p),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 100)),
                    ],
                  ),
                ),
              ),
              Container(
                color: KhidmahColors.discoverBackground,
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: KhidmahColors.discoverNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Save availability',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
