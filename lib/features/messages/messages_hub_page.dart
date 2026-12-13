import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/data/repositories/messages_repository.dart';
import 'package:khidmah/data/repositories/notifications_repository.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Inbox tab: new message / group actions, search, filter chips, the
/// "Shift updates" card into notifications, and the conversation list.
class MessagesHubPage extends ConsumerStatefulWidget {
  const MessagesHubPage({super.key});

  @override
  ConsumerState<MessagesHubPage> createState() => _MessagesHubPageState();
}

enum _InboxFilter { all, unread, teams, direct }

class _MessagesHubPageState extends ConsumerState<MessagesHubPage> {
  final _search = TextEditingController();
  _InboxFilter _filter = _InboxFilter.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.invalidate(conversationsProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(String id) => context.push('/messages/chat/$id');

  Future<List<MessageableUser>?> _people() async {
    try {
      final users = await ref.read(messageableUsersProvider.future);
      if (users.isEmpty && mounted) {
        nfToast(context, 'No coordinators yet — join an organization first.');
        return null;
      }
      return users;
    } catch (_) {
      if (mounted) {
        nfToast(context, 'Couldn’t load people. Try again.', error: true);
      }
      return null;
    }
  }

  Future<void> _newMessage() async {
    final users = await _people();
    if (users == null || !mounted) return;
    final picked = await showNfSheet<MessageableUser>(
      context,
      builder: (ctx) => _PeoplePicker(users: users),
    );
    if (picked == null) return;
    try {
      final id = await ref
          .read(messagesRepositoryProvider)
          .createDirectConversation(picked.userId);
      ref.invalidate(conversationsProvider);
      _open(id);
    } catch (_) {
      if (mounted) {
        nfToast(context, 'Couldn’t start that conversation.', error: true);
      }
    }
  }

  Future<void> _newGroup() async {
    final users = await _people();
    if (users == null || !mounted) return;
    final result = await showNfSheet<(String, List<String>)>(
      context,
      builder: (ctx) => _GroupBuilder(users: users),
    );
    if (result == null) return;
    try {
      final id = await ref
          .read(messagesRepositoryProvider)
          .createGroupConversation(
            participantUserIds: result.$2,
            subject: result.$1,
          );
      ref.invalidate(conversationsProvider);
      _open(id);
    } catch (_) {
      if (mounted) nfToast(context, 'Couldn’t create the group.', error: true);
    }
  }

  List<ConversationSummary> _filtered(List<ConversationSummary> all) {
    final q = _search.text.trim().toLowerCase();
    return all.where((c) {
      final matchesFilter = switch (_filter) {
        _InboxFilter.all => true,
        _InboxFilter.unread => c.unreadCount > 0,
        _InboxFilter.teams => c.isGroup,
        _InboxFilter.direct => !c.isGroup,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return c.displayTitle.toLowerCase().contains(q) ||
          (c.lastMessage ?? '').toLowerCase().contains(q) ||
          c.participantNames.any((n) => n.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final convos = ref.watch(conversationsProvider);
    final unreadMsgs = ref.watch(messagesUnreadProvider);
    final updates = ref.watch(nonMessageNotificationsUnreadProvider);
    final latest = ref
        .watch(notificationsProvider)
        .valueOrNull
        ?.where((n) => !NotificationsRepository.isMessageNotification(n));
    final latestUpdate = latest == null || latest.isEmpty ? null : latest.first;

    return NfPage(
      title: 'Inbox',
      inShell: true,
      onRefresh: () async {
        ref.invalidate(conversationsProvider);
        ref.invalidate(notificationsProvider);
        await ref.read(conversationsProvider.future);
      },
      children: [
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: NfButton(
                label: 'New message',
                icon: Icons.edit_outlined,
                style: NfButtonStyle.night,
                height: 46,
                fontSize: 14.5,
                onPressed: _newMessage,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: NfButton(
                label: 'New group',
                icon: Icons.group_add_outlined,
                style: NfButtonStyle.outline,
                height: 46,
                fontSize: 14.5,
                onPressed: _newGroup,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        NfSearchField(
          controller: _search,
          hint: 'Search people, teams and messages',
          height: 50,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        NfFullBleed(
          child: NfChipBar(
            labels: [
              'All',
              unreadMsgs > 0 ? 'Unread · $unreadMsgs' : 'Unread',
              'Teams',
              'Coordinators',
            ],
            selected: _filter.index,
            onSelected: (i) => setState(() => _filter = _InboxFilter.values[i]),
          ),
        ),
        const SizedBox(height: 16),
        NfDarkCard(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          onTap: () => context.push('/messages/notifications'),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: KhidmahColors.amber,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shift updates',
                      style: NfType.title(color: Colors.white, size: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latestUpdate?.title ?? 'You’re all caught up',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NfType.meta(color: KhidmahColors.lavender),
                    ),
                  ],
                ),
              ),
              if (updates > 0) ...[
                const SizedBox(width: 8),
                NfCountBadge(count: updates),
              ],
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: KhidmahColors.lavender,
              ),
            ],
          ),
        ),
        const NfSectionHeader(
          title: 'Messages',
          padding: EdgeInsets.only(top: 22, bottom: 12),
        ),
        convos.when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: 40),
            child: NfLoading(),
          ),
          error: (_, _) =>
              NfError(onRetry: () => ref.invalidate(conversationsProvider)),
          data: (all) {
            final list = _filtered(all);
            if (list.isEmpty) {
              return NfCard(
                child: NfEmpty(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: all.isEmpty
                      ? 'No conversations yet'
                      : 'Nothing matches',
                  message: all.isEmpty
                      ? 'Message a coordinator or start a team group.'
                      : 'Try another search or filter.',
                  actionLabel: all.isEmpty ? 'New message' : null,
                  onAction: all.isEmpty ? _newMessage : null,
                ),
              );
            }
            return NfListCard(
              children: [
                for (final c in list)
                  _ConversationRow(convo: c, onTap: () => _open(c.id)),
              ],
            );
          },
        ),
      ],
    );
  }
}

