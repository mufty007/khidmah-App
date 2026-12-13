import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/notification_grouping.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/features/notifications/widgets/notification_detail_sheet.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Shift updates, points and social notifications, grouped by day.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key, this.backLabel = 'Back'});

  final String backLabel;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  InboxCategoryFilter _filter = InboxCategoryFilter.all;

  Future<void> _markAll() async {
    await ref.read(notificationsRepositoryProvider).markAllRead();
    ref.invalidate(notificationsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final notifs = ref.watch(notificationsProvider);
    final list = notifs.valueOrNull ?? const <AppNotification>[];
    final unread = list.where((n) => !n.isRead).length;
    final filtered = _filter == InboxCategoryFilter.all
        ? list
        : list
              .where((n) => inboxCategoryForNotification(n) == _filter)
              .toList();

    return NfPage(
      backLabel: widget.backLabel,
      title: 'Notifications',
      actions: [
        if (unread > 0)
          NfLink(label: 'Mark all read', chevron: false, onTap: _markAll),
      ],
      titleTrailing: NfCircleButton(
        icon: Icons.tune_rounded,
        tooltip: 'Notification settings',
        onTap: () => context.push('/profile/settings'),
      ),
      onRefresh: () async {
        ref.invalidate(notificationsProvider);
        await ref.read(notificationsProvider.future);
      },
      children: [
        const SizedBox(height: 16),
        NfFullBleed(
          child: NfChipBar(
            labels: const ['All', 'Shifts', 'Points', 'Social'],
            selected: _filter.index,
            onSelected: (i) =>
                setState(() => _filter = InboxCategoryFilter.values[i]),
          ),
        ),
        ...notifs.when(
          loading: () => [
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: NfLoading(),
            ),
          ],
          error: (_, _) => [
            const SizedBox(height: 24),
            NfError(onRetry: () => ref.invalidate(notificationsProvider)),
          ],
          data: (_) {
            if (filtered.isEmpty) {
              return [
                const SizedBox(height: 24),
                const NfCard(
                  child: NfEmpty(
                    icon: Icons.notifications_none_rounded,
                    title: 'You’re all caught up',
                    message:
                        'Shift reminders, points and kudos will show up here.',
                  ),
                ),
              ];
            }
            return [
              for (final section in groupNotificationsByDate(filtered)) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
                  child: Text(
                    section.label.toUpperCase(),
                    style: NfType.overline(),
                  ),
                ),
                NfListCard(
                  children: [
                    for (final n in section.items)
                      _NotificationTile(
                        n: n,
                        onTap: () =>
                            showNotificationDetailSheet(context, ref, n),
                      ),
                  ],
                ),
              ],
            ];
          },
        ),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.n, required this.onTap});
  final AppNotification n;
  final VoidCallback onTap;

  KhidmahTone get _tone => switch (inboxCategoryForNotification(n)) {
    InboxCategoryFilter.shifts => KhidmahTone.green,
    InboxCategoryFilter.points => KhidmahTone.amber,
    InboxCategoryFilter.social => KhidmahTone.rose,
    InboxCategoryFilter.all => KhidmahTone.violet,
  };

  @override
  Widget build(BuildContext context) {
    final local = n.createdAt.toLocal();
    final now = DateTime.now();
    final sameDay =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final time = sameDay
        ? DateFormat('h:mm a').format(local)
        : DateFormat('MMM d').format(local);
    final body = formatNotificationMessage(n.message);

    return Material(
      color: n.isRead ? Colors.white : const Color(0xFFFBFAFE),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NfIconTile(
                icon: notificationIconForType(n.type),
                tone: _tone,
                radius: 13,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: NfType.rowTitle().copyWith(
                        fontWeight: n.isRead
                            ? FontWeight.w600
                            : FontWeight.w700,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: NfType.meta(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    time,
                    style: NfType.meta(
                      size: 12,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (!n.isRead) ...[
                    const SizedBox(height: 7),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: KhidmahColors.amber,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
