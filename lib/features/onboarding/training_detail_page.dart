import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/khidmah_html.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// One training module: read the brief, open any linked material, then
/// confirm completion so a coordinator can verify it.
class TrainingDetailPage extends ConsumerStatefulWidget {
  const TrainingDetailPage({super.key, required this.moduleId});

  final String moduleId;

  @override
  ConsumerState<TrainingDetailPage> createState() => _TrainingDetailPageState();
}

class _TrainingDetailPageState extends ConsumerState<TrainingDetailPage> {
  bool _reviewed = false;
  bool _finished = false;
  bool _saving = false;
  TrainingModule? _fallback;
  bool _fallbackTried = false;

  Future<void> _loadFallback() async {
    if (_fallbackTried) return;
    _fallbackTried = true;
    final module = await ref
        .read(onboardingRepositoryProvider)
        .fetchModule(widget.moduleId);
    if (mounted) setState(() => _fallback = module);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        nfToast(context, 'Couldn’t open that training link.', error: true);
      }
    }
  }

  Future<void> _complete(TrainingModule module) async {
    if (_saving) return;
    if (!_reviewed || !_finished) {
      nfToast(
        context,
        'Confirm that you reviewed and finished this module.',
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
        module ??= _fallback;
        if (module == null) {
          if (!_fallbackTried) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _loadFallback(),
            );
            return const Scaffold(
              backgroundColor: KhidmahColors.page,
              body: NfLoading(),
            );
          }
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
        final org = data.orgName(module.organizationId);

        return NfPage(
          backLabel: 'Training',
          onBack: () => context.canPop()
              ? context.pop()
              : context.go('/profile/training'),
          title: module.name,
          subtitle: org,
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
            const NfSectionHeader(title: 'What to do'),
            NfListCard(
              children: [
                NfRow(
                  leading: const NfIconTile(
                    icon: Icons.menu_book_outlined,
                    size: 40,
                    radius: 12,
                  ),
                  title: '1. Review this module',
                  subtitle: desc.isEmpty
                      ? 'Read the notes from $org below.'
                      : 'Read the training notes below.',
                  chevron: false,
                ),
                if (module.resourceUrl != null)
                  NfRow(
                    leading: const NfIconTile(
                      icon: Icons.open_in_new_rounded,
                      tone: KhidmahTone.amber,
                      size: 40,
                      radius: 12,
                    ),
                    title: 'Open training material',
                    subtitle: module.resourceUrl,
                    onTap: () => _openUrl(module!.resourceUrl!),
                  ),
                NfRow(
                  leading: const NfIconTile(
                    icon: Icons.task_alt_rounded,
                    tone: KhidmahTone.green,
                    size: 40,
                    radius: 12,
                  ),
                  title: '2. Finish the training',
                  subtitle:
                      'Complete any reading, video or in-person session your organization asked for.',
                  chevron: false,
                ),
                NfRow(
                  leading: const NfIconTile(
                    icon: Icons.verified_outlined,
                    size: 40,
                    radius: 12,
                  ),
                  title: '3. Mark it complete',
                  subtitle:
                      'Tell us you’re done. A coordinator will verify it.',
                  chevron: false,
                ),
              ],
            ),
            const SizedBox(height: 12),
            NfCard(
              child: desc.isEmpty
                  ? Text(
                      '$org assigned this module. There isn’t a separate form to sign. Review any instructions they gave you, then mark the module complete here.',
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
                value: _reviewed,
                onChanged: (v) => setState(() => _reviewed = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KhidmahColors.night,
                title: Text(
                  'I reviewed this module.',
                  style: NfType.body(size: 13.5),
                ),
              ),
              CheckboxListTile(
                value: _finished,
                onChanged: (v) => setState(() => _finished = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: KhidmahColors.night,
                title: Text(
                  'I finished the training and I’m ready for a coordinator to verify it.',
                  style: NfType.body(size: 13.5),
                ),
              ),
              const SizedBox(height: 8),
              NfButton(
                label: module.status == TrainingStatus.expired
                    ? 'Submit renewal'
                    : 'I’ve completed this module',
                loading: _saving,
                onPressed: () => _complete(module!),
              ),
            ],
          ],
        );
      },
    );
  }

  String _statusHelp(TrainingModule m) => switch (m.status) {
    TrainingStatus.notStarted =>
      'Review the steps below, then mark the module complete.',
    TrainingStatus.pending => 'A coordinator still needs to verify this.',
    TrainingStatus.completed => 'This module is verified.',
    TrainingStatus.expired => 'This training expired. Submit it again.',
  };
}
