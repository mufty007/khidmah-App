import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Upcoming community events from the volunteer's organizations.
class EventsPage extends ConsumerWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);

    return NfPage(
      backLabel: 'Schedule',
      title: 'Community events',
      subtitle: 'Gatherings from the organizations you serve with',
      onRefresh: () async => ref.invalidate(eventsProvider),
      children: events.when(
        loading: () => const [NfLoading()],
        error: (e, _) => [
          NfEmpty(
            icon: Icons.cloud_off_rounded,
            title: 'Couldn’t load events',
            message: 'Pull down to try again.',
            actionLabel: 'Try again',
            onAction: () => ref.invalidate(eventsProvider),
          ),
        ],
        data: (list) {
          if (list.isEmpty) {
            return const [
              SizedBox(height: 24),
              NfEmpty(
                icon: Icons.celebration_outlined,
                title: 'No upcoming events',
                message: 'Events from your organizations will appear here.',
              ),
            ];
          }
          return [
            const SizedBox(height: 16),
            NfListCard(children: [for (final e in list) _EventRow(event: e)]),
          ];
        },
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});
  final Map<String, dynamic> event;

  DateTime? _date(String key) {
    final raw = event[key];
    return raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
  }

  @override
  Widget build(BuildContext context) {
    final title = (event['title'] ?? event['name'] ?? 'Event') as String;
    final start = _date('start_time') ?? DateTime.now();
    final end = _date('end_time');
    final place = (event['location'] ?? event['venue']) as String?;
    final time = end == null
        ? DateFormat('h:mm a').format(start)
        : '${DateFormat('h:mm a').format(start)} – '
              '${DateFormat('h:mm a').format(end)}';

    return InkWell(
      onTap: () => _open(context, title, start, time, place),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
        child: Row(
          children: [
            NfDateBlock(date: start),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.title(size: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place == null || place.isEmpty ? time : '$time · $place',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.meta(size: 12.5),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: KhidmahColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }

  void _open(
    BuildContext context,
    String title,
    DateTime start,
    String time,
    String? place,
  ) {
    final description = event['description'] as String?;
    showNfSheet<void>(
      context,
      builder: (ctx) => NfSheetBody(
        title: title,
        subtitle: '${DateFormat('EEEE, d MMMM').format(start)} · $time',
        footer: NfButton(
          label: 'Close',
          style: NfButtonStyle.outline,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
        children: [
          if (place != null && place.isNotEmpty) ...[
            NfListCard(
              children: [
                NfRow(
                  leading: const NfIconTile(icon: Icons.place_outlined),
                  title: place,
                  subtitle: 'Location',
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (description != null && description.trim().isNotEmpty)
            description.contains('<')
                ? HtmlWidget(description, textStyle: NfType.body())
                : Text(description, style: NfType.body())
          else
            Text(
              'Your organization hasn’t added details yet.',
              style: NfType.meta(size: 14),
            ),
        ],
      ),
    );
  }
}
