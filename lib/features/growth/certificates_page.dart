import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/profile/widgets/certificate_helpers.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:url_launcher/url_launcher.dart';

/// "My Certificates": the latest certificate, older ones, progress to the
/// next milestone and a way to request a new certificate.
class CertificatesPage extends ConsumerWidget {
  const CertificatesPage({super.key});

  static const _milestones = [10, 25, 50, 100, 150, 250, 500, 1000];

  Future<void> _open(BuildContext context, String? url) async {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        nfToast(context, 'This certificate has no file yet.', error: true);
      }
    }
  }

  void _share(BuildContext context, Map<String, dynamic> cert) {
    final url = certificateShareUrl(cert);
    if (url == null) {
      nfToast(
        context,
        'No share link yet. Ask your organization.',
        error: true,
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: url));
    nfToast(context, 'Link copied. Paste it into an application or email.');
  }

  Future<void> _request(BuildContext context, WidgetRef ref) async {
    final memberships = await ref.read(organizationMembershipsProvider.future);
    if (!context.mounted) return;
    if (memberships.isEmpty) {
      nfToast(
        context,
        'Join an organization first. Certificates come from them.',
        error: true,
      );
      return;
    }
    final orgId = await showNfSheet<String>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Request a certificate',
        subtitle:
            'We’ll ask the organization’s admins to issue a certificate for '
            'your verified hours.',
        children: [
          NfListCard(
            children: [
              for (final m in memberships)
                NfRow(
                  leading: NfAvatar(
                    name: m.name,
                    imageUrl: m.logoUrl,
                    size: 40,
                  ),
                  title: m.name,
                  subtitle: '${m.shiftCount} shifts served',
                  chevron: true,
                  onTap: () => Navigator.of(ctx).pop(m.id),
                ),
            ],
          ),
        ],
      ),
    );
    if (orgId == null || !context.mounted) return;
    try {
      final name =
          ref.read(volunteerIdentityProvider).valueOrNull?.fullName ??
          'A volunteer';
      await ref
          .read(growthRepositoryProvider)
          .requestCertificate(organizationId: orgId, volunteerName: name);
      if (context.mounted) {
        nfToast(context, 'Request sent. You’ll be notified when it’s ready.');
      }
    } catch (e) {
      if (context.mounted) {
        nfToast(context, 'Couldn’t send the request: $e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final certs = ref.watch(certificatesProvider);
    final hours =
        (ref.watch(dashboardProvider).valueOrNull?.stats.totalHours ?? 0)
            .toDouble();
    final name = ref.watch(volunteerIdentityProvider).valueOrNull?.fullName;
    final next = _milestones.firstWhere(
      (m) => m > hours,
      orElse: () => (hours ~/ 500 + 1) * 500,
    );
    final remaining = next - hours;
    final shiftsToGo = (remaining / 2.5).ceil();

    return NfPage(
      backLabel: 'Profile',
      onBack: () => context.canPop() ? context.pop() : context.go('/profile'),
      title: 'My Certificates',
      subtitle:
          'Verified records of your service. Share them with schools and '
          'employers.',
      onRefresh: () async {
        ref.invalidate(certificatesProvider);
        await ref.read(dashboardProvider.notifier).refresh();
      },
      children: [
        const SizedBox(height: 18),
        ...certs.when(
          loading: () => const [NfLoading()],
          error: (e, _) => [
            NfEmpty(
              icon: Icons.cloud_off_rounded,
              title: 'Couldn’t load certificates',
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(certificatesProvider),
            ),
          ],
          data: (list) => [
            if (list.isEmpty)
              const NfEmpty(
                icon: Icons.workspace_premium_outlined,
                title: 'No certificates yet',
                message:
                    'Serve verified hours, then request one from your '
                    'organization below.',
              )
            else ...[
              _Featured(
                cert: list.first,
                name: name,
                onDownload: () => _open(context, certificatePdfUrl(list.first)),
                onShare: () => _share(context, list.first),
              ),
              if (list.length > 1) ...[
                const SizedBox(height: 12),
                NfListCard(
                  children: [
                    for (final c in list.skip(1))
                      NfRow(
                        leading: const NfIconTile(
                          icon: Icons.workspace_premium_outlined,
                        ),
                        title: certificateTitle(c),
                        subtitle: [
                          '${certificateHours(c)} hours',
                          ?certificateOrgName(c),
                          formatCertificateDate(c['generated_at'] as String?),
                        ].where((s) => s.isNotEmpty).join(' · '),
                        chevron: true,
                        onTap: () => _open(context, certificatePdfUrl(c)),
                      ),
                  ],
                ),
              ],
            ],
          ],
        ),
        const SizedBox(height: 12),
        NfCard(
          dashed: true,
          shadow: false,
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('NEXT · $next-HOUR MILESTONE', style: NfType.overline()),
                  const Spacer(),
                  Text(
                    '${hours.toStringAsFixed(hours % 1 == 0 ? 0 : 1)} / $next hours',
                    style: NfType.label(color: KhidmahColors.ink),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              NfProgressBar(
                value: (hours / next).clamp(0.0, 1.0),
                color: KhidmahColors.amber,
                height: 8,
              ),
              const SizedBox(height: 8),
              Text(
                shiftsToGo <= 1
                    ? 'About one more shift to go.'
                    : 'About $shiftsToGo more shifts to go.',
                style: NfType.meta(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        NfButton(
          label: 'Request a certificate',
          icon: Icons.send_rounded,
          style: NfButtonStyle.night,
          onPressed: () => _request(context, ref),
        ),
      ],
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({
    required this.cert,
    required this.name,
    required this.onDownload,
    required this.onShare,
  });
  final Map<String, dynamic> cert;
  final String? name;
  final VoidCallback onDownload;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final details = [
      ?name,
      '${certificateHours(cert)} hours',
      ?certificateOrgName(cert),
    ].join(' · ');

    return NfDarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: KhidmahColors.amber, width: 2),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: KhidmahColors.amber,
                ),
              ),
              const Spacer(),
              const NfGlassPill(
                label: 'VERIFIED',
                icon: Icons.verified_rounded,
                height: 28,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'CERTIFICATE OF SERVICE',
            style: NfType.overline(color: KhidmahColors.lavender, size: 11.5),
          ),
          const SizedBox(height: 4),
          Text(
            certificateTitle(cert),
            style: NfType.title(color: Colors.white, size: 22),
          ),
          const SizedBox(height: 4),
          Text(
            details,
            style: NfType.meta(color: KhidmahColors.lavender, size: 13.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: NfButton(
                  label: 'Download PDF',
                  icon: Icons.download_rounded,
                  height: 48,
                  fontSize: 14.5,
                  onPressed: onDownload,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NfButton(
                  label: 'Share link',
                  icon: Icons.link_rounded,
                  style: NfButtonStyle.ghostDark,
                  height: 48,
                  fontSize: 14.5,
                  onPressed: onShare,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
