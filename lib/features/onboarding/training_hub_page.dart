import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Training modules assigned by the volunteer's organizations.
class TrainingHubPage extends ConsumerStatefulWidget {
  const TrainingHubPage({super.key});

  @override
  ConsumerState<TrainingHubPage> createState() => _TrainingHubPageState();
}

class _TrainingHubPageState extends ConsumerState<TrainingHubPage> {
  int _tab = 0;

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
        final done = data.modules
            .where((m) => m.status == TrainingStatus.completed)
            .length;
        final visible = [
          for (final m in data.modules)
            if (_matchesTab(m.status, _tab)) m,
        ];
        return NfPage(
          backLabel: 'Back',
          onBack: () => context.canPop() ? context.pop() : context.go('/home'),
          title: 'Training',
          subtitle:
              'Read, watch, and take any quiz, then submit to an admin or coordinator.',
          onRefresh: () async => ref.invalidate(onboardingSnapshotProvider),
          children: [
            const SizedBox(height: 18),
            if (data.modules.isEmpty)
              const NfEmpty(
                icon: Icons.school_outlined,
                title: 'No training assigned',
                message:
                    'Modules from your organizations will appear here when they are published.',
              )
            else ...[
              NfSegmented(
                labels: const ['To do', 'Waiting', 'Done'],
                selected: _tab,
                onSelected: (i) => setState(() => _tab = i),
              ),
              const SizedBox(height: 14),
              NfCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Training progress',
                            style: NfType.title(size: 15),
                          ),
                        ),
                        Text(
                          '$done/${data.modules.length} verified',
                          style: NfType.meta(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    NfProgressBar(
                      value: data.modules.isEmpty
                          ? 0
                          : done / data.modules.length,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (visible.isEmpty)
                NfEmpty(
                  icon: Icons.school_outlined,
                  title: _emptyTitle(_tab),
                  message: _emptyMessage(_tab),
                )
              else
                NfListCard(
                  children: [
                    for (final m in visible)
                      NfRow(
                        leading: NfIconTile(
                          icon: _icon(m.status),
                          tone: _tone(m.status),
                          size: 40,
                          radius: 12,
                        ),
                        title: m.name,
                        subtitle:
                            '${data.orgName(m.organizationId)} · ${m.statusLabel} · ${m.lessonSummary}',
                        onTap: () => context.push('/profile/training/${m.id}'),
                      ),
                  ],
                ),
            ],
            const SizedBox(height: 96),
          ],
        );
      },
    );
  }

  bool _matchesTab(TrainingStatus status, int tab) => switch (tab) {
    0 =>
      status == TrainingStatus.notStarted ||
          status == TrainingStatus.inProgress ||
          status == TrainingStatus.expired,
    1 => status == TrainingStatus.pending,
    _ => status == TrainingStatus.completed,
  };

  String _emptyTitle(int tab) => switch (tab) {
    1 => 'Nothing waiting',
    2 => 'No verified modules yet',
    _ => 'No modules to finish',
  };

  String _emptyMessage(int tab) => switch (tab) {
    1 => 'Submitted modules wait here until an admin or coordinator verifies them.',
    2 => 'Verified modules will appear here.',
    _ => 'Assigned modules that still need reading, a quiz, or a video will appear here.',
  };

  IconData _icon(TrainingStatus s) => switch (s) {
    TrainingStatus.notStarted => Icons.menu_book_outlined,
    TrainingStatus.inProgress => Icons.play_circle_outline_rounded,
    TrainingStatus.pending => Icons.hourglass_top_rounded,
    TrainingStatus.completed => Icons.check_rounded,
    TrainingStatus.expired => Icons.error_outline_rounded,
  };

  KhidmahTone _tone(TrainingStatus s) => switch (s) {
    TrainingStatus.notStarted => KhidmahTone.amber,
    TrainingStatus.inProgress => KhidmahTone.amber,
    TrainingStatus.pending => KhidmahTone.blue,
    TrainingStatus.completed => KhidmahTone.green,
    TrainingStatus.expired => KhidmahTone.rose,
  };
}
