import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/profile/widgets/growth/growth_kudos_card.dart';
import 'package:khidmah/features/profile/widgets/growth/growth_stat_card.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';

class KudosTabContent extends ConsumerWidget {
  const KudosTabContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kudos = ref.watch(kudosProvider);
    final points = ref.watch(pointsProvider);

    return kudos.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: KhidmahColors.primary),
      ),
      error: (e, _) => Center(child: Text('$e')),
      data: (kudosList) {
        final pointsData = points.valueOrNull;
        final kudosCount = kudosList.length;
        var ptsFromKudos =
            pointsFromKudosHistory(pointsData?.history ?? []);
        if (ptsFromKudos == 0 && kudosCount > 0) {
          ptsFromKudos = kudosList.fold<int>(
            0,
            (sum, k) => sum + kudosPointsForCategory(k['category'] as String?),
          );
        }

        return RefreshIndicator(
          color: KhidmahColors.primary,
          onRefresh: () async {
            ref.invalidate(kudosProvider);
            ref.invalidate(pointsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                children: [
                  GrowthStatCard(
                    icon: Icons.favorite_outline,
                    value: '$kudosCount',
                    label: 'kudos received',
                  ),
                  const SizedBox(width: 10),
                  GrowthStatCard(
                    icon: Icons.groups_outlined,
                    value: '—',
                    label: 'kudos given',
                  ),
                  const SizedBox(width: 10),
                  GrowthStatCard(
                    icon: Icons.wb_sunny_outlined,
                    value: '$ptsFromKudos',
                    label: 'pts from kudos',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showSendKudosSheet(context, ref),
                  icon: const Icon(Icons.favorite_outline, size: 20),
                  label: const Text('Send kudos to a teammate'),
                  style: FilledButton.styleFrom(
                    backgroundColor: KhidmahColors.discoverOrange,
                    foregroundColor: KhidmahColors.growthHeroBg,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (kudosList.isEmpty)
                const KhidmahEmptyState(
                  icon: Icons.favorite_outline,
                  title: 'No kudos yet',
                  subtitle:
                      'Keep volunteering — recognition will show up here.',
                )
              else
                ...kudosList.map((k) => GrowthKudosCard(kudo: k)),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSendKudosSheet(BuildContext context, WidgetRef ref) async {
    final users = await ref.read(messageableUsersProvider.future);
    if (!context.mounted) return;

    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No teammates available to send kudos to yet.'),
        ),
      );
      return;
    }

    MessageableUser? picked;
    final messageCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Send kudos',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<MessageableUser>(
              decoration: const InputDecoration(labelText: 'To'),
              items: users
                  .map(
                    (u) => DropdownMenuItem(
                      value: u,
                      child: Text(u.fullName),
                    ),
                  )
                  .toList(),
              onChanged: (v) => picked = v,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageCtrl,
              decoration: const InputDecoration(
                labelText: 'Message',
                hintText: 'Share what they did well...',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if (picked == null || messageCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Kudos appreciation noted — full send flow coming soon.',
                    ),
                  ),
                );
              },
              child: const Text('Send'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );

    messageCtrl.dispose();
  }
}
