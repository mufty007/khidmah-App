import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/profile/widgets/certificate_featured_card.dart';
import 'package:khidmah/features/profile/widgets/certificate_helpers.dart';
import 'package:khidmah/features/profile/widgets/certificate_list_section.dart';
import 'package:khidmah/features/profile/widgets/certificate_progress_card.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';

class CertificatesTabContent extends ConsumerWidget {
  const CertificatesTabContent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final certs = ref.watch(certificatesProvider);
    final dashboard = ref.watch(dashboardProvider);
    final goals = ref.watch(growthGoalsProvider);
    final profile = ref.watch(profileDataProvider);
    final volunteerName = profile.valueOrNull?.fullName;

    return ColoredBox(
      color: KhidmahColors.pageBackground,
      child: certs.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          final featured = list.isNotEmpty ? list.first : null;
          final rest =
              list.length > 1 ? list.sublist(1) : <Map<String, dynamic>>[];
          final totalHours =
              (dashboard.valueOrNull?.stats.totalHours ?? 0).toDouble();
          final goalHours = goals.valueOrNull?.monthlyHoursGoal ?? 40;

          return RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async {
              ref.invalidate(certificatesProvider);
              ref.invalidate(dashboardProvider);
              ref.invalidate(growthGoalsProvider);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (featured != null) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 8)),
                  SliverToBoxAdapter(
                    child: CertificateFeaturedCard(
                      cert: featured,
                      volunteerName: volunteerName,
                    ),
                  ),
                ] else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: KhidmahEmptyState(
                      icon: Icons.workspace_premium_outlined,
                      title: 'No certificates yet',
                      subtitle:
                          'Complete verified hours to earn your first certificate.',
                    ),
                  ),
                if (rest.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  SliverToBoxAdapter(
                    child: CertificateListSection(
                      certificates: rest,
                      onTap: (cert) => _onCertTap(context, cert),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
                SliverToBoxAdapter(
                  child: CertificateProgressCard(
                    currentHours: totalHours,
                    goalHours: goalHours,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          );
        },
      ),
    );
  }

  void _onCertTap(BuildContext context, Map<String, dynamic> cert) {
    final pdf = certificatePdfUrl(cert);
    if (pdf != null) {
      launchCertificateUrl(context, pdf, missingMessage: 'PDF not available');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              certificateTitle(cert),
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${certificateHours(cert)} hours · ${certificateOrgName(cert) ?? 'Organization'}',
              style: certificateMutedStyle(),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                launchCertificateUrl(
                  context,
                  certificateShareUrl(cert),
                  missingMessage: 'Share link not available yet',
                );
              },
              child: const Text('Share link'),
            ),
          ],
        ),
      ),
    );
  }
}
