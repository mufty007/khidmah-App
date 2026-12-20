import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/core/utils/org_public_url.dart';
import 'package:khidmah/core/utils/recurrence_utils.dart';
import 'package:khidmah/core/utils/signup_eligibility.dart';
import 'package:khidmah/data/models/opportunity_models.dart';
import 'package:khidmah/features/discover/widgets/eligibility_dialog.dart';
import 'package:khidmah/features/discover/widgets/occurrence_picker_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shift detail: night hero, description, logistics, coordinator and a
/// pinned sign-up bar.
class OpportunityDetailPage extends ConsumerWidget {
  const OpportunityDetailPage({
    super.key,
    required this.opportunityId,
    this.backLabel = 'Back',
  });

  final String opportunityId;
  final String backLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opp = ref.watch(opportunityDetailProvider(opportunityId));
    void back() => context.canPop() ? context.pop() : context.go('/discover');

    return opp.when(
      loading: () => const Scaffold(
        backgroundColor: KhidmahColors.page,
        body: NfLoading(),
      ),
      error: (e, _) => _Missing(
        onBack: back,
        title: 'Couldn’t load this shift',
        message: 'Check your connection and try again.',
        onRetry: () => ref.invalidate(opportunityDetailProvider(opportunityId)),
      ),
      data: (o) => o == null
          ? _Missing(
              onBack: back,
              title: 'Shift not found',
              message: 'It may have been removed by the organization.',
            )
          : _DetailBody(opportunity: o, backLabel: backLabel, onBack: back),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing({
    required this.onBack,
    required this.title,
    required this.message,
    this.onRetry,
  });
  final VoidCallback onBack;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KhidmahColors.page,
      appBar: NfAppBar(title: 'Shift', onBack: onBack),
      body: NfEmpty(
        icon: Icons.event_busy_rounded,
        title: title,
        message: message,
        actionLabel: onRetry == null ? null : 'Try again',
        onAction: onRetry,
      ),
    );
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({
    required this.opportunity,
    required this.backLabel,
    required this.onBack,
  });

  final OpportunityItem opportunity;
  final String backLabel;
  final VoidCallback onBack;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  OpportunityItem get o => widget.opportunity;

  void _refreshAll() {
    ref.invalidate(opportunityDetailProvider(o.id));
    ref.invalidate(discoverProvider);
    ref.invalidate(shiftsProvider);
    ref.invalidate(dashboardProvider);
  }