String _when(DateTime t) {
  final local = t.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  if (day == today) return DateFormat('h:mm a').format(local);
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  if (today.difference(day).inDays < 7) return DateFormat('EEE').format(local);
  if (local.year == now.year) return DateFormat('MMM d').format(local);
  return DateFormat('MMM d, y').format(local);
}

class _ConversationRow extends StatelessWidget {
  const _ConversationRow({required this.convo, required this.onTap});
  final ConversationSummary convo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = convo;
    final unread = c.unreadCount > 0;
    final preview = MessagesRepository.previewOf(c.lastMessage);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 48,
              child: c.isGroup
                  ? Stack(
                      children: [
                        for (
                          var i = 0;
                          i < c.participantNames.take(2).length;
                          i++
                        )
                          Positioned(
                            left: i * 16.0,
                            top: i * 16.0,
                            child: NfAvatar(
                              name: c.participantNames[i],
                              size: 32,
                              ring: Colors.white,
                            ),
                          ),
                        if (c.participantNames.isEmpty)
                          NfAvatar(name: c.displayTitle, size: 48),
                      ],
                    )
                  : NfAvatar(name: c.displayTitle, size: 48),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          c.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NfType.title(size: 15).copyWith(
                            fontWeight: unread
                                ? FontWeight.w800
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!c.isGroup && c.otherParticipantRole.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          c.otherParticipantRole,
                          style: NfType.meta(
                            size: 11.5,
                            color: KhidmahColors.violet,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preview.isEmpty ? 'No messages yet' : preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        NfType.meta(
                          color: unread
                              ? KhidmahColors.ink
                              : KhidmahColors.inkMuted,
                        ).copyWith(
                          fontWeight: unread
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _when(c.updatedAt),
                  style: NfType.meta(
                    size: 12,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                if (unread)
                  NfCountBadge(count: c.unreadCount)
                else
                  const SizedBox(height: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PeoplePicker extends StatefulWidget {
  const _PeoplePicker({required this.users});
  final List<MessageableUser> users;

  @override
  State<_PeoplePicker> createState() => _PeoplePickerState();
}

class _PeoplePickerState extends State<_PeoplePicker> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final list = widget.users
        .where((u) => q.isEmpty || u.fullName.toLowerCase().contains(q))
        .toList();
    return NfSheetBody(
      title: 'New message',
      subtitle: 'Choose a coordinator from your organizations',
      children: [
        NfSearchField(
          controller: _q,
          hint: 'Search by name',
          height: 48,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Text('No one matches “${_q.text}”.', style: NfType.meta(size: 14))
        else
          NfListCard(
            children: [
              for (final u in list)
                NfRow(
                  leading: NfAvatar(name: u.fullName, size: 40),
                  title: u.fullName,
                  subtitle: u.email,
                  onTap: () => Navigator.of(context).pop(u),
                ),
            ],
          ),
      ],
    );
  }
}

class _GroupBuilder extends StatefulWidget {
  const _GroupBuilder({required this.users});
  final List<MessageableUser> users;

  @override
  State<_GroupBuilder> createState() => _GroupBuilderState();
}

class _GroupBuilderState extends State<_GroupBuilder> {
  final _name = TextEditingController();
  final _selected = <String>{};

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().isNotEmpty && _selected.isNotEmpty;
    return NfSheetBody(
      title: 'New group',
      subtitle: 'Name your team chat and add people',
      footer: NfButton(
        label: _selected.isEmpty
            ? 'Create group'
            : 'Create group · ${_selected.length + 1} people',
        style: NfButtonStyle.night,
        onPressed: ready
            ? () => Navigator.of(
                context,
              ).pop((_name.text.trim(), _selected.toList()))
            : null,
      ),
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Group name, e.g. Sunday kitchen team',
            prefixIcon: Icon(Icons.groups_2_outlined),
          ),
        ),
        const SizedBox(height: 16),
        Text('ADD PEOPLE', style: NfType.overline()),
        const SizedBox(height: 8),
        NfListCard(
          children: [
            for (final u in widget.users)
              NfRow(
                leading: NfAvatar(name: u.fullName, size: 40),
                title: u.fullName,
                subtitle: u.email,
                chevron: false,
                trailing: Icon(
                  _selected.contains(u.userId)
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: _selected.contains(u.userId)
                      ? KhidmahColors.violet
                      : KhidmahColors.line,
                ),
                onTap: () => setState(() {
                  if (!_selected.remove(u.userId)) _selected.add(u.userId);
                }),
              ),
          ],
        ),
      ],
    );
  }
}
