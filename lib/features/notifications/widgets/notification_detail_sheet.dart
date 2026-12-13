import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Marks a notification read and shows its full body, with a button into
/// the screen it refers to when there is one.
Future<void> showNotificationDetailSheet(
  BuildContext context,
  WidgetRef ref,
  AppNotification notification,
) async {
  if (!notification.isRead) {
    await ref.read(notificationsRepositoryProvider).markRead(notification.id);
    ref.invalidate(notificationsProvider);
  }
  if (!context.mounted) return;

  final route = volunteerRouteFromNotificationLink(notification.link);
  final isHtml = notification.message.contains('<');
  final body = NfType.body(size: 15);

  final open = await showNfSheet<bool>(
    context,
    builder: (ctx) => NfSheetBody(
      title: notification.title,
      subtitle: DateFormat(
        'EEE, MMM d · h:mm a',
      ).format(notification.createdAt.toLocal()),
      footer: route == null
          ? NfButton(
              label: 'Close',
              style: NfButtonStyle.outline,
              onPressed: () => Navigator.of(ctx).pop(false),
            )
          : NfButton(
              label: 'Open',
              icon: Icons.arrow_forward_rounded,
              style: NfButtonStyle.night,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
      children: [
        if (isHtml)
          HtmlWidget(notification.message, textStyle: body)
        else
          Text(formatNotificationMessage(notification.message), style: body),
      ],
    ),
  );

  if (open == true && route != null && context.mounted) {
    openVolunteerRoute(context, route);
  }
}
