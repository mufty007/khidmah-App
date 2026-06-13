import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Opens a drawer-style sheet with the full notification body.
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

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      builder: (_, scrollController) {
        final plainBody = formatNotificationMessage(notification.message);
        final isHtml = notification.message.contains('<');

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor:
                        KhidmahColors.primary.withValues(alpha: 0.12),
                    child: Icon(
                      notificationIconForType(notification.type),
                      color: KhidmahColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.title,
                          style: KhidmahTypography.title(),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('MMM d, y · h:mm a').format(notification.createdAt)} · ${timeago.format(notification.createdAt, locale: 'en_short')}',
                          style: KhidmahTypography.label(),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: isHtml
                    ? HtmlWidget(
                        notification.message,
                        textStyle: KhidmahTypography.body(),
                      )
                    : Text(
                        plainBody,
                        style: KhidmahTypography.body(),
                      ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
