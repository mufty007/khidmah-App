import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Celebration after checking out of a shift.
class ShiftCompletePage extends ConsumerWidget {
  const ShiftCompletePage({super.key, required this.args});
  final ShiftCompleteArgs args;

  void _done(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/home');

  static String _h(double h) {
    final r = (h * 10).round() / 10;
    return r == r.roundToDouble() ? '${r.toInt()}' : '$r';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = args.shift;
    final earned = (args.hours * kPointsPerHour).round();
    final dashboard = ref.watch(dashboardProvider).valueOrNull;
    final name = ref.watch(headerProfileProvider).valueOrNull?['name'] ?? '';
    final first = name.trim().split(RegExp(r'\s+')).first;

    // Points land on approval, so project the total including this shift.
    final points = (dashboard?.rewardPoints ?? 0) + earned;
    final level = volunteerLevel(points);
    final nextAt = level * 750;
    final toGo = pointsToNextLevel(points);
    final streak = dashboard?.currentStreak ?? 0;
    // Count served shifts from the (already refreshed) signup list, adding
    // this one only if the refresh hasn't picked it up yet.
    final servedShifts = (ref.watch(shiftsProvider).valueOrNull ?? const [])
        .where(
          (s) =>
              s.status != 'cancelled' &&
              (s.status == 'completed' || (s.hoursLogged ?? 0) > 0),
        )
        .toList();
    final served =
        servedShifts.length +
        (servedShifts.any((s) => s.id == args.shift.id) ? 0 : 1);

    return Scaffold(
      backgroundColor: KhidmahColors.night,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: NfNightSky()),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                children: [
                  Row(
                    children: [
                      Text(
                        'SHIFT COMPLETE',
                        style: NfType.overline(
                          color: KhidmahColors.amber,
                        ).copyWith(letterSpacing: 1.9),
                      ),
                      const Spacer(),
                      NfCircleButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        dark: true,
                        onTap: () => _done(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    first.isEmpty ? 'MashaAllah!' : 'MashaAllah, $first!',
                    style: NfType.h1(
                      color: Colors.white,
                    ).copyWith(fontSize: 32),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You served ${_h(args.hours)} hours at '
                    '${shift.opportunity.title}. Your coordinator will verify '
                    'your hours and the points land in your account.',
                    style: NfType.body(color: KhidmahColors.lavender),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '+${nfNumber(earned)}',
                        style: NfType.number(
                          color: KhidmahColors.amber,
                          size: 76,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'pts',
                        style: NfType.title(color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  NfHeroCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    radius: 20,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              '${nfNumber(points)} / ${nfNumber(nextAt)} pts',
                              style: NfType.label(
                                color: KhidmahColors.lavender,
                              ).copyWith(fontSize: 13),
                            ),
                            const Spacer(),
                            Flexible(
                              child: Text(
                                level >= 10
                                    ? 'Top level reached'
                                    : '${nfNumber(toGo)} to Level ${level + 1}'
                                          ' · ${volunteerLevelName(level + 1)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NfType.label(
                                  color: Colors.white,
                                ).copyWith(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        NfProgressBar(
                          value: levelProgress(points),
                          color: KhidmahColors.amber,
                          track: Colors.black.withValues(alpha: .35),
                          height: 8,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Tile(
                          icon: Icons.schedule_rounded,
                          value: '${_h(args.hours)}h',
                          label: 'served',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Tile(
                          icon: Icons.volunteer_activism_rounded,
                          value: nfNumber(served),
                          label: served == 1 ? 'shift' : 'shifts',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Tile(
                          icon: Icons.local_fire_department_rounded,
                          value: streak > 0 ? 'Week $streak' : 'Week 1',
                          label: 'streak',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        const NfIconTile(
                          icon: Icons.favorite_rounded,
                          tone: KhidmahTone.rose,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Thank your team',
                                style: NfType.title(size: 15),
                              ),
                              Text(
                                'Send kudos to someone you served with',
                                style: NfType.meta(size: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        NfButton(
                          label: 'Kudos',
                          icon: Icons.auto_awesome_rounded,
                          height: 42,
                          fontSize: 13.5,
                          expand: false,
                          onPressed: () =>
                              context.go('/profile/growth?tab=kudos'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: KhidmahColors.night,
        padding: EdgeInsets.fromLTRB(
          22,
          8,
          22,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NfButton(label: 'Done', onPressed: () => _done(context)),
            const SizedBox(height: 10),
            NfButton(
              label: 'Share my impact',
              icon: Icons.ios_share_rounded,
              style: NfButtonStyle.ghostDark,
              height: 48,
              fontSize: 14.5,
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(
                    text:
                        'I just served ${_h(args.hours)} hours volunteering '
                        'at ${shift.opportunity.title}. Find a way to serve '
                        'your community on Khidmah: $kWebAppBaseUrl',
                  ),
                );
                nfToast(context, 'Copied. Paste it anywhere to share.');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return NfHeroCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: KhidmahColors.amber),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: NfType.title(color: Colors.white, size: 18),
            ),
          ),
          Text(label, style: NfType.label(color: KhidmahColors.lavender)),
        ],
      ),
    );
  }
}
