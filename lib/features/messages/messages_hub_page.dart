import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/messages/widgets/chat_date_divider.dart';
import 'package:khidmah/features/messages/widgets/chat_header.dart';
import 'package:khidmah/features/messages/widgets/chat_input_bar.dart';
import 'package:khidmah/features/messages/widgets/conversation_list_row.dart';
import 'package:khidmah/features/messages/widgets/message_bubble.dart';
import 'package:khidmah/features/messages/widgets/pinned_message_banner.dart';
import 'package:khidmah/features/shared/widgets/khidmah_empty_state.dart';
import 'package:khidmah/features/shared/widgets/khidmah_page_scaffold.dart';

class MessagesHubPage extends ConsumerStatefulWidget {
  const MessagesHubPage({super.key});

  @override
  ConsumerState<MessagesHubPage> createState() => _MessagesHubPageState();
}

class _MessagesHubPageState extends ConsumerState<MessagesHubPage> {
  String? _openConversationId;

  @override
  Widget build(BuildContext context) {
    if (_openConversationId != null) {
      return ConversationThread(
        conversationId: _openConversationId!,
        onBack: () => setState(() => _openConversationId = null),
      );
    }

    return MessagesList(onOpen: (id) => setState(() => _openConversationId = id));
  }
}

class MessagesList extends ConsumerStatefulWidget {
  const MessagesList({super.key, required this.onOpen});

  final ValueChanged<String> onOpen;

  @override
  ConsumerState<MessagesList> createState() => _MessagesListState();
}

