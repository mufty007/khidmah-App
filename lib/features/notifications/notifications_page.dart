import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/router/notification_links.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/notification_grouping.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/features/notifications/widgets/notification_detail_sheet.dart';
import 'package:khidmah/features/notifications/widgets/notification_row.dart';
import 'package:khidmah/features/notifications/widgets/notifications_filter_chips.dart';
import 'package:khidmah/features/profile/widgets/profile_settings_sheet.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';
import 'package:khidmah/features/shared/widgets/khidmah_page_scaffold.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  InboxCategoryFilter _filter = InboxCategoryFilter.all;

  List<AppNotification> _applyFilter(List<AppNotification> list) {
    if (_filter == InboxCategoryFilter.all) return list;
    return list
        .where((n) => inboxCategoryForNotification(n) == _filter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final notifs = ref.watch(notificationsProvider);
    final profile = ref.watch(profileDataProvider);

    return notifs.when(
      loading: () => const KhidmahPageScaffold(
        title: 'Notifications',
        body: Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
      ),
      error: (e, _) => KhidmahPageScaffold(
        title: 'Notifications',
        body: Center(child: Text('Error: $e')),
      ),
      data: (list) {
        final filtered = _applyFilter(list);
        final unread = list.where((n) => !n.isRead).length;
        final sections = groupNotificationsByDate(filtered);

        return KhidmahPageScaffold(
          title: 'Notifications',
          trailing: TextButton(
            onPressed: profile.hasValue
                ? () => showNotificationPrefsSheet(
                      context,
                      ref,
                      data: profile.requireValue,
                    )
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Settings',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: KhidmahColors.discoverNavy,
                ),
              ],
            ),
          ),
          headerFooter: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NotificationsFilterChips(
                selected: _filter,
                onSelected: (f) => setState(() => _filter = f),
              ),
              if (unread > 0) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      await ref
                          .read(notificationsRepositoryProvider)
                          .markAllRead();
                      ref.invalidate(notificationsProvider);
                    },
                    child: Text(
                      'Mark all read',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: KhidmahColors.discoverNavy,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          body: RefreshIndicator(
            color: KhidmahColors.primary,
            onRefresh: () async => ref.invalidate(notificationsProvider),
            child: filtered.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: const [
                      KhidmahEmptyState(
                        icon: Icons.notifications_outlined,
                        title: 'No notifications',
                        subtitle: 'You are all caught up.',
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: [
                      for (final section in sections) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 8),
                          child: Text(
                            section.label,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              color: KhidmahColors.muted,
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: KhidmahColors.cardBorder),
                          ),
                          child: Column(
                            children: List.generate(section.items.length, (i) {
                              final n = section.items[i];
                              return NotificationRow(
                                notification: n,
                                showDivider: i < section.items.length - 1,
                                onTap: () => showNotificationDetailSheet(
                                  context,
                                  ref,
                                  n,
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }
}
