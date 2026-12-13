import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Past shifts: hours served, verification status and a path to a
/// certificate.
class PastShiftsPage extends ConsumerStatefulWidget {
  const PastShiftsPage({super.key});

  @override
  ConsumerState<PastShiftsPage> createState() => _PastShiftsPageState();
}

class _PastShiftsPageState extends ConsumerState<PastShiftsPage> {
  int _period = 0; // 0 all · 1 this year · 2 this month

  bool _inPeriod(DateTime d) {
    final now = DateTime.now();
    return switch (_period) {
      1 => d.year == now.year,
      2 => d.year == now.year && d.month == now.month,
      _ => true,
    };
  }

  static bool _served(UpcomingShift s) =>
      s.status == 'completed' || (s.hoursLogged ?? 0) > 0;

  static String _h(double h) {
    final r = (h * 10).round() / 10;
    return r == r.roundToDouble() ? '${r.toInt()}' : '$r';
  }

  @override
  Widget build(BuildContext context) {
    final shiftsAsync = ref.watch(shiftsProvider);
    final now = DateTime.now();

    return NfPage(
      backLabel: 'Schedule',
      title: 'Past shifts',
      onRefresh: () async => ref.invalidate(shiftsProvider),
      children: shiftsAsync.when(
        loading: () => const [NfLoading()],
        error: (e, _) => [
          NfEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn’t load past shifts',
            message: 'Pull down to try again.',
            actionLabel: 'Try again',
            onAction: () => ref.invalidate(shiftsProvider),
          ),
        ],
        data: (all) {
          final past =
              all
                  .where(
                    (s) =>
                        s.status != 'cancelled' &&
                        (_served(s) || s.effectiveEnd.isBefore(now)),
                  )
                  .where((s) => _inPeriod(s.effectiveStart))
                  .toList()
                ..sort((a, b) => b.effectiveStart.compareTo(a.effectiveStart));
          final served = past.where(_served).toList();
          final hours = served.fold<double>(
            0,
            (sum, s) => sum + ((s.hoursLogged ?? 0).toDouble()),
          );
          final verified = served
              .where((s) => (s.hoursStatus ?? '') == 'approved')
              .length;
          final avg = served.isEmpty ? 0.0 : hours / served.length;

          return [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${served.length} served · ${_h(hours)} hours',
                style: NfType.meta(size: 14),
              ),
            ),
            const SizedBox(height: 16),
            NfSegmented(
              labels: const ['All time', 'This year', 'This month'],
              selected: _period,
              onSelected: (i) => setState(() => _period = i),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Stat(value: '${_h(hours)}h', label: 'served'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(value: '$verified', label: 'verified'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(value: '${_h(avg)}h', label: 'avg / shift'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            NfCard(
              onTap: () => context.go('/profile/certificates'),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const NfIconTile(
                    icon: Icons.workspace_premium_outlined,
                    tone: KhidmahTone.amber,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Need proof of hours?', style: NfType.rowTitle()),
                        Text(
                          'Request a certificate from your organization',
                          style: NfType.meta(size: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KhidmahColors.inkMuted,
                  ),
                ],
              ),
            ),
            const NfSectionHeader(title: 'History'),
            if (past.isEmpty)
              const NfEmpty(
                icon: Icons.history_rounded,
                title: 'No past shifts here',
                message: 'Shifts you serve will show up with their hours.',
              )
            else
              NfListCard(
                children: [
                  for (final s in past)
                    _PastRow(
                      shift: s,
                      onTap: () => showMyShiftSheet(context, s),
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KhidmahColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: KhidmahColors.ink,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KhidmahColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PastRow extends StatelessWidget {
  const _PastRow({required this.shift, required this.onTap});
  final UpcomingShift shift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = shiftStatusTag(shift);
    final logged = (shift.hoursLogged ?? 0).toDouble();
    final when = formatShiftTimeRange(shift.effectiveStart, shift.effectiveEnd);
    final r = (logged * 10).round() / 10;
    final hoursText = r == r.roundToDouble() ? '${r.toInt()}h' : '${r}h';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
        child: Row(
          children: [
            NfDateBlock(date: shift.effectiveStart),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shift.opportunity.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.title(size: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    logged > 0 ? '$when · $hoursText logged' : when,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.meta(size: 12.5),
                  ),
                  const SizedBox(height: 6),
                  NfTag(label: label, tone: tone),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: KhidmahColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
