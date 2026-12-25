import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/features/growth/growth_hub_tab.dart';

/// Maps web-style notification [link] paths to volunteer shell routes.
String? volunteerRouteFromNotificationLink(String? link) {
  if (link == null || link.isEmpty) return null;
  final conversation = Uri.tryParse(link)?.queryParameters['conversation'];
  if (conversation != null &&
      RegExp(r'^[a-f0-9-]{36}$', caseSensitive: false).hasMatch(conversation)) {
    return '/messages/chat/$conversation';
  }
  final path = link.split('?').first.toLowerCase();

  if (path.contains('messages')) {
    return '/messages';
  }
  if (path.contains('inbox') || path.contains('notification')) {
    return '/home/notifications';
  }
  if (path.contains('schedule') || path.contains('shifts')) {
    return '/schedule';
  }
  final oppId = RegExp(
    r'opportunit(?:y|ies)?[/:]([a-f0-9-]{36})',
    caseSensitive: false,
  ).firstMatch(path)?.group(1);
  if (oppId != null) return '/shift/$oppId';
  if (path.contains('discover') ||
      path.contains('opportunit') ||
      path.contains('find-opportunit')) {
    return '/discover';
  }
  if (path.contains('leaderboard')) {
    return '/profile/leaderboard';
  }
  if (path.contains('certificate')) {
    return '/profile/certificates';
  }
  if (path.contains('reward')) {
    return '/profile/growth?tab=rewards';
  }
  if (path.contains('kudos')) {
    return '/profile/growth?tab=kudos';
  }
  if (path.contains('points')) {
    return '/profile/growth?tab=points';
  }
  // Web training lives under /volunteer/growth/training/:id. Match it
  // before the generic growth page, or Open lands on Growth & Rewards.
  final trainingId = RegExp(
    r'training/([a-f0-9-]{36})',
    caseSensitive: false,
  ).firstMatch(path)?.group(1);
  if (trainingId != null) return '/profile/training/$trainingId';
  if (path.contains('training')) {
    return '/profile/training';
  }
  if (path.contains('onboarding') || path.contains('waiver')) {
    return '/profile/onboarding';
  }
  if (path.contains('growth')) {
    return '/profile/growth';
  }
  if (path.contains('profile') || path.contains('settings')) {
    return '/profile';
  }
  if (path == '/dashboard' || path == '/volunteer' || path == '/home') {
    return '/home';
  }
  if (path.startsWith('/volunteer/')) {
    final sub = path.replaceFirst('/volunteer/', '');
    if (sub.startsWith('messages')) return '/messages';
    if (sub.startsWith('inbox') || sub.startsWith('notification')) {
      return '/home/notifications';
    }
    if (sub.startsWith('schedule')) return '/schedule';
    if (sub.startsWith('find-opportunities')) return '/discover';
    if (sub.startsWith('leaderboard')) return '/profile/leaderboard';
    if (sub.startsWith('certificate')) return '/profile/certificates';
    if (sub.startsWith('reward')) return '/profile/growth?tab=rewards';
    if (sub.startsWith('kudos')) return '/profile/growth?tab=kudos';
    if (sub.startsWith('points')) return '/profile/growth?tab=points';
    if (sub.contains('training')) {
      final id = RegExp(
        r'training/([a-f0-9-]{36})',
        caseSensitive: false,
      ).firstMatch(sub)?.group(1);
      return id == null ? '/profile/training' : '/profile/training/$id';
    }
    if (sub.startsWith('onboarding') || sub.startsWith('waiver')) {
      return '/profile/onboarding';
    }
    if (sub.startsWith('growth')) return '/profile/growth';
    if (sub.startsWith('profile')) return '/profile';
    return '/home';
  }
  return null;
}

void navigateFromNotificationLink(
  BuildContext context,
  WidgetRef ref, {
  required String? link,
  bool openNotificationsTab = false,
}) {
  final route = volunteerRouteFromNotificationLink(link);
  if (route == null) return;

  final uri = Uri.parse(route);
  final tab = GrowthHubTabX.fromQuery(uri.queryParameters['tab']);
  if (tab != null) {
    ref.read(growthHubTabProvider.notifier).state = tab;
  }

  context.go(route);
}

/// Decodes common HTML entities (`&nbsp;`, `&amp;`, numeric codes, etc.).
String decodeHtmlEntities(String input) {
  if (input.isEmpty) return input;

  var s = input;
  const named = {
    'nbsp': ' ',
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
  };

  s = s.replaceAllMapped(RegExp(r'&([a-zA-Z]+);'), (match) {
    final key = match.group(1)!.toLowerCase();
    return named[key] ?? match.group(0)!;
  });

  s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (match) {
    final code = int.tryParse(match.group(1)!, radix: 16);
    if (code == null || code <= 0 || code > 0x10FFFF) return match.group(0)!;
    return String.fromCharCode(code);
  });

  s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (match) {
    final code = int.tryParse(match.group(1)!);
    if (code == null || code <= 0 || code > 0x10FFFF) return match.group(0)!;
    return String.fromCharCode(code);
  });

  return s.replaceAll('\u00A0', ' ');
}

