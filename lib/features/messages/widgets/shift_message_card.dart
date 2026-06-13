import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/opportunity_display.dart';

class ShiftMessageCard extends ConsumerWidget {
  const ShiftMessageCard({
    super.key,
    required this.shiftId,
    required this.onViewShift,
  });

  final String shiftId;
  final VoidCallback onViewShift;

  static String? parseShiftId(String content) {
    final structured = RegExp(r'\[\[shift:([a-f0-9-]{36})\]\]')
        .firstMatch(content)
        ?.group(1);
    if (structured != null) return structured;

    return RegExp(r'/discover/([a-f0-9-]{36})', caseSensitive: false)
        .firstMatch(content)
        ?.group(1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opp = ref.watch(opportunityDetailProvider(shiftId));

    return opp.when(
      loading: () => const SizedBox(
        width: 280,
        height: 120,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => _ShiftCardShell(
        title: 'Volunteer shift',
        subtitle: 'Tap to view details',
        points: null,
        onViewShift: onViewShift,
      ),
      data: (o) {
        if (o == null) {
          return _ShiftCardShell(
            title: 'Volunteer shift',
            subtitle: 'Tap to view details',
            points: null,
            onViewShift: onViewShift,
          );
        }
        final points = computeOpportunityPoints(o);
        final day = DateFormat('EEE').format(o.startTime);
        final time = DateFormat('h:mm a').format(o.startTime);
        final dept = o.departmentName ?? o.organizationName;
        return _ShiftCardShell(
          title: o.title,
          subtitle: '$day $time · $dept · +$points pts',
          points: points,
          onViewShift: onViewShift,
        );
      },
    );
  }
}

class _ShiftCardShell extends StatelessWidget {
  const _ShiftCardShell({
    required this.title,
    required this.subtitle,
    required this.points,
    required this.onViewShift,
  });

  final String title;
  final String subtitle;
  final int? points;
  final VoidCallback onViewShift;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KhidmahColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: KhidmahColors.discoverNavy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: KhidmahColors.discoverBadgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Invite a friend',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: KhidmahColors.discoverBadgeText,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onViewShift,
                  child: Text(
                    'View shift',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: KhidmahColors.discoverNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
