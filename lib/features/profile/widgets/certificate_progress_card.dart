import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/khidmah_dashed_border.dart';

class CertificateProgressCard extends StatelessWidget {
  const CertificateProgressCard({
    super.key,
    required this.currentHours,
    required this.goalHours,
    this.milestoneLabel = 'SUMMER OF SERVICE',
  });

  final double currentHours;
  final int goalHours;
  final String milestoneLabel;

  static const _trackColor = Color(0xFFE8E7F2);

  @override
  Widget build(BuildContext context) {
    final progress = goalHours > 0
        ? (currentHours / goalHours).clamp(0.0, 1.0)
        : 0.0;
    final hoursLabel =
        '${currentHours.toStringAsFixed(1)} / $goalHours hours';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: KhidmahDashedBorder(
        radius: 20,
        color: KhidmahColors.discoverTextMuted.withValues(alpha: 0.35),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'NEXT · $milestoneLabel',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: KhidmahColors.discoverTextMuted,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Text(
                    hoursLabel,
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: KhidmahColors.discoverTextMuted,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: _trackColor,
                  color: KhidmahColors.discoverOrange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