String stripHtmlForPreview(String html) {
  if (html.isEmpty) return '';
  final stripped = html.replaceAll(RegExp(r'<[^>]*>'), ' ');
  return decodeHtmlEntities(stripped).replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Plain-text body for detail view when message is not HTML.
String formatNotificationMessage(String message) {
  if (message.isEmpty) return '';
  if (message.contains('<')) {
    return stripHtmlForPreview(message);
  }
  return decodeHtmlEntities(message).trim();
}

enum InboxCategoryFilter { all, shifts, points, social }

IconData notificationIconForType(String type) {
  switch (type) {
    case 'signup':
      return Icons.person_add_outlined;
    case 'check_in':
      return Icons.check_circle_outline;
    case 'reminder':
      return Icons.alarm_outlined;
    case 'announcement':
      return Icons.campaign_outlined;
    case 'certificate_request':
      return Icons.workspace_premium_outlined;
    default:
      return Icons.notifications_outlined;
  }
}

InboxCategoryFilter inboxCategoryForNotification(AppNotification n) {
  final title = n.title.toLowerCase();
  final link = (n.link ?? '').toLowerCase();
  final type = n.type.toLowerCase();

  if (title.contains('kudos') ||
      title.contains('streak') ||
      title.contains('social') ||
      title.contains('heart') ||
      title.contains('team') ||
      title.contains('invited') ||
      link.contains('team') ||
      link.contains('group')) {
    return InboxCategoryFilter.social;
  }

  if (title.contains('pts') ||
      title.contains('points') ||
      type == 'certificate_request' ||
      link.contains('growth') ||
      link.contains('reward')) {
    return InboxCategoryFilter.points;
  }

  if (type == 'signup' ||
      type == 'check_in' ||
      type == 'reminder' ||
      title.contains('shift') ||
      title.contains('confirmed') ||
      link.contains('schedule') ||
      link.contains('opportunit')) {
    return InboxCategoryFilter.shifts;
  }

  return InboxCategoryFilter.shifts;
}

class NotificationDisplayStyle {
  const NotificationDisplayStyle({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
}

NotificationDisplayStyle notificationDisplayStyle(AppNotification n) {
  final category = inboxCategoryForNotification(n);
  final type = n.type.toLowerCase();
  final title = n.title.toLowerCase();

  if (category == InboxCategoryFilter.points ||
      title.contains('pts') ||
      title.contains('points')) {
    return const NotificationDisplayStyle(
      icon: Icons.auto_awesome_outlined,
      backgroundColor: Color(0xFFFFF3D6),
      iconColor: Color(0xFFB8860B),
    );
  }

  if (category == InboxCategoryFilter.social) {
    if (title.contains('kudos') || title.contains('heart')) {
      return const NotificationDisplayStyle(
        icon: Icons.favorite_outline,
        backgroundColor: Color(0xFFFFF3D6),
        iconColor: Color(0xFFB8860B),
      );
    }
    if (title.contains('streak')) {
      return const NotificationDisplayStyle(
        icon: Icons.local_fire_department_outlined,
        backgroundColor: Color(0xFFFFF3D6),
        iconColor: Color(0xFFB8860B),
      );
    }
    return const NotificationDisplayStyle(
      icon: Icons.groups_outlined,
      backgroundColor: Color(0xFFF0E8FF),
      iconColor: Color(0xFF6B4E9B),
    );
  }

  if (type == 'check_in' || title.contains('confirmed')) {
    return const NotificationDisplayStyle(
      icon: Icons.check_circle_outline,
      backgroundColor: Color(0xFFE8F5E9),
      iconColor: Color(0xFF2E7D32),
    );
  }

  if (type == 'reminder') {
    return const NotificationDisplayStyle(
      icon: Icons.calendar_today_outlined,
      backgroundColor: Color(0xFFE8F0FF),
      iconColor: Color(0xFF3B5998),
    );
  }

  return NotificationDisplayStyle(
    icon: notificationIconForType(n.type),
    backgroundColor: const Color(0xFFF3F4F6),
    iconColor: const Color(0xFF2D264B),
  );
}

/// Opens a volunteer route from a notification or message link without
/// breaking the back stack: full-screen pages are pushed, tab pages are
/// navigated to (their parent tab page stays underneath).
void openVolunteerRoute(BuildContext context, String route) {
  final path = Uri.parse(route).path;
  final segments = path.split('/').where((s) => s.isNotEmpty).toList();
  final fullScreen =
      path.startsWith('/share/') ||
      path.startsWith('/shift/') ||
      path.startsWith('/booked/') ||
      path.startsWith('/messages/chat/') ||
      (segments.length >= 2 && segments.first == 'discover');
  if (fullScreen) {
    context.push(route);
  } else {
    context.go(route);
  }
}
