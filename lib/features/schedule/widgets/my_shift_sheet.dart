import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

// ════════════════════════════════════════════════════════════════════════
// Shift helpers shared by Schedule, Home and the shift-complete screen
// ════════════════════════════════════════════════════════════════════════

/// Scheduled length of a shift in hours (logged hours once checked out).
double shiftDurationHours(UpcomingShift shift) {
  if (shift.hoursLogged != null && shift.hoursLogged! > 0) {
    return shift.hoursLogged!.toDouble();
  }
  final minutes = shift.effectiveEnd.difference(shift.effectiveStart).inMinutes;
  return minutes / 60.0;
}

/// Points a shift earns at check-out (100 per hour).
int estimateShiftPoints(UpcomingShift shift) =>
    (shiftDurationHours(shift) * kPointsPerHour).round();

/// "4:30 – 7:00 PM", or "10 AM – 12 PM" when both sides are on the hour.
String formatShiftTimeRange(DateTime start, DateTime end) {
  String t(DateTime d, {bool meridiem = true}) {
    final base = d.minute == 0
        ? DateFormat('h').format(d)
        : DateFormat('h:mm').format(d);
    return meridiem ? '$base ${DateFormat('a').format(d)}' : base;
  }

  final sameHalf = DateFormat('a').format(start) == DateFormat('a').format(end);
  return '${t(start, meridiem: !sameHalf)} – ${t(end)}';
}

/// Status tag for a booked shift: label and tone.
(String, KhidmahTone) shiftStatusTag(UpcomingShift shift) {
  final status = (shift.status ?? '').toLowerCase();
  final ended = shift.effectiveEnd.isBefore(DateTime.now());
  if (status == 'completed' || (shift.hoursLogged ?? 0) > 0) {
    return switch ((shift.hoursStatus ?? '').toLowerCase()) {
      'approved' => ('Verified', KhidmahTone.green),
      'rejected' => ('Not approved', KhidmahTone.rose),
      _ => ('Awaiting approval', KhidmahTone.blue),
    };
  }
  if (shift.checkedInAt != null && !ended) {
    return ('Checked in', KhidmahTone.green);
  }
  if (ended) return ('Ended', KhidmahTone.neutral);
  return switch (status) {
    'confirmed' || 'approved' => ('Confirmed', KhidmahTone.green),
    'pending' => ('Pending', KhidmahTone.amber),
    'waitlisted' || 'waitlist' => ('Waitlist', KhidmahTone.violet),
    '' => ('Booked', KhidmahTone.violet),
    _ => (status, KhidmahTone.violet),
  };
}

void _refreshShiftData(WidgetRef ref) {
  ref.invalidate(shiftsProvider);
  ref.invalidate(hoursProvider);
  ref.invalidate(volunteerIdentityProvider);
  ref.invalidate(dashboardProvider);
}

// ════════════════════════════════════════════════════════════════════════
// Sheet
// ════════════════════════════════════════════════════════════════════════

/// Opens the "my shift" sheet: details plus check-in, check-out and cancel.
Future<void> showMyShiftSheet(BuildContext context, UpcomingShift shift) {
  return showNfSheet<void>(
    context,
    builder: (_) => _MyShiftSheet(shift: shift),
  );
}

class _MyShiftSheet extends ConsumerStatefulWidget {
  const _MyShiftSheet({required this.shift});
  final UpcomingShift shift;

  @override
  ConsumerState<_MyShiftSheet> createState() => _MyShiftSheetState();
}

class _MyShiftSheetState extends ConsumerState<_MyShiftSheet> {
  late final _hours = TextEditingController(text: _defaultHours(widget.shift));
  bool _busy = false;

  static String _defaultHours(UpcomingShift s) {
    final h = shiftDurationHours(s);
    final r = (h * 4).round() / 4;
    return r == r.roundToDouble() ? '${r.toInt()}' : '$r';
  }

  @override
  void dispose() {
    _hours.dispose();
    super.dispose();
  }

