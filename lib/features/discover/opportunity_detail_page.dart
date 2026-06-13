import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/core/utils/recurrence_utils.dart';
import 'package:khidmah/core/utils/signup_eligibility.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/discover/widgets/eligibility_dialog.dart';
import 'package:khidmah/features/discover/widgets/occurrence_picker_sheet.dart';
import 'package:khidmah/features/discover/widgets/opportunity_detail_header.dart';
import 'package:khidmah/features/discover/widgets/opportunity_info_card.dart';

class OpportunityDetailPage extends ConsumerWidget {
  const OpportunityDetailPage({super.key, required this.opportunityId});

  final String opportunityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opp = ref.watch(opportunityDetailProvider(opportunityId));

    return Scaffold(
      backgroundColor: KhidmahColors.discoverBackground,
      body: opp.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (o) {
          if (o == null) {
            return const Center(child: Text('Opportunity not found'));
          }
          return _OpportunityDetailBody(opportunity: o);
        },
      ),
    );
  }
}

class _OpportunityDetailBody extends ConsumerStatefulWidget {
  const _OpportunityDetailBody({required this.opportunity});

  final OpportunityItem opportunity;

  @override
  ConsumerState<_OpportunityDetailBody> createState() =>
      _OpportunityDetailBodyState();
}

class _OpportunityDetailBodyState extends ConsumerState<_OpportunityDetailBody> {
  bool _busy = false;

  Future<void> _signUp() async {
    final o = widget.opportunity;
    if (o.isPast) return;
    final profile = await ref.read(profileDataProvider.future);
    var gender = profile.gender;
    var dob = profile.dateOfBirth;

    var eligibility = checkSignupEligibility(
      opportunity: o,
      gender: gender,
      dateOfBirth: dob,
    );

    if (!eligibility.eligible &&
        (eligibility.needsGender || eligibility.needsAge)) {
      if (!mounted) return;
      final extra = await showEligibilityDialog(
        context,
        needsGender: eligibility.needsGender,
        needsAge: eligibility.needsAge,
      );
      if (extra == null) return;
      if (extra.gender != null || extra.dateOfBirth != null) {
        await ref.read(opportunitiesRepositoryProvider).updateProfileEligibility(
              profileId: profile.profileId,
              gender: extra.gender,
              dateOfBirth: extra.dateOfBirth,
            );
        ref.invalidate(profileDataProvider);
        gender = extra.gender ?? gender;
        dob = extra.dateOfBirth ?? dob;
        eligibility = checkSignupEligibility(
          opportunity: o,
          gender: gender,
          dateOfBirth: dob,
        );
      }
    }

    if (!eligibility.eligible) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(eligibility.reason ?? 'Not eligible')),
        );
      }
      return;
    }

    setState(() => _busy = true);
    try {
      if (o.isRecurring && o.recurrencePattern != null) {
        final pattern = RecurrencePattern.fromJson(o.recurrencePattern);
        final today = DateTime.now();
        final end = today.add(const Duration(days: 365));
        final dates = generateOccurrences(pattern, o.startTime, end)
            .where((d) => !d.isBefore(DateTime(today.year, today.month, today.day)))
            .toList();

        if (dates.isEmpty) {
          throw Exception('No upcoming dates for this series');
        }

        final repo = ref.read(opportunitiesRepositoryProvider);
        final counts = await repo.fetchOccurrenceSignupCounts(o.id);
        final mine = await repo.fetchMySignedOccurrenceDateKeys(o.id);

        if (!mounted) return;
        final picked = await showOccurrencePicker(
          context: context,
          opportunity: o,
          dates: dates,
          signupCountsByDate: counts,
          mySignedDateKeys: mine,
        );
        if (picked == null || picked.isEmpty) return;

        await repo.signUp(opportunity: o, occurrenceDates: picked);
      } else {
        await ref
            .read(opportunitiesRepositoryProvider)
            .signUp(opportunity: o);
      }

      ref.invalidate(opportunityDetailProvider(o.id));
      ref.invalidate(discoverProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed up successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(opportunitiesRepositoryProvider)
          .cancelSignup(widget.opportunity.id);
      ref.invalidate(opportunityDetailProvider(widget.opportunity.id));
      ref.invalidate(discoverProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cancellation requested')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _highlightMessage(OpportunityItem o) {
    if (hasMaghribContext(o)) {
      return formatMaghribHighlightMessage(o);
    }
    if (o.isUrgent) {
      return 'This opportunity needs volunteers soon — sign up today.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.opportunity;
    final points = computeOpportunityPoints(o);
    final dashboard = ref.watch(dashboardProvider).valueOrNull;
    final currentStreak = dashboard?.currentStreak ?? 0;
    final highlight = _highlightMessage(o);
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Column(
      children: [
        OpportunityDetailHeader(
          opportunity: o,
          onBack: () =>
              context.canPop() ? context.pop() : context.go('/discover'),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (o.isPast)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'This opportunity has ended. Sign-up and check-in are no longer available.',
                      style: KhidmahTypography.body(color: KhidmahColors.muted),
                    ),
                  ),
                if (o.description != null && o.description!.isNotEmpty) ...[
                  if (o.description!.contains('<'))
                    HtmlWidget(
                      o.description!,
                      textStyle: GoogleFonts.outfit(
                        fontSize: 15,
                        color: KhidmahColors.discoverNavy,
                        height: 1.5,
                      ),
                    )
                  else
                    Text(
                      o.description!,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        color: KhidmahColors.discoverNavy,
                        height: 1.5,
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
                OpportunityInfoCard(
                  opportunity: o,
                  currentStreak: currentStreak,
                ),
                if (highlight != null) ...[
                  const SizedBox(height: 16),
                  OpportunityHighlightBox(message: highlight),
                ],
                if (o.isRecurring) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.repeat,
                        size: 18,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Recurring opportunity',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: KhidmahColors.discoverTextMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottomPadding),
          decoration: const BoxDecoration(
            color: KhidmahColors.discoverBackground,
          ),
          child: o.isSignedUp
              ? SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KhidmahColors.discoverNavy,
                      side: const BorderSide(color: KhidmahColors.discoverNavy),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: _busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'Cancel signup',
                            style: GoogleFonts.outfit(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                )
              : SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy || o.isFull || o.isPast ? null : _signUp,
                    style: FilledButton.styleFrom(
                      backgroundColor: KhidmahColors.discoverOrange,
                      foregroundColor: Colors.black,
                      disabledBackgroundColor:
                          KhidmahColors.discoverOrange.withValues(alpha: 0.4),
                      disabledForegroundColor: Colors.black54,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: _busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            o.isPast
                                ? 'Ended'
                                : o.isFull
                                    ? 'Full'
                                    : 'Sign up — earn $points pts',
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
  }
}
