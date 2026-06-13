import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';

class GrowthKudosCard extends StatelessWidget {
  const GrowthKudosCard({super.key, required this.kudo});

  final Map<String, dynamic> kudo;

  @override
  Widget build(BuildContext context) {
    final giverName = kudo['giver_name'] as String? ?? 'Someone';
    final category = kudo['category'] as String? ?? 'Volunteer';
    final message = kudo['message'] as String? ?? '';
    final createdAt = kudo['created_at'] as String?;
    final pts = kudosPointsForCategory(category);
    final initial = initialsFromName(giverName);
    final dateLabel = formatKudosDate(createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: KhidmahColors.cardBorder.withValues(alpha: 0.9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: KhidmahColors.profileIconBg,
                child: Text(
                  initial,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      giverName,
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$category • $dateLabel',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: KhidmahColors.discoverBadgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+$pts',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: KhidmahColors.discoverBadgeText,
                  ),
                ),
              ),
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '“$message”',
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: KhidmahColors.discoverNavy,
                height: 1.45,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
