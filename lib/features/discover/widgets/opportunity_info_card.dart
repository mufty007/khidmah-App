import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';
import 'package:khidmah/data/models/opportunity_models.dart';

class OpportunityInfoCard extends StatelessWidget {
  const OpportunityInfoCard({
    super.key,
    required this.opportunity,
    required this.currentStreak,
  });

  final OpportunityItem opportunity;
  final int currentStreak;

  @override
  Widget build(BuildContext context) {
    final points = computeOpportunityPoints(opportunity);
    final hours = formatOpportunityDurationHours(opportunity);
    final needed = opportunity.volunteersNeeded;
    final volunteerTitle = needed != null && needed > 0
        ? '${opportunity.signupCount} of $needed volunteers'
        : '${opportunity.signupCount} volunteers';
    final volunteerSubtitle = needed != null && needed > 0
        ? '${opportunity.signupCount} volunteers signed up'
        : 'Open to all volunteers';
    final streakLabel = currentStreak > 0
        ? 'Counts toward your $currentStreak-week streak'
        : 'Counts toward your streak';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KhidmahColors.cardBorder),
      ),
      child: Column(
        children: [
          if (opportunity.location != null &&
              opportunity.location!.isNotEmpty)
            _InfoRow(
              icon: Icons.place_outlined,
              title: opportunity.location!,
              subtitle: opportunity.organizationName,
              showDivider: true,
            ),
          _InfoRow(
            icon: Icons.people_outline,
            title: volunteerTitle,
            subtitle: volunteerSubtitle,
            showDivider: true,
          ),
          _InfoRow(
            icon: Icons.schedule,
            title: '$hours · $points points',
            subtitle: streakLabel,
            showDivider: false,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.showDivider,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: KhidmahColors.discoverNavy.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              const SizedBox(width: 12),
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
                    const SizedBox(height: 2),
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
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            indent: 68,
            endIndent: 16,
            color: KhidmahColors.cardBorder,
          ),
      ],
    );
  }
}

class OpportunityHighlightBox extends StatelessWidget {
  const OpportunityHighlightBox({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KhidmahColors.discoverBadgeBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.nightlight_round,
            size: 18,
            color: KhidmahColors.discoverBadgeText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: KhidmahColors.discoverBadgeText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
