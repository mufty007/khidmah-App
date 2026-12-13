import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/availability_day_keys.dart';
import 'package:khidmah/data/repositories/profile_repository.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Interest options shared with Edit profile.
const kInterestOptions = <(String, IconData)>[
  ('Kitchen & food', Icons.restaurant_rounded),
  ('Childcare', Icons.child_care_rounded),
  ('Events', Icons.celebration_rounded),
  ('First aid', Icons.medical_services_outlined),
  ('Teaching', Icons.menu_book_rounded),
  ('Driving', Icons.directions_car_outlined),
  ('Fundraising', Icons.volunteer_activism_outlined),
  ('Admin', Icons.assignment_outlined),
  ('Clean-up', Icons.cleaning_services_outlined),
  ('Tech & media', Icons.devices_rounded),
];

const _slotKeys = ['am', 'pm', 'evening'];
const _slotLabels = ['Morning', 'Afternoon', 'Evening'];
const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// Post-sign-in setup: interests → organizations → availability.
class VolunteerIntroPage extends ConsumerStatefulWidget {
  const VolunteerIntroPage({super.key});

  @override
  ConsumerState<VolunteerIntroPage> createState() => _VolunteerIntroPageState();
}

class _VolunteerIntroPageState extends ConsumerState<VolunteerIntroPage> {
  int _step = 0;
  bool _saving = false;
  final Set<String> _interests = {};
  final Set<int> _days = {};
  final Set<String> _slots = {};
  bool _reminders = true;
  bool _prayerAlerts = true;
  bool _ramadanMode = false;
  bool _seeded = false;

  void _seed(ProfileData p) {
    if (_seeded) return;
    _seeded = true;
    _interests.addAll(p.skills);
    final prefs = p.notificationPreferences;
    _reminders = prefs['shift_reminders'] != false;
    _prayerAlerts = prefs['prayer_alerts'] != false;
    _ramadanMode = prefs['ramadan_mode'] == true;
  }

  Future<void> _finish({bool save = true}) async {
    setState(() => _saving = true);
    try {
      if (save) await _saveAll();
    } catch (_) {
      if (mounted) {
        nfToast(context, 'Some settings didn’t save — you can change them later in Profile.',
            error: true);
      }
    }
    await ref.read(preferencesServiceProvider).setVolunteerIntroComplete();
    ref.invalidate(introCompleteProvider);
    if (mounted) context.go('/home');
  }