  Future<void> _checkIn() async {
    setState(() => _busy = true);
    try {
      await ref.read(shiftsRepositoryProvider).checkIn(widget.shift.id);
      _refreshShiftData(ref);
      if (!mounted) return;
      Navigator.of(context).pop();
      nfToast(context, 'Checked in. JazakAllahu khayran for serving!');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t check in: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkOut() async {
    final hours = double.tryParse(_hours.text.trim());
    if (hours == null || hours <= 0 || hours > 24) {
      nfToast(context, 'Enter the hours you served, e.g. 2.5', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(shiftsRepositoryProvider).checkOut(widget.shift.id, hours);
      _refreshShiftData(ref);
      if (!mounted) return;
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.push(
        '/shift-complete',
        extra: ShiftCompleteArgs(shift: widget.shift, hours: hours),
      );
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t check out: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestCancel() async {
    final reason = await showNfSheet<String>(
      context,
      builder: (_) => const _CancelSheet(),
    );
    if (reason == null || !mounted) return;
    final profileId = ref
        .read(volunteerIdentityProvider)
        .valueOrNull
        ?.volunteerProfileId;
    if (profileId == null) {
      nfToast(context, 'Your volunteer profile isn’t ready yet.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(shiftsRepositoryProvider)
          .requestLeave(
            signupId: widget.shift.id,
            volunteerProfileId: profileId,
            reason: reason.isEmpty
                ? 'Volunteer requested cancellation'
                : reason,
          );
      _refreshShiftData(ref);
      if (!mounted) return;
      Navigator.of(context).pop();
      nfToast(context, 'Request sent. Your coordinator will confirm.');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t send request: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shift;
    final now = DateTime.now();
    final start = s.effectiveStart;
    final end = s.effectiveEnd;
    final ended = end.isBefore(now);
    final checkedIn = s.checkedInAt != null;
    final checkedOut = s.status == 'completed' || (s.hoursLogged ?? 0) > 0;
    final canCheckIn = !checkedIn && !ended && !checkedOut;
    final canCheckOut = checkedIn && !checkedOut;
    final points = estimateShiftPoints(s);
    final hours = shiftDurationHours(s);
    final (tagLabel, tagTone) = shiftStatusTag(s);
    final hoursLabel = hours == hours.roundToDouble()
        ? '${hours.toInt()}'
        : hours.toStringAsFixed(1);

    return NfSheetBody(
      title: s.opportunity.title,
      subtitle:
          '${DateFormat('EEE, d MMMM').format(start)} · '
          '${formatShiftTimeRange(start, end)}',
      trailing: NfTag(label: tagLabel, tone: tagTone),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canCheckOut) ...[
            NfField(
              label: 'Hours served',
              controller: _hours,
              icon: Icons.schedule_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 12),
            NfButton(
              label: 'Check out · earn ${nfNumber(points)} pts',
              icon: Icons.logout_rounded,
              loading: _busy,
              onPressed: _checkOut,
            ),
          ] else if (canCheckIn)
            NfButton(
              label: 'Check in',
              icon: Icons.login_rounded,
              loading: _busy,
              onPressed: _checkIn,
            )
          else
            NfButton(
              label: 'View shift details',
              style: NfButtonStyle.night,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/shift/${s.opportunity.id}');
              },
            ),
        ],
      ),
      children: [
        NfListCard(
          children: [
            if ((s.opportunity.location ?? '').isNotEmpty)
              NfRow(
                leading: const NfIconTile(icon: Icons.place_outlined),
                title: s.opportunity.location!,
                subtitle: 'Where to go',
              ),
            NfRow(
              leading: const NfIconTile(icon: Icons.schedule_rounded),
              title: '$hoursLabel hours · ${nfNumber(points)} points',
              subtitle: checkedOut
                  ? 'Logged — your coordinator verifies the hours'
                  : 'Points land when you check out',
            ),
            if (checkedIn)
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.verified_rounded,
                  tone: KhidmahTone.green,
                ),
                title:
                    'Checked in at ${DateFormat('h:mm a').format(s.checkedInAt!.toLocal())}',
                subtitle: checkedOut
                    ? 'Checked out'
                    : 'Check out when you leave',
              ),
          ],
        ),
        if (ended && !checkedIn) ...[
          const SizedBox(height: 12),
          const NfNotice(
            text: 'This shift has ended, so check-in is closed.',
            icon: Icons.info_outline_rounded,
          ),
        ],
        const SizedBox(height: 12),
        NfListCard(
          children: [
            if (!ended || canCheckOut)
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.qr_code_2_rounded,
                  tone: KhidmahTone.amber,
                ),
                title: 'My check-in pass',
                subtitle: 'Show it at the volunteer desk',
                chevron: true,
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/share/qr');
                },
              ),
            if (canCheckIn || canCheckOut)
              NfRow(
                leading: const NfIconTile(icon: Icons.info_outline_rounded),
                title: 'Shift details',
                subtitle: 'Description, team and coordinator',
                chevron: true,
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/shift/${s.opportunity.id}');
                },
              ),
            if (!ended && !checkedIn)
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.event_busy_rounded,
                  tone: KhidmahTone.rose,
                ),
                title: 'Can’t make it?',
                subtitle: 'Ask your coordinator to release your spot',
                chevron: true,
                onTap: _busy ? null : _requestCancel,
              ),
          ],
        ),
      ],
    );
  }
}

class _CancelSheet extends StatefulWidget {
  const _CancelSheet();

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NfSheetBody(
      title: 'Request to cancel',
      subtitle: 'Your coordinator will confirm and offer the spot to others.',
      footer: Row(
        children: [
          Expanded(
            child: NfButton(
              label: 'Keep shift',
              style: NfButtonStyle.outline,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: NfButton(
              label: 'Send request',
              style: NfButtonStyle.night,
              onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
            ),
          ),
        ],
      ),
      children: [
        NfField(
          label: 'Reason (optional)',
          controller: _reason,
          hint: 'e.g. Family commitment',
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}

/// Arguments for the shift-complete celebration screen.
class ShiftCompleteArgs {
  const ShiftCompleteArgs({required this.shift, required this.hours});
  final UpcomingShift shift;
  final double hours;
}
