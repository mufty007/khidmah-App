import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Checklist of assigned onboarding steps, waivers to sign, training and
/// credentials recorded by the volunteer's organizations.
class OnboardingHubPage extends ConsumerWidget {
  const OnboardingHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(onboardingSnapshotProvider);

    return snap.when(
      loading: () => const Scaffold(
        backgroundColor: KhidmahColors.page,
        body: NfLoading(),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: KhidmahColors.page,
        body: Center(
          child: NfError(
            onRetry: () => ref.invalidate(onboardingSnapshotProvider),
          ),
        ),
      ),
      data: (data) => NfPage(
        backLabel: 'Back',
        onBack: () => context.canPop() ? context.pop() : context.go('/home'),
        title: 'Onboarding',
        subtitle: data.organizations.isEmpty
            ? 'Join an organization to see required steps.'
            : 'Finish what your organizations asked for before you serve.',
        onRefresh: () async => ref.invalidate(onboardingSnapshotProvider),
        children: [
          const SizedBox(height: 18),
          _ProgressCard(data: data),
          if (data.requirements.isNotEmpty) ...[
            const NfSectionHeader(title: 'Your steps'),
            NfListCard(
              children: [
                for (final r in data.requirements)
                  _RequirementRow(requirement: r, data: data),
              ],
            ),
          ],
          const NfSectionHeader(title: 'Waivers & agreements'),
          if (data.waivers.isEmpty)
            const NfEmpty(
              icon: Icons.draw_outlined,
              title: 'No waivers to sign',
              message:
                  'When an organization asks you to sign, it shows up here.',
            )
          else
            NfListCard(
              children: [
                for (final w in data.waivers) _WaiverRow(waiver: w, data: data),
              ],
            ),
          const NfSectionHeader(title: 'Training'),
          if (data.modules.isEmpty)
            NfCard(
              onTap: () => context.push('/profile/training'),
              child: Row(
                children: [
                  const NfIconTile(icon: Icons.school_outlined, size: 44),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      'No training modules assigned yet.',
                      style: NfType.meta(size: 14),
                    ),
                  ),
                ],
              ),
            )
          else
            NfListCard(
              children: [
                for (final m in data.modules.take(4))
                  NfRow(
                    leading: NfIconTile(
                      icon: Icons.school_outlined,
                      tone: m.needsAction
                          ? KhidmahTone.amber
                          : KhidmahTone.green,
                      size: 40,
                      radius: 12,
                    ),
                    title: m.name,
                    subtitle:
                        '${data.orgName(m.organizationId)} · ${m.statusLabel}',
                    onTap: () => context.push('/profile/training/${m.id}'),
                  ),
              ],
            ),
          if (data.modules.length > 4) ...[
            const SizedBox(height: 10),
            NfButton(
              label: 'See all training',
              style: NfButtonStyle.outline,
              onPressed: () => context.push('/profile/training'),
            ),
          ],
          if (data.credentials.isNotEmpty) ...[
            const NfSectionHeader(title: 'Credentials'),
            NfListCard(
              children: [
                for (final c in data.credentials)
                  NfRow(
                    leading: NfIconTile(
                      icon: Icons.verified_outlined,
                      tone: c.isExpired ? KhidmahTone.rose : KhidmahTone.green,
                      size: 40,
                      radius: 12,
                    ),
                    title: c.name,
                    subtitle: [
                      data.orgName(c.organizationId),
                      if (c.issuer != null && c.issuer!.isNotEmpty) c.issuer!,
                      if (c.expiresOn != null)
                        'Expires ${DateFormat('MMM d, yyyy').format(c.expiresOn!.toLocal())}',
                    ].join(' · '),
                    trailing: Text(
                      c.isExpired ? 'Expired' : _prettyStatus(c.status),
                      style: NfType.label(
                        color: c.isExpired
                            ? KhidmahColors.danger
                            : KhidmahColors.green,
                      ),
                    ),
                    chevron: false,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          NfCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NfIconTile(
                  icon: Icons.shield_outlined,
                  tone: KhidmahTone.violet,
                  size: 40,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Background checks and certifications recorded by your '
                    'organization appear here. Your coordinator will tell you '
                    'if anything needs renewing.',
                    style: NfType.meta(size: 13.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.data});
  final OnboardingSnapshot data;

  @override
  Widget build(BuildContext context) {
    final pct = (data.progressValue * 100).round();
    final pending = data.pendingActionCount;
    return NfCard(
      color: KhidmahColors.night,
      shadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  data.requiredCount == 0
                      ? (pending == 0
                            ? 'You’re all set'
                            : 'A few things to finish')
                      : '${data.completedRequiredCount} of ${data.requiredCount} steps complete',
                  style: NfType.title(color: Colors.white, size: 16),
                ),
              ),
              Text(
                '$pct%',
                style: NfType.number(color: KhidmahColors.amber, size: 26),
              ),
            ],
          ),
          const SizedBox(height: 12),
          NfProgressBar(
            value: data.progressValue,
            track: Colors.white.withValues(alpha: .12),
          ),
          if (pending > 0) ...[
            const SizedBox(height: 12),
            Text(
              pending == 1
                  ? '1 item still needs you.'
                  : '$pending items still need you.',
              style: NfType.meta(color: KhidmahColors.lavender, size: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.requirement, required this.data});
  final OnboardingRequirement requirement;
  final OnboardingSnapshot data;

  @override
  Widget build(BuildContext context) {
    final done = data.requirementIsDone(requirement);
    final progress = data.progressFor(requirement.id);
    return NfRow(
      leading: NfIconTile(
        icon: done
            ? Icons.check_rounded
            : _iconFor(requirement.requirementType),
        tone: done ? KhidmahTone.green : KhidmahTone.amber,
        size: 40,
        radius: 12,
      ),
      title: requirement.label,
      subtitle: [
        data.orgName(requirement.organizationId),
        if (requirement.description != null &&
            requirement.description!.isNotEmpty)
          requirement.description!,
        if (done && progress?.completedAt != null)
          'Completed ${DateFormat('MMM d, yyyy').format(progress!.completedAt!.toLocal())}',
        if (!done && requirement.blocksSignup)
          'Required before you can sign up',
      ].join(' · '),
      trailing: done
          ? Text('Done', style: NfType.label(color: KhidmahColors.green))
          : Text(
              data.requirementNeedsVolunteer(requirement)
                  ? 'Do this'
                  : 'Waiting',
              style: NfType.label(
                color: data.requirementNeedsVolunteer(requirement)
                    ? KhidmahColors.violet
                    : KhidmahColors.inkMuted,
              ),
            ),
      onTap: done ? null : () => _open(context),
      chevron: !done,
    );
  }

  void _open(BuildContext context) {
    switch (requirement.requirementType) {
      case 'waiver':
        final match = _waiverTarget();
        if (match != null) {
          context.push('/profile/onboarding/waiver/${match.id}');
          return;
        }
      case 'training':
        if (requirement.referenceId != null) {
          context.push('/profile/training/${requirement.referenceId}');
          return;
        }
        context.push('/profile/training');
        return;
      case 'profile':
        context.push('/profile/edit');
        return;
      default:
        nfToast(
          context,
          'Your coordinator marks this step complete once it’s done.',
        );
    }
  }

  WaiverItem? _waiverTarget() {
    if (requirement.referenceId != null) {
      for (final w in data.waivers) {
        if (w.id == requirement.referenceId) return w;
      }
    }
    for (final w in data.unsignedWaivers) {
      if (w.organizationId == requirement.organizationId) return w;
    }
    return data.unsignedWaivers.isEmpty ? null : data.unsignedWaivers.first;
  }

  IconData _iconFor(String type) => switch (type) {
    'waiver' => Icons.draw_outlined,
    'training' => Icons.school_outlined,
    'profile' => Icons.person_outline_rounded,
    'background_check' => Icons.policy_outlined,
    'orientation' => Icons.groups_outlined,
    'application' => Icons.assignment_outlined,
    _ => Icons.radio_button_unchecked,
  };
}

class _WaiverRow extends StatelessWidget {
  const _WaiverRow({required this.waiver, required this.data});
  final WaiverItem waiver;
  final OnboardingSnapshot data;

  @override
  Widget build(BuildContext context) {
    final signed = data.waiverIsSigned(waiver);
    final sig = data.signatureFor(waiver);
    return NfRow(
      leading: NfIconTile(
        icon: signed ? Icons.check_rounded : Icons.draw_outlined,
        tone: signed ? KhidmahTone.green : KhidmahTone.amber,
        size: 40,
        radius: 12,
      ),
      title: waiver.title,
      subtitle: [
        data.orgName(waiver.organizationId),
        if (signed && sig != null)
          'Signed ${DateFormat('MMM d, yyyy').format(sig.signedAt.toLocal())}'
        else if (sig?.isExpired == true)
          'Signature expired — please sign again'
        else
          'Action needed',
      ].join(' · '),
      trailing: Text(
        signed ? 'Signed' : 'Sign',
        style: NfType.label(
          color: signed ? KhidmahColors.green : KhidmahColors.violet,
        ),
      ),
      onTap: () => context.push('/profile/onboarding/waiver/${waiver.id}'),
    );
  }
}

String _prettyStatus(String status) {
  if (status.isEmpty) return 'On file';
  return status[0].toUpperCase() + status.substring(1).replaceAll('_', ' ');
}
