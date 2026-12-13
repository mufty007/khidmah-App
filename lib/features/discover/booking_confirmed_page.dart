import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/schedule/widgets/my_shift_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// "You're in!" confirmation shown right after signing up for a shift.
class BookingConfirmedPage extends ConsumerWidget {
  const BookingConfirmedPage({super.key, required this.opportunityId});
  final String opportunityId;

  void _close(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/schedule');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opp = ref.watch(opportunityDetailProvider(opportunityId)).valueOrNull;
    final shifts = ref.watch(shiftsProvider).valueOrNull ?? const [];
    final name = ref.watch(headerProfileProvider).valueOrNull?['name'] ?? '';
    final first = name.trim().split(RegExp(r'\s+')).first;

    // The next booked date for this opportunity (recurring series included).
    final now = DateTime.now();
    final mine =
        shifts
            .where(
              (s) =>
                  s.opportunity.id == opportunityId &&
                  s.effectiveEnd.isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.effectiveStart.compareTo(b.effectiveStart));
    final booked = mine.isEmpty ? null : mine.first;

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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: NfCircleButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      dark: true,
                      onTap: () => _close(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _HaloCheck(),
                    ),
                  ),
                  const SizedBox(height: 34),
                  Text(
                    first.isEmpty ? 'You’re in!' : 'You’re in, $first!',
                    style: NfType.h1(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mine.length > 1
                        ? 'You’re booked for ${mine.length} dates. We’ll '
                              'remind you before each one. Check in at the '
                              'volunteer desk when you arrive.'
                        : 'We’ll remind you before it starts. Check in at the '
                              'volunteer desk when you arrive.',
                    style: NfType.body(color: KhidmahColors.lavender),
                  ),
                  const SizedBox(height: 26),
                  if (opp == null)
                    const NfLoading()
                  else
                    _SummaryCard(opportunity: opp, booked: booked),
                  const SizedBox(height: 12),
                  if (opp != null) ...[
                    NfButton(
                      label: 'Add to calendar',
                      icon: Icons.event_rounded,
                      style: NfButtonStyle.ghostDark,
                      height: 48,
                      fontSize: 14,
                      onPressed: () => _addToCalendar(context, opp, booked),
                    ),
                    const SizedBox(height: 10),
                    NfButton(
                      label: 'Invite a friend',
                      icon: Icons.person_add_alt_1_rounded,
                      style: NfButtonStyle.ghostDark,
                      height: 48,
                      fontSize: 14,
                      onPressed: () => _invite(context, opp, booked),
                    ),
                  ],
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
        child: NfButton(
          label: 'View my schedule',
          onPressed: () => context.go('/schedule'),
        ),
      ),
    );
  }

  static (DateTime, DateTime) _range(OpportunityItem o, UpcomingShift? s) =>
      s == null ? (o.startTime, o.endTime) : (s.effectiveStart, s.effectiveEnd);

  Future<void> _addToCalendar(
    BuildContext context,
    OpportunityItem o,
    UpcomingShift? s,
  ) async {
    final (start, end) = _range(o, s);
    String stamp(DateTime d) =>
        '${DateFormat("yyyyMMdd'T'HHmmss").format(d.toUtc())}Z';
    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': o.title,
      'dates': '${stamp(start)}/${stamp(end)}',
      'details': 'Volunteer shift with ${o.organizationName} (Khidmah)',
      if ((o.location ?? '').isNotEmpty) 'location': o.location!,
    });
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      nfToast(context, 'Couldn’t open your calendar.', error: true);
    }
  }

  void _invite(BuildContext context, OpportunityItem o, UpcomingShift? s) {
    final (start, end) = _range(o, s);
    Clipboard.setData(
      ClipboardData(
        text:
            'I just signed up to volunteer at ${o.title} '
            '(${o.organizationName}) on '
            '${DateFormat('EEE d MMMM').format(start)}, '
            '${formatShiftTimeRange(start, end)}. Join me on Khidmah: '
            '$kWebAppBaseUrl',
      ),
    );
    nfToast(context, 'Invite copied. Paste it to a friend.');
  }
}

class _HaloCheck extends StatelessWidget {
  const _HaloCheck();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: KhidmahColors.amber,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: KhidmahColors.amber.withValues(alpha: .14),
            spreadRadius: 12,
          ),
          BoxShadow(
            color: KhidmahColors.amber.withValues(alpha: .06),
            spreadRadius: 26,
          ),
        ],
      ),
      child: const Icon(
        Icons.check_rounded,
        size: 48,
        color: KhidmahColors.onAmber,
      ),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.opportunity, required this.booked});
  final OpportunityItem opportunity;
  final UpcomingShift? booked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = opportunity;
    final start = booked?.effectiveStart ?? o.startTime;
    final points = booked == null
        ? computeOpportunityPoints(o)
        : estimateShiftPoints(booked!);
    final status = (booked?.status ?? o.mySignupStatus ?? '').toLowerCase();
    final pending = status == 'pending';
    final contact = o.organizationId == null
        ? null
        : ref.watch(organizationContactProvider(o.organizationId!)).valueOrNull;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.title, style: NfType.title(size: 18)),
                    const SizedBox(height: 2),
                    Text(o.organizationName, style: NfType.meta()),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              NfTag(
                label: pending ? 'Pending' : 'Confirmed',
                tone: pending ? KhidmahTone.amber : KhidmahTone.green,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Line(
            icon: Icons.calendar_today_rounded,
            label: 'When',
            value:
                '${DateFormat('EEE d MMM').format(start)} · '
                '${DateFormat('h:mm a').format(start)}',
          ),
          if ((o.location ?? '').isNotEmpty)
            _Line(
              icon: Icons.place_outlined,
              label: 'Where',
              value: o.location!,
            ),
          _Line(
            icon: Icons.star_rounded,
            label: 'On check-out',
            value: '+${nfNumber(points)} pts',
          ),
          if (contact != null)
            _Line(
              icon: Icons.person_outline_rounded,
              label: contact.$2,
              value: contact.$1.fullName,
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: KhidmahColors.line)),
      ),
      child: Row(
        children: [
          NfIconTile(icon: icon, size: 36, radius: 11),
          const SizedBox(width: 12),
          Text(label, style: NfType.label()),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: NfType.rowTitle().copyWith(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
