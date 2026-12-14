import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/providers/app_providers.dart';
import 'package:khidmah/core/providers/feature_providers.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/messages/widgets/emoji_panel.dart';
import 'package:khidmah/data/repositories/messages_repository.dart';
import 'package:khidmah/features/messages/widgets/message_bubble.dart';
import 'package:khidmah/features/messages/widgets/reaction_menu.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, StorageException;

/// Full-screen conversation (1:1 or team), pushed over the inbox.
class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  List<ChatMessage> _messages = [];
  List<MessageReaction> _reactions = [];
  ConversationDetail? _detail;
  bool _loading = true;
  bool _failed = false;
  bool _sending = false;
  bool _uploading = false;
  bool _emojiOpen = false;

  /// Kept from initState: `ref` can't be used in dispose().
  late final MessagesRepository _repo = ref.read(messagesRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _load();
    _repo.subscribeThread(widget.conversationId, _load);
    _repo.subscribeReactions(widget.conversationId, _loadReactions);
    _focus.addListener(() {
      if (_focus.hasFocus && _emojiOpen) setState(() => _emojiOpen = false);
    });
    _ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _repo.unsubscribeThread();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final repo = _repo;
    final notifications = ref.read(notificationsRepositoryProvider);
    try {
      final msgs = await repo.fetchMessages(widget.conversationId);
      final reactions = await repo.fetchReactions(widget.conversationId);
      final detail =
          _detail ?? await repo.fetchConversationDetail(widget.conversationId);
      await notifications.markMessageNotificationsRead();
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _reactions = reactions;
        _detail = detail;
        _loading = false;
        _failed = false;
      });
      ref.invalidate(conversationsProvider);
      ref.invalidate(notificationsProvider);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = _messages.isEmpty;
        });
      }
    }
  }

  Future<void> _loadReactions() async {
    if (!mounted) return;
    try {
      final reactions = await _repo.fetchReactions(widget.conversationId);
      if (mounted) setState(() => _reactions = reactions);
    } catch (_) {
      // Realtime nudge only; the next full load catches up.
    }
  }

  /// Sets my reaction to [emoji], or removes it if it's already my reaction.
  /// Updates the screen right away and rolls back if the server refuses.
  Future<void> _toggleReaction(ChatMessage m, String emoji) async {
    final me = ref.read(supabaseClientProvider).auth.currentUser?.id;
    if (me == null) return;
    final before = _reactions;
    final mine = before
        .where((r) => r.messageId == m.id && r.userId == me)
        .firstOrNull;
    final removing = mine?.emoji == emoji;
    setState(() {
      _reactions = [
        for (final r in before)
          if (!(r.messageId == m.id && r.userId == me)) r,
        if (!removing)
          MessageReaction(messageId: m.id, userId: me, emoji: emoji),
      ];
    });
    HapticFeedback.selectionClick();

    final repo = _repo;
    try {
      if (removing) {
        await repo.removeReaction(m.id);
      } else {
        await repo.setReaction(messageId: m.id, emoji: emoji);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _reactions = before);
      final missing =
          e is PostgrestException &&
          (e.code == '42P01' ||
              e.code == 'PGRST205' ||
              e.message.contains('message_reactions'));
      nfToast(
        context,
        missing
            ? 'Reactions aren’t switched on yet.'
            : 'Couldn’t add your reaction. Try again.',
        error: true,
      );
    }
  }

  Future<void> _openReactionMenu(ChatMessage m, Rect anchor, bool isMe) async {
    _focus.unfocus();
    if (_emojiOpen) setState(() => _emojiOpen = false);
    final me = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final text = MessagesRepository.imageUrlIn(m.content) == null
        ? m.content
        : MessagesRepository.captionOf(m.content);
    final choice = await showReactionMenu(
      context,
      anchor: anchor,
      alignRight: isMe,
      selected: _reactions
          .where((r) => r.messageId == m.id && r.userId == me)
          .firstOrNull
          ?.emoji,
      canCopy: text.trim().isNotEmpty,
    );
    if (choice == null || !mounted) return;
    if (choice.copy) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) nfToast(context, 'Copied');
      return;
    }
    if (choice.emoji != null) await _toggleReaction(m, choice.emoji!);
  }

  void _showReactors(ChatMessage m) {
    final me = ref.read(supabaseClientProvider).auth.currentUser?.id;
    final names = <String, String>{
      for (final msg in _messages) msg.senderId: msg.senderName,
      for (final p
          in _detail?.participants ?? const <ConversationParticipant>[])
        p.userId: p.fullName,
    };
    final list = _reactions.where((r) => r.messageId == m.id).toList()
      ..sort(
        (a, b) => (a.userId == me ? 0 : 1).compareTo(b.userId == me ? 0 : 1),
      );
    if (list.isEmpty) return;

    showNfSheet<void>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Reactions',
        subtitle: list.length == 1 ? '1 person' : '${list.length} people',
        children: [
          NfListCard(
            children: [
              for (final r in list)
                NfRow(
                  leading: NfAvatar(
                    name: r.userId == me
                        ? 'You'
                        : (names[r.userId] ?? 'Member'),
                    size: 40,
                  ),
                  title: r.userId == me ? 'You' : (names[r.userId] ?? 'Member'),
                  subtitle: r.userId == me ? 'Tap to remove' : null,
                  trailing: Text(r.emoji, style: const TextStyle(fontSize: 24)),
                  onTap: r.userId == me
                      ? () {
                          Navigator.of(ctx).pop();
                          _toggleReaction(m, r.emoji);
                        }
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _repo.sendMessage(
        conversationId: widget.conversationId,
        content: text,
      );
      if (!mounted) return;
      _ctrl.clear();
      await _load();
    } catch (_) {
      if (mounted) {
        nfToast(
          context,
          'Message not sent. Check your connection.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attach() async {
    _focus.unfocus();
    final source = await showNfSheet<ImageSource>(
      context,
      builder: (ctx) => NfSheetBody(
        title: 'Share a photo',
        children: [
          NfListCard(
            children: [
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.photo_library_outlined,
                  tone: KhidmahTone.violet,
                ),
                title: 'Photo library',
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              NfRow(
                leading: const NfIconTile(
                  icon: Icons.photo_camera_outlined,
                  tone: KhidmahTone.amber,
                ),
                title: 'Take a photo',
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        ],
      ),
    );
    if (source == null) return;

    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 82,
      );
    } catch (_) {
      if (mounted) nfToast(context, 'Couldn’t open your photos.', error: true);
      return;
    }
    if (file == null) return;

    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final ext = name.endsWith('.png') ? 'png' : 'jpg';
      final repo = _repo;
      final url = await repo.uploadChatImage(
        conversationId: widget.conversationId,
        bytes: bytes,
        extension: ext,
      );
      final caption = _ctrl.text.trim();
      await repo.sendMessage(
        conversationId: widget.conversationId,
        content: caption.isEmpty ? url : '$caption\n$url',
      );
      _ctrl.clear();
      await _load();
    } on StorageException catch (e) {
      if (!mounted) return;
      final missing = e.message.toLowerCase().contains('bucket');
      nfToast(
        context,
        missing
            ? 'Photo sharing isn’t switched on for your organization yet.'
            : 'Photo didn’t upload: ${e.message}',
        error: true,
      );
    } catch (_) {
      if (mounted) {
        nfToast(context, 'Photo didn’t send. Try again.', error: true);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _toggleEmoji() {
    if (_emojiOpen) {
      setState(() => _emojiOpen = false);
      _focus.requestFocus();
    } else {
      _focus.unfocus();
      setState(() => _emojiOpen = true);
    }
  }

  void _insertEmoji(String e) {
    final sel = _ctrl.selection;
    final text = _ctrl.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    _ctrl.value = TextEditingValue(
      text: text.replaceRange(start, end, e),
      selection: TextSelection.collapsed(offset: start + e.length),
    );
  }

  List<Widget> _items(String? userId) {
    final out = <Widget>[];
    final reactionsByMessage = <String, List<MessageReaction>>{};
    for (final r in _reactions) {
      reactionsByMessage.putIfAbsent(r.messageId, () => []).add(r);
    }
    DateTime? lastDay;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final m in _messages) {
      final t = m.createdAt.toLocal();
      final day = DateTime(t.year, t.month, t.day);
      if (lastDay == null || day != lastDay) {
        final label = day == today
            ? 'TODAY'
            : day == today.subtract(const Duration(days: 1))
            ? 'YESTERDAY'
            : DateFormat('EEE, MMM d').format(t).toUpperCase();
        out.add(ChatDayDivider(label: label));
        lastDay = day;
      }
      final isMe = m.senderId == userId;
      out.add(
        MessageBubble(
          message: m,
          isMe: isMe,
          showSenderName: _detail?.isGroup ?? false,
          reactions: reactionsByMessage[m.id] ?? const [],
          myUserId: userId,
          onLongPress: (rect) => _openReactionMenu(m, rect, isMe),
          onReactionTap: (e) => _toggleReaction(m, e),
          onShowReactors: () => _showReactors(m),
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(supabaseClientProvider).auth.currentUser?.id;
    final detail = _detail;
    final items = _items(userId);

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      appBar: NfAppBar(titleWidget: _HeaderTitle(detail: detail)),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const NfLoading()
                : _failed
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: NfError(
                        onRetry: () {
                          setState(() => _loading = true);
                          _load();
                        },
                      ),
                    ),
                  )
                : items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: NfEmpty(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'Say salaam',
                        message: 'Send the first message in this conversation.',
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () {
                      _focus.unfocus();
                      if (_emojiOpen) setState(() => _emojiOpen = false);
                    },
                    child: ListView(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                      children: [
                        if (_uploading)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: NfTag(
                                label: 'Sending photo…',
                                tone: KhidmahTone.violet,
                              ),
                            ),
                          ),
                        ...items.reversed,
                      ],
                    ),
                  ),
          ),
          _Composer(
            controller: _ctrl,
            focus: _focus,
            sending: _sending || _uploading,
            emojiOpen: _emojiOpen,
            onAttach: _attach,
            onEmoji: _toggleEmoji,
            onSend: _send,
          ),
          if (_emojiOpen) EmojiPanel(onPick: _insertEmoji),
          if (_emojiOpen)
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }
}

class _HeaderTitle extends StatelessWidget {
  const _HeaderTitle({required this.detail});
  final ConversationDetail? detail;

  @override
  Widget build(BuildContext context) {
    final d = detail;
    if (d == null) {
      return Text('Conversation', style: NfType.title(size: 16.5));
    }
    final other = d.otherParticipant;
    final title = d.isGroup
        ? (d.subject?.isNotEmpty ?? false ? d.subject! : 'Team chat')
        : (other?.fullName ?? 'Conversation');
    final sub = d.isGroup ? '${d.memberCount} members' : (other?.role ?? '');

    return Row(
      children: [
        if (d.isGroup)
          NfAvatarStack(
            names: [for (final p in d.participants) p.fullName],
            size: 32,
          )
        else
          NfAvatar(name: title, imageUrl: other?.avatarUrl, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NfType.title(size: 16.5),
              ),
              if (sub.isNotEmpty)
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NfType.meta(
                    size: 12.5,
                    color: KhidmahColors.green,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focus,
    required this.sending,
    required this.emojiOpen,
    required this.onAttach,
    required this.onEmoji,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool sending;
  final bool emojiOpen;
  final VoidCallback onAttach;
  final VoidCallback onEmoji;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final bottom = emojiOpen ? 0.0 : MediaQuery.paddingOf(context).bottom;
    final canSend = controller.text.trim().isNotEmpty && !sending;

    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KhidmahColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _RoundButton(
            icon: Icons.add_photo_alternate_outlined,
            tooltip: 'Share a photo',
            bg: KhidmahColors.violetSoft,
            fg: KhidmahColors.violet,
            onTap: sending ? null : onAttach,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              decoration: BoxDecoration(
                color: KhidmahColors.page,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: KhidmahColors.line, width: 1.5),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focus,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      style: NfType.body(size: 15),
                      decoration: InputDecoration(
                        hintText: 'Message…',
                        hintStyle: NfType.body(
                          size: 15,
                          color: KhidmahColors.placeholder,
                        ),
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.fromLTRB(
                          16,
                          12,
                          4,
                          12,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: emojiOpen ? 'Keyboard' : 'Emoji',
                    onPressed: onEmoji,
                    icon: Icon(
                      emojiOpen
                          ? Icons.keyboard_alt_outlined
                          : Icons.emoji_emotions_outlined,
                      color: KhidmahColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          _RoundButton(
            icon: Icons.send_rounded,
            tooltip: 'Send',
            bg: canSend ? KhidmahColors.amber : KhidmahColors.line,
            fg: canSend ? KhidmahColors.onAmber : KhidmahColors.inkMuted,
            onTap: canSend ? onSend : null,
            busy: sending,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.bg,
    required this.fg,
    required this.onTap,
    this.busy = false,
  });
  final IconData icon;
  final String tooltip;
  final Color bg;
  final Color fg;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: busy
                ? Padding(
                    padding: const EdgeInsets.all(13),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: fg,
                    ),
                  )
                : Icon(icon, size: 21, color: fg),
          ),
        ),
      ),
    );
  }
}
