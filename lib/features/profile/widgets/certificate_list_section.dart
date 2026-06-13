import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/profile/widgets/certificate_helpers.dart';

class CertificateListSection extends StatelessWidget {
  const CertificateListSection({
    super.key,
    required this.certificates,
    required this.onTap,
  });

  final List<Map<String, dynamic>> certificates;
  final ValueChanged<Map<String, dynamic>> onTap;

  static const _iconBg = Color(0xFFE8E7F2);

  @override
  Widget build(BuildContext context) {
    if (certificates.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KhidmahColors.cardBorder.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < certificates.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: KhidmahColors.cardBorder.withValues(alpha: 0.7),
              ),
            _CertificateRow(
              cert: certificates[i],
              onTap: () => onTap(certificates[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _CertificateRow extends StatelessWidget {
  const _CertificateRow({
    required this.cert,
    required this.onTap,
  });

  final Map<String, dynamic> cert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = certificateTitle(cert);
    final hours = certificateHours(cert);
    final org = certificateOrgName(cert) ?? 'Organization';
    final date = formatCertificateDate(cert['generated_at'] as String?);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: CertificateListSection._iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.star_rounded,
                color: KhidmahColors.discoverNavy,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.discoverNavy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$hours hours · $org${date.isNotEmpty ? ' · $date' : ''}',
                    style: certificateMutedStyle(),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: KhidmahColors.discoverTextMuted.withValues(alpha: 0.55),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