  Future<void> _saveAll() async {
    final repo = ref.read(profileRepositoryProvider);
    final profile = await ref.read(profileDataProvider.future);
    final prefs = Map<String, dynamic>.from(profile.notificationPreferences)
      ..['shift_reminders'] = _reminders
      ..['prayer_alerts'] = _prayerAlerts
      ..['ramadan_mode'] = _ramadanMode;
    await repo.saveProfile(
      profile.copyWith(skills: _interests.toList(), notificationPreferences: prefs),
    );

    final vpId = profile.volunteerProfileId;
    if (vpId != null && _days.isNotEmpty && _slots.isNotEmpty) {
      final availability = <String, dynamic>{
        for (var d = 0; d < 7; d++)
          weekdayKeys[d]: {
            for (final s in _slotKeys) s: _days.contains(d) && _slots.contains(s),
          },
      };
      await ref.read(shiftsRepositoryProvider).saveAvailabilityAndPreferences(
            volunteerProfileId: vpId,
            availability: availability,
            goalsPatch: const {},
          );
      ref.invalidate(availabilityProvider);
    }
    ref.invalidate(profileDataProvider);
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileDataProvider);
    profile.whenData(_seed);

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  if (_step > 0)
                    NfBackPill(
                      label: 'Back',
                      onTap: () => setState(() => _step--),
                    )
                  else
                    Text(
                      'STEP ${_step + 1} OF 3',
                      style: NfType.overline(color: KhidmahColors.violet),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => _step < 2
                            ? setState(() => _step++)
                            : _finish(save: false),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 5,
                        decoration: BoxDecoration(
                          color: i <= _step ? KhidmahColors.amber : KhidmahColors.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: ListView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  children: switch (_step) {
                    0 => _interestsStep(),
                    1 => _communityStep(),
                    _ => _availabilityStep(),
                  },
                ),
              ),
            ),
            NfBottomBar(
              child: NfButton(
                label: _step == 2 ? 'Finish setup' : 'Continue',
                style: NfButtonStyle.night,
                loading: _saving,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _heading(String title, String body) => [
        Text(title, style: NfType.h1()),
        const SizedBox(height: 8),
        Text(body, style: NfType.body(color: KhidmahColors.inkMuted)),
        const SizedBox(height: 22),
      ];

  List<Widget> _interestsStep() => [
        ..._heading(
          'What do you love to do?',
          'Pick a few — we’ll suggest shifts that match. You can change these any time.',
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.3,
          children: [
            for (final (label, icon) in kInterestOptions)
              _InterestTile(
                label: label,
                icon: icon,
                selected: _interests.contains(label),
                onTap: () => setState(() {
                  _interests.contains(label)
                      ? _interests.remove(label)
                      : _interests.add(label);
                }),
              ),
          ],
        ),
      ];

  List<Widget> _communityStep() {
    final orgs = ref.watch(organizationMembershipsProvider);
    return [
      ..._heading(
        'Your community',
        'These are the masjids and groups you serve with. Points are earned per organization.',
      ),
      orgs.when(
        loading: () => const NfLoading(),
        error: (_, _) => NfError(
          onRetry: () => ref.invalidate(organizationMembershipsProvider),
        ),
        data: (list) => list.isEmpty
            ? const NfEmpty(
                icon: Icons.mosque_outlined,
                title: 'No organizations yet',
                message:
                    'When a coordinator adds you to their masjid or group, it will show up here.',
              )
            : NfListCard(
                children: [
                  for (final o in list)
                    NfRow(
                      leading: NfAvatar(name: o.name, imageUrl: o.logoUrl, size: 44),
                      title: o.name,
                      subtitle: [o.city, o.roleLabel]
                          .whereType<String>()
                          .where((s) => s.isNotEmpty)
                          .join(' · '),
                      trailing: const NfTag(
                        label: 'Joined',
                        tone: KhidmahTone.green,
                        icon: Icons.check_rounded,
                      ),
                    ),
                ],
              ),
      ),
    ];
  }

  List<Widget> _availabilityStep() => [
        ..._heading(
          'When can you serve?',
          'We’ll prioritise shifts in these windows.',
        ),
        Row(
          children: [
            for (var d = 0; d < 7; d++) ...[
              if (d > 0) const SizedBox(width: 6),
              Expanded(
                child: _DayToggle(
                  letter: _dayLetters[d],
                  label: weekdayKeys[d],
                  selected: _days.contains(d),
                  onTap: () => setState(
                    () => _days.contains(d) ? _days.remove(d) : _days.add(d),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _slotKeys.length; i++)
              NfChip(
                label: _slotLabels[i],
                icon: [
                  Icons.wb_sunny_outlined,
                  Icons.wb_twilight_rounded,
                  Icons.nights_stay_outlined,
                ][i],
                selected: _slots.contains(_slotKeys[i]),
                onTap: () => setState(() {
                  final k = _slotKeys[i];
                  _slots.contains(k) ? _slots.remove(k) : _slots.add(k);
                }),
              ),
          ],
        ),
        const SizedBox(height: 22),
        NfListCard(
          children: [
            NfSwitchRow(
              icon: Icons.notifications_active_outlined,
              tone: KhidmahTone.amber,
              title: 'Shift reminders',
              subtitle: '2 hours before, and when check-in opens',
              value: _reminders,
              onChanged: (v) => setState(() => _reminders = v),
            ),
            NfSwitchRow(
              icon: Icons.mosque_outlined,
              title: 'Prayer-time alerts',
              subtitle: 'Heads-up when a shift overlaps a prayer',
              value: _prayerAlerts,
              onChanged: (v) => setState(() => _prayerAlerts = v),
            ),
            NfSwitchRow(
              icon: Icons.nightlight_round,
              tone: KhidmahTone.rose,
              title: 'Ramadan mode',
              subtitle: 'Move suggestions to evenings & nights',
              value: _ramadanMode,
              onChanged: (v) => setState(() => _ramadanMode = v),
            ),
          ],
        ),
      ];
}

class _InterestTile extends StatelessWidget {
  const _InterestTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? KhidmahColors.night : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? KhidmahColors.night : KhidmahColors.line,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? KhidmahColors.amber : KhidmahColors.violet,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : KhidmahColors.ink,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle_rounded,
                      size: 18, color: KhidmahColors.amber),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayToggle extends StatelessWidget {
  const _DayToggle({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: selected ? KhidmahColors.amber : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? KhidmahColors.amber : KhidmahColors.line,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                letter,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected ? KhidmahColors.onAmber : KhidmahColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
