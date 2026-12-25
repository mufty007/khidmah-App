import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/onboarding_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Training modules assigned by the volunteer's organizations.
class TrainingHubPage extends ConsumerWidget {
  const TrainingHubPage({super.key});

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
      data: (data) {
        final done = data.modules
            .where((m) => m.status == TrainingStatus.completed)
            .length;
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
              NfListCard(
                children: [
                  for (final m in data.modules)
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
          ],
        );
      },
    );
  }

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
