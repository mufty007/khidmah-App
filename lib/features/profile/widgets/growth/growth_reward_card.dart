import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/growth_display.dart';

class GrowthRewardCard extends StatelessWidget {
  const GrowthRewardCard({
    super.key,
    required this.item,
    required this.canAfford,
    required this.onRedeem,
  });

  final Map<String, dynamic> item;
  final bool canAfford;
  final VoidCallback? onRedeem;

  @override
  Widget build(BuildContext context) {
    final name = item['name'] as String? ?? 'Reward';
    final cost = (item['points_required'] as num?)?.toInt() ?? 0;
    final category = rewardCategoryForItem(item);
    final icon = rewardIconForCategory(category);
    final iconBg = rewardIconBgForCategory(category);
    final iconColor = rewardIconColorForCategory(category);
    final subtitle = rewardSubtitleForItem(item);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KhidmahColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    color: KhidmahColors.discoverTextMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (canAfford)
            Material(
              color: KhidmahColors.discoverOrange,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: onRedeem,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(
                    'Redeem · $cost',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: KhidmahColors.growthHeroBg,
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE8E8EC),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$cost pts',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KhidmahColors.discoverTextMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
