import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/dashboard_models.dart';
import 'package:khidmah/features/home/widgets/staffing_callout_card.dart';
import 'package:khidmah/features/home/widgets/up_next_shift_card.dart';

class UpcomingShiftsSection extends StatelessWidget {
  const UpcomingShiftsSection({
    super.key,
    required this.shifts,
    this.staffingCallout,
    required this.onFindOpportunities,
  });

  final List<UpcomingShift> shifts;
  final StaffingCallout? staffingCallout;
  final VoidCallback onFindOpportunities;

  @override
  Widget build(BuildContext context) {
    final nextShift = shifts.isNotEmpty ? shifts.first : null;
    final hasContent = nextShift != null || staffingCallout != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Up next',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: KhidmahColors.discoverNavy,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => context.go('/schedule'),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Schedule',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: KhidmahColors.authMuted,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: KhidmahColors.authMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!hasContent)
            _EmptyState(onFindOpportunities: onFindOpportunities)
          else ...[
            if (nextShift != null)
              UpNextShiftCard(
                shift: nextShift,
                onTap: () => context.go('/schedule'),
              ),
            if (nextShift != null && staffingCallout != null)
              const SizedBox(height: 12),
            if (staffingCallout != null)
              StaffingCalloutCard(
                callout: staffingCallout!,
                onTap: () =>
                    context.go('/discover/${staffingCallout!.opportunityId}'),
              ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onFindOpportunities});

  final VoidCallback onFindOpportunities;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KhidmahColors.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: KhidmahColors.discoverNavy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              size: 32,
              color: KhidmahColors.discoverNavy,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Nothing on your schedule',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: KhidmahColors.discoverNavy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Find opportunities near you and sign up for your first shift.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 14,
              color: KhidmahColors.discoverTextMuted,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onFindOpportunities,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: const Text('Find shifts'),
            style: FilledButton.styleFrom(
              backgroundColor: KhidmahColors.gold,
              foregroundColor: KhidmahColors.homeHeroBg,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