  Future<void> _signUp() async {
    if (o.isPast) return;
    setState(() => _busy = true);
    try {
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
          await ref
              .read(opportunitiesRepositoryProvider)
              .updateProfileEligibility(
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
          nfToast(
            context,
            eligibility.reason ?? 'This shift isn’t open to you.',
            error: true,
          );
        }
        return;
      }

      try {
        final snap = await ref.read(onboardingSnapshotProvider.future);
        final blocking = snap.blockingForOrg(o.organizationId);
        if (blocking.isNotEmpty) {
          if (mounted) {
            final go = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Finish onboarding first'),
                content: Text(
                  blocking.length == 1
                      ? '${blocking.first.label} is required before you can sign up for this organization’s shifts.'
                      : 'This organization still needs ${blocking.length} onboarding steps before you can sign up.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Not now'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Open onboarding'),
                  ),
                ],
              ),
            );
            if (go == true && mounted) {
              context.go('/profile/onboarding');
            }
          }
          return;
        }
      } catch (_) {
        // If onboarding tables are unavailable, don't block signup.
      }

      final repo = ref.read(opportunitiesRepositoryProvider);
      if (o.isRecurring && o.recurrencePattern != null) {
        final pattern = RecurrencePattern.fromJson(o.recurrencePattern);
        final today = DateTime.now();
        final dayStart = DateTime(today.year, today.month, today.day);
        final dates = generateOccurrences(
          pattern,
          o.startTime,
          today.add(const Duration(days: 365)),
        ).where((d) => !d.isBefore(dayStart)).toList();

        if (dates.isEmpty) {
          if (mounted) {
            nfToast(context, 'No upcoming dates in this series.', error: true);
          }
          return;
        }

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
        await repo.signUp(opportunity: o);
      }

      _refreshAll();
      if (mounted) context.pushReplacement('/booked/${o.id}');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t sign up: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final ok = await showNfSheet<bool>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Cancel your spot?',
        subtitle:
            'We’ll let your coordinator know so the spot can go to someone '
            'else.',
        footer: Row(
          children: [
            Expanded(
              child: NfButton(
                label: 'Keep it',
                style: NfButtonStyle.outline,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: NfButton(
                label: 'Cancel spot',
                style: NfButtonStyle.night,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ),
          ],
        ),
        children: const [],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(opportunitiesRepositoryProvider).cancelSignup(o.id);
      _refreshAll();
      if (mounted) nfToast(context, 'Cancellation requested.');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t cancel: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _share() {
    final when =
        '${formatOpportunityDateChip(o.startTime)}, '
        '${formatOpportunityTimeRangeChip(o.startTime, o.endTime)}';
    Clipboard.setData(
      ClipboardData(
        text:
            'Volunteer with me: ${o.title} (${o.organizationName}) on $when. '
            'Find it on Khidmah: $kWebAppBaseUrl',
      ),
    );
    nfToast(context, 'Invite copied. Paste it to a friend.');
  }

  Future<void> _openMap(String place) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': place,
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) nfToast(context, 'Couldn’t open maps.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = computeOpportunityPoints(o);
    final streak = ref.watch(dashboardProvider).valueOrNull?.currentStreak ?? 0;
    final needed = o.volunteersNeeded;
    final hasCap = needed != null && needed > 0;
    final left = hasCap ? (needed - o.signupCount).clamp(0, needed) : null;
    final overline = (o.departmentName?.isNotEmpty ?? false)
        ? o.departmentName!
        : o.organizationName;
    final description = o.description?.trim() ?? '';
    final highlight = hasMaghribContext(o)
        ? formatMaghribHighlightMessage(o)
        : o.isUrgent && !o.isPast
        ? 'This shift needs volunteers soon. Sign up today.'
        : null;

    final eligibilityTags = <String>[
      if (o.genderPreference == 'female') 'Sisters only',
      if (o.genderPreference == 'male') 'Brothers only',
      if (o.minAge != null && o.maxAge != null)
        'Ages ${o.minAge}–${o.maxAge}'
      else if (o.minAge != null)
        'Ages ${o.minAge}+'
      else if (o.maxAge != null)
        'Up to age ${o.maxAge}',
      if (o.isRecurring) 'Repeats',
    ];

    final list = ListView(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        NfHero(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NfBackPill(
                    label: widget.backLabel,
                    onTap: widget.onBack,
                    dark: true,
                  ),
                  const Spacer(),
                  NfCircleButton(
                    icon: Icons.ios_share_rounded,
                    tooltip: 'Invite a friend',
                    dark: true,
                    onTap: _share,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    overline.toUpperCase(),
                    style: NfType.overline(
                      color: KhidmahColors.lavender,
                    ).copyWith(letterSpacing: 1.44),
                  ),
                  NfPointsPill(points: points, solid: true),
                ],
              ),
              const SizedBox(height: 8),
              Text(o.title, style: NfType.hero()),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  NfGlassPill(
                    icon: Icons.calendar_today_rounded,
                    label: formatOpportunityDateChip(o.startTime),
                  ),
                  NfGlassPill(
                    icon: Icons.schedule_rounded,
                    label: formatOpportunityTimeRangeChip(
                      o.startTime,
                      o.endTime,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (o.isPast) ...[
                const NfNotice(
                  text:
                      'This shift has ended. Sign-up and check-in are closed.',
                  icon: Icons.history_rounded,
                  tone: KhidmahTone.neutral,
                ),
                const SizedBox(height: 16),
              ],
              if (description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: description.contains('<')
                      ? KhidmahHtml(description, textStyle: NfType.body())
                      : Text(description, style: NfType.body()),
                ),
              if (eligibilityTags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in eligibilityTags)
                      NfTag(label: t, tone: KhidmahTone.violet),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              NfListCard(
                children: [
                  if ((o.location ?? '').isNotEmpty)
                    NfRow(
                      leading: const NfIconTile(icon: Icons.place_outlined),
                      title: o.location!,
                      subtitle: o.organizationName,
                      trailing: NfLink(
                        label: 'Map',
                        chevron: false,
                        onTap: () => _openMap(o.location!),
                      ),
                    ),
                  NfRow(
                    leading: const NfIconTile(icon: Icons.groups_rounded),
                    title: hasCap
                        ? '${o.signupCount} of $needed volunteers'
                        : o.signupCount == 1
                        ? '1 volunteer going'
                        : '${o.signupCount} volunteers going',
                    subtitle: o.isSignedUp
                        ? 'You’re one of them'
                        : !hasCap
                        ? 'Open to everyone who signs up'
                        : left == 0
                        ? 'Every spot is filled'
                        : left == 1
                        ? '1 spot left'
                        : '$left spots left',
                  ),
                  NfRow(
                    leading: const NfIconTile(
                      icon: Icons.hourglass_bottom_rounded,
                    ),
                    title:
                        '${formatOpportunityDurationHours(o)} · '
                        '${nfNumber(points)} points',
                    subtitle: streak > 0
                        ? 'Counts toward your $streak-week streak'
                        : 'Starts your weekly streak',
                  ),
                ],
              ),
              if (highlight != null) ...[
                const SizedBox(height: 12),
                NfNotice(text: highlight),
              ],
              if (o.organizationId != null) ...[
                const SizedBox(height: 12),
                _CoordinatorCard(
                  organizationId: o.organizationId!,
                  organizationName: o.organizationName,
                ),
              ],
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: NfScrollChrome(
        controller: _scroll,
        dark: true,
        title: o.title,
        onBack: widget.onBack,
        threshold: 150,
        child: list,
      ),
      bottomNavigationBar: NfBottomBar(
        child: o.isSignedUp
            ? _SignedUpBar(
                status: o.mySignupStatus,
                busy: _busy,
                past: o.isPast,
                onCancel: _cancel,
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasCap && !o.isPast) ...[
                    _SpotsLine(
                      taken: o.signupCount,
                      total: needed,
                      left: left!,
                    ),
                    const SizedBox(height: 10),
                  ],
                  NfButton(
                    label: o.isPast
                        ? 'This shift has ended'
                        : o.isFull
                        ? 'Shift is full'
                        : 'Sign up · earn ${nfNumber(points)} pts',
                    loading: _busy,
                    onPressed: o.isPast || o.isFull ? null : _signUp,
                  ),
                ],
              ),
      ),
    );
  }
}

