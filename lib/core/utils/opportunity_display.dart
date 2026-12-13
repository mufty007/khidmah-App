import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/badge_tiers.dart';
import 'package:khidmah/data/models/opportunity_models.dart';

/// Returns true when [date] falls within the current calendar week (Mon–Sun).
bool isThisWeek(DateTime date) {
  final now = DateTime.now();
  final monday = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: now.weekday - DateTime.monday));
  final sunday = monday.add(const Duration(days: 6, hours: 23, minutes: 59));
  return !date.isBefore(monday) && !date.isAfter(sunday);
}

/// Formats a time badge like "SAT 6 AM" or "THU 4:30 PM".
String formatOpportunityTimeBadge(DateTime startTime) {
  final day = DateFormat('EEE').format(startTime).toUpperCase();
  final minute = startTime.minute;
  final time = minute == 0
      ? DateFormat('h a').format(startTime).toUpperCase()
      : DateFormat('h:mm a').format(startTime).toUpperCase();
  return '$day $time';
}

/// Computes reward points from shift duration.
int computeOpportunityPoints(OpportunityItem opportunity) {
  final hours =
      opportunity.endTime.difference(opportunity.startTime).inMinutes / 60.0;
  return (hours * kPointsPerHour).round();
}

/// Progress bar fill color: green when >= 75% staffed, orange otherwise.
Color staffingProgressColor(double ratio) {
  return ratio >= 0.75
      ? KhidmahColors.discoverGreen
      : KhidmahColors.discoverOrange;
}

/// Builds the card subtitle line: "Org · Dept · team-friendly".
String formatOpportunitySubtitle(OpportunityItem opportunity) {
  final parts = <String>[opportunity.organizationName];
  if (opportunity.departmentName != null &&
      opportunity.departmentName!.isNotEmpty) {
    parts.add(opportunity.departmentName!);
  }
  if (opportunity.volunteersNeeded != null &&
      opportunity.volunteersNeeded! >= 4) {
    parts.add('team-friendly');
  }
  return parts.join(' · ');
}

/// Staffing ratio clamped to [0, 1], or null when capacity is unknown.
double? staffingRatio(OpportunityItem opportunity) {
  final needed = opportunity.volunteersNeeded;
  if (needed == null || needed <= 0) return null;
  return (opportunity.signupCount / needed).clamp(0.0, 1.0);
}

/// Duration in hours as a display string, e.g. "2.5 hours".
String formatOpportunityDurationHours(OpportunityItem opportunity) {
  final hours =
      opportunity.endTime.difference(opportunity.startTime).inMinutes / 60.0;
  final rounded = (hours * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) {
    return '${rounded.toInt()} hours';
  }
  return '$rounded hours';
}

/// Date chip for detail header, e.g. "Thu, Jun 11".
String formatOpportunityDateChip(DateTime startTime) {
  return DateFormat('EEE, MMM d').format(startTime);
}

/// Time range chip for detail header, e.g. "4:30 – 7:00 PM".
String formatOpportunityTimeRangeChip(DateTime start, DateTime end) {
  return '${DateFormat('h:mm').format(start)} – ${DateFormat('h:mm a').format(end)}';
}

/// True when title or description mentions Maghrib or Iftar context.
bool hasMaghribContext(OpportunityItem opportunity) {
  final text = '${opportunity.title} ${opportunity.description ?? ''}'
      .toLowerCase();
  return text.contains('maghrib') || text.contains('iftar');
}

/// Highlight copy for Maghrib-adjacent opportunities.
String formatMaghribHighlightMessage(OpportunityItem opportunity) {
  final endFormatted = DateFormat('h:mm a').format(opportunity.endTime);
  return 'Wraps up at $endFormatted — pray on site or head home.';
}

/// Computes points from arbitrary start/end times (for shift check-in pass).
int computePointsFromDuration(DateTime start, DateTime end) {
  final hours = end.difference(start).inMinutes / 60.0;
  return (hours * kPointsPerHour).round();
}

/// Relative start label for check-in badge, e.g. "starts in 25 min".
String formatStartsInLabel(DateTime startTime) {
  final diff = startTime.difference(DateTime.now());
  if (diff.isNegative) return 'started';
  final minutes = diff.inMinutes;
  if (minutes < 1) return 'starts now';
  if (minutes < 60) return 'starts in $minutes min';
  final hours = (minutes / 60).floor();
  if (hours < 24) return 'starts in $hours hr';
  final days = (hours / 24).floor();
  return 'starts in $days d';
}

/// Strips simple HTML tags for plain-text display.
String stripHtmlTags(String html) {
  return html
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