class _MessagesListState extends ConsumerState<MessagesList> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.invalidate(conversationsProvider));
  }

  Future<void> _startGroupConversation(BuildContext context) async {
    final users = await ref.read(messageableUsersProvider.future);
    if (!context.mounted) return;
    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No coordinators available for a group.')),
      );
      return;
    }

    final subjectCtrl = TextEditingController();
    final selected = <String>{};

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'New group',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  hintText: 'e.g. Sunday team chat',
                ),
                onChanged: (_) => setModal(() {}),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: users.length,
                  itemBuilder: (_, i) {
                    final u = users[i];
                    final on = selected.contains(u.userId);
                    return CheckboxListTile(
                      value: on,
                      title: Text(u.fullName),
                      subtitle: u.email != null ? Text(u.email!) : null,
                      onChanged: (v) {
                        setModal(() {
                          if (v == true) {
                            selected.add(u.userId);
                          } else {
                            selected.remove(u.userId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: subjectCtrl.text.trim().isEmpty || selected.isEmpty
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: const Text('Create group'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    try {
      final id = await ref.read(messagesRepositoryProvider).createGroupConversation(
            participantUserIds: selected.toList(),
            subject: subjectCtrl.text.trim(),
          );
      ref.invalidate(conversationsProvider);
      widget.onOpen(id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create group: $e')),
        );
      }
    }
  }

  Future<void> _startConversation(BuildContext context) async {
    final users = await ref.read(messageableUsersProvider.future);
    if (!context.mounted) return;

    if (users.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No coordinators found. Join an organization first.',
          ),
        ),
      );
      return;
    }

    final picked = await showModalBottomSheet<MessageableUser>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'New message',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: users.length,
                itemBuilder: (_, i) {
                  final u = users[i];
                  return ListTile(
                    title: Text(u.fullName),
                    subtitle: u.email != null ? Text(u.email!) : null,
                    onTap: () => Navigator.pop(ctx, u),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (picked == null) return;

    try {
      final id = await ref
          .read(messagesRepositoryProvider)
          .createDirectConversation(picked.userId);
      ref.invalidate(conversationsProvider);
      widget.onOpen(id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start conversation: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final convos = ref.watch(conversationsProvider);

    return convos.when(
      loading: () => const KhidmahPageScaffold(
        title: 'Messages',
        body: Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
      ),
      error: (e, _) => KhidmahPageScaffold(
        title: 'Messages',
        body: Center(child: Text('$e')),
      ),
      data: (list) {
        var filtered = list;
        if (_search.isNotEmpty) {
          final q = _search.toLowerCase();
          filtered = list.where((c) {
            return c.displayTitle.toLowerCase().contains(q) ||
                (c.lastMessage ?? '').toLowerCase().contains(q);
          }).toList();
        }

        return KhidmahPageScaffold(
          title: 'Messages',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: () => _startGroupConversation(context),
                icon: const Icon(Icons.groups_outlined, size: 18),
                label: const Text('Group'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _startConversation(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Message'),
                style: FilledButton.styleFrom(
                  backgroundColor: KhidmahColors.discoverNavy,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Search conversations...',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const KhidmahEmptyState(
                        icon: Icons.chat_bubble_outline,
                        title: 'No messages yet',
                        subtitle:
                            'Message a coordinator from your organization.',
                      )
                    : RefreshIndicator(
                        onRefresh: () async =>
                            ref.invalidate(conversationsProvider),
                        child: Container(
                          margin: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border:
                                Border.all(color: KhidmahColors.cardBorder),
                          ),
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              indent: 68,
                            ),
                            itemBuilder: (_, i) => ConversationListRow(
                              conversation: filtered[i],
                              onTap: () => widget.onOpen(filtered[i].id),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ConversationThread extends ConsumerStatefulWidget {
  const ConversationThread({
    super.key,
    required this.conversationId,
    required this.onBack,
  });

  final String conversationId;
  final VoidCallback onBack;

  @override
  ConsumerState<ConversationThread> createState() =>
      _ConversationThreadState();
}

class _ConversationThreadState extends ConsumerState<ConversationThread> {
  final _ctrl = TextEditingController();
  List<ChatMessage> _messages = [];
  ConversationDetail? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    ref.read(messagesRepositoryProvider).subscribeThread(
          widget.conversationId,
          _load,
        );
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = _messages.isEmpty);
    final repo = ref.read(messagesRepositoryProvider);
    final msgs = await repo.fetchMessages(widget.conversationId);
    final detail = await repo.fetchConversationDetail(widget.conversationId);
    await ref
        .read(notificationsRepositoryProvider)
        .markMessageNotificationsRead();
    if (mounted) {
      setState(() {
        _messages = msgs;
        _detail = detail;
        _loading = false;
      });
      ref.invalidate(conversationsProvider);
      ref.invalidate(notificationsProvider);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Widget> _buildMessageList(String? userId) {
    final widgets = <Widget>[];
    DateTime? lastDay;
    var showedToday = false;

    for (final m in _messages) {
      final day = DateTime(m.createdAt.year, m.createdAt.month, m.createdAt.day);
      if (lastDay == null || day != lastDay) {
        final label = DateFormat('EEE, MMM d').format(m.createdAt);
        final isToday = day == DateTime.now();
        if (isToday && !showedToday) {
          widgets.add(const ChatDateDivider(label: 'TODAY'));
          showedToday = true;
        } else if (!isToday) {
          widgets.add(ChatDateDivider(label: label.toUpperCase()));
        }
        lastDay = day;
      }

      widgets.add(
        MessageBubble(
          message: m,
          isMe: m.senderId == userId,
          showSenderName: _detail?.isGroup ?? false,
        ),
      );
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(supabaseClientProvider).auth.currentUser?.id;
    final detail = _detail;

    if (detail == null && _loading) {
      return const ColoredBox(
        color: KhidmahColors.discoverBackground,
        child: Center(
          child: CircularProgressIndicator(color: KhidmahColors.primary),
        ),
      );
    }

    return ColoredBox(
      color: KhidmahColors.discoverBackground,
      child: Column(
        children: [
          if (detail != null)
            ChatHeader(detail: detail, onBack: widget.onBack)
          else
            AppBar(
              leading: IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: widget.onBack,
              ),
              title: const Text('Messages'),
            ),
          if (detail != null &&
              detail.isGroup &&
              detail.subject != null &&
              detail.subject!.isNotEmpty)
            PinnedMessageBanner(
              text: 'Pinned • ${detail.subject}',
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: KhidmahColors.primary,
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: _buildMessageList(userId),
                  ),
          ),
          ChatInputBar(
            controller: _ctrl,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    await ref.read(messagesRepositoryProvider).sendMessage(
          conversationId: widget.conversationId,
          content: text,
        );
    await _load();
  }
}