class _SpotsLine extends StatelessWidget {
  const _SpotsLine({
    required this.taken,
    required this.total,
    required this.left,
  });
  final int taken;
  final int total;
  final int left;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (taken / total).clamp(0.0, 1.0);
    return Row(
      children: [
        Text(
          '$taken/$total spots',
          style: NfType.label(color: KhidmahColors.ink),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: NfProgressBar(
            value: ratio,
            color: left <= 2 ? KhidmahColors.amber : KhidmahColors.green,
            height: 6,
          ),
        ),
        const SizedBox(width: 10),
        Text(left == 0 ? 'Full' : '$left left', style: NfType.label()),
      ],
    );
  }
}

class _SignedUpBar extends StatelessWidget {
  const _SignedUpBar({
    required this.status,
    required this.busy,
    required this.past,
    required this.onCancel,
  });
  final String? status;
  final bool busy;
  final bool past;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final pending = status == 'pending';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              pending
                  ? Icons.hourglass_top_rounded
                  : Icons.check_circle_rounded,
              size: 20,
              color: pending ? KhidmahColors.onAmber : KhidmahColors.green,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                pending
                    ? 'You’re signed up · awaiting confirmation'
                    : 'You’re in for this shift',
                style: NfType.rowTitle(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (!past) ...[
              Expanded(
                child: NfButton(
                  label: 'Cancel spot',
                  style: NfButtonStyle.danger,
                  loading: busy,
                  onPressed: onCancel,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: NfButton(
                label: 'My schedule',
                style: NfButtonStyle.night,
                onPressed: () => context.go('/schedule'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Coordinator row with a message button.
class _CoordinatorCard extends ConsumerStatefulWidget {
  const _CoordinatorCard({
    required this.organizationId,
    required this.organizationName,
  });
  final String organizationId;
  final String organizationName;

  @override
  ConsumerState<_CoordinatorCard> createState() => _CoordinatorCardState();
}

class _CoordinatorCardState extends ConsumerState<_CoordinatorCard> {
  bool _opening = false;

  Future<void> _message(String userId) async {
    setState(() => _opening = true);
    try {
      final id = await ref
          .read(messagesRepositoryProvider)
          .openDirectConversation(userId);
      ref.invalidate(conversationsProvider);
      if (mounted) context.push('/messages/chat/$id');
    } catch (e) {
      if (mounted) nfToast(context, 'Couldn’t open chat: $e', error: true);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = ref
        .watch(organizationContactProvider(widget.organizationId))
        .valueOrNull;
    if (contact == null) return const SizedBox.shrink();
    final (user, role) = contact;

    return NfCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          NfAvatar(name: user.fullName, size: 44),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.rowTitle(),
                ),
                Text(
                  '$role · ${widget.organizationName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.meta(size: 12.5),
                ),
              ],
            ),
          ),
          _opening
              ? const SizedBox(
                  width: 44,
                  height: 44,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : NfCircleButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  tooltip: 'Message ${user.fullName}',
                  onTap: () => _message(user.userId),
                ),
        ],
      ),
    );
  }
}
