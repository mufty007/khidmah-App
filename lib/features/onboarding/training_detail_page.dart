import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// One training module: read the brief, then mark it complete for review.
class TrainingDetailPage extends ConsumerStatefulWidget {
  const TrainingDetailPage({super.key, required this.moduleId});

  final String moduleId;

  @override
  ConsumerState<TrainingDetailPage> createState() => _TrainingDetailPageState();
}

class _TrainingDetailPageState extends ConsumerState<TrainingDetailPage> {
  bool _acked = false;
  bool _saving = false;

  Future<void> _complete(TrainingModule module) async {
    if (_saving) return;
    if (!_acked) {
      nfToast(
        context,
        'Confirm that you finished this training first.',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(onboardingRepositoryProvider).markTrainingComplete(module);
      ref.invalidate(onboardingSnapshotProvider);
      if (!mounted) return;
      nfToast(context, 'Marked complete. Awaiting verification.');
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile/training');
      }
    } catch (e) {
      if (mounted) {
        nfToast(context, 'Couldn’t save that. $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
      data: (data) {
        TrainingModule? module;
        for (final m in data.modules) {
          if (m.id == widget.moduleId) module = m;
        }
        if (module == null) {
          return NfPage(
            backLabel: 'Training',
            onBack: () => context.canPop()
                ? context.pop()
                : context.go('/profile/training'),
            title: 'Training',
            children: const [
              SizedBox(height: 24),
              NfEmpty(
                icon: Icons.school_outlined,
                title: 'This module isn’t available',
                message: 'It may have been turned off by the organization.',
              ),
            ],
          );
        }

        final canAct = module.needsAction;
        final desc = module.description ?? '';
        final looksHtml = desc.contains('<');

        return NfPage(
          backLabel: 'Training',
          onBack: () => context.canPop()
              ? context.pop()
              : context.go('/profile/training'),
          title: module.name,
          subtitle: data.orgName(module.organizationId),
          bottomBar: canAct
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: NfButton(
                      label: module.status == TrainingStatus.expired
                          ? 'Submit renewal'
                          : 'Mark complete',
                      loading: _saving,
                      onPressed: () => _complete(module!),
                    ),
                  ),
                )
              : null,
          children: [
            const SizedBox(height: 16),
            NfCard(
              child: Row(
                children: [
                  NfIconTile(
                    icon: Icons.school_outlined,
                    tone: canAct ? KhidmahTone.amber : KhidmahTone.green,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(module.statusLabel, style: NfType.title(size: 15)),
                        const SizedBox(height: 2),
                        Text(_statusHelp(module), style: NfType.meta(size: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NfCard(
              child: desc.isEmpty
                  ? Text(
                      'Complete this training with your organization, then mark it done here. A coordinator will verify it.',
                      style: NfType.body(size: 14.5),
                    )
                  : looksHtml
                  ? KhidmahHtml(desc, textStyle: NfType.body(size: 14.5))
                  : Text(desc, style: NfType.body(size: 14.5)),
            ),
            if (module.requiredForSkills.isNotEmpty) ...[
              const SizedBox(height: 12),
              NfCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Required for', style: NfType.label()),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final s in module.requiredForSkills)
                          Container(
                            height: 30,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: KhidmahColors.violetSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s,
                              style: NfType.label(color: KhidmahColors.violet),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (module.expiresAfterDays != null) ...[
              const SizedBox(height: 12),
              NfCard(
                child: Text(
                  'This training expires ${module.expiresAfterDays} days after it is completed.',
                  style: NfType.meta(size: 13.5),
                ),
              ),
            ],
            if (module.completedAt != null) ...[
              const SizedBox(height: 12),
              NfCard(
                child: Text(
                  [
                    'Submitted ${DateFormat('MMM d, yyyy').format(module.completedAt!.toLocal())}',
                    if (module.expiresAt != null)
                      'Expires ${DateFormat('MMM d, yyyy').format(module.expiresAt!.toLocal())}',
                  ].join(' · '),
                  style: NfType.meta(size: 13.5),
                ),
              ),
            ],
            if (canAct) ...[
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _acked,
                onChanged: (v) => setState(() => _acked = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KhidmahColors.night,
                title: Text(
                  'I finished this training and I’m ready for a coordinator to verify it.',
                  style: NfType.body(size: 13.5),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  String _statusHelp(TrainingModule m) => switch (m.status) {
    TrainingStatus.notStarted => 'Read the brief, then mark it complete.',
    TrainingStatus.pending => 'A coordinator still needs to verify this.',
    TrainingStatus.completed => 'This module is verified.',
    TrainingStatus.expired => 'This training expired. Submit it again.',
  };
}
