import 'dart:async';
import 'dart:typed_data';

import 'package:khidmah/data/models/message_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MessagesRepository {
  MessagesRepository(this._client);

  final SupabaseClient _client;
  RealtimeChannel? _inboxChannel;
  RealtimeChannel? _threadChannel;
  RealtimeChannel? _reactionsChannel;

  void subscribeInbox(void Function() onChange) {
    _inboxChannel?.unsubscribe();
    _inboxChannel = _client
        .channel('messages-realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversations',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'conversation_participants',
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  void subscribeThread(String conversationId, void Function() onChange) {
    _threadChannel?.unsubscribe();
    _threadChannel = _client
        .channel('thread-$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe();
  }

  void unsubscribeThread() {
    if (_threadChannel != null) _client.removeChannel(_threadChannel!);
    _threadChannel = null;
    if (_reactionsChannel != null) _client.removeChannel(_reactionsChannel!);
    _reactionsChannel = null;
  }

  /// Live reaction changes for an open chat. Kept on its own channel so a
  /// database without the reactions table can't break message updates.
  void subscribeReactions(String conversationId, void Function() onChange) {
    if (_reactionsChannel != null) _client.removeChannel(_reactionsChannel!);
    _reactionsChannel = _client
        .channel('reactions-$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'message_reactions',
          callback: (payload) {
            final row = payload.newRecord.isNotEmpty
                ? payload.newRecord
                : payload.oldRecord;
            final convo = row['conversation_id'];
            if (convo == null || convo == conversationId) onChange();
          },
        )
        .subscribe();
  }

  /// Reactions in a conversation; empty if reactions aren't set up yet.
  Future<List<MessageReaction>> fetchReactions(String conversationId) async {
    try {
      final res = await _client
          .from('message_reactions')
          .select('message_id, user_id, emoji')
          .eq('conversation_id', conversationId);
      return [
        for (final r in List<Map<String, dynamic>>.from(res as List))
          MessageReaction(
            messageId: r['message_id'] as String,
            userId: r['user_id'] as String,
            emoji: r['emoji'] as String,
          ),
      ];
    } on PostgrestException {
      return const [];
    }
  }

  /// Sets (or replaces) my reaction on a message.
  Future<void> setReaction({
    required String messageId,
    required String emoji,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('message_reactions').upsert({
      'message_id': messageId,
      'user_id': user.id,
      'emoji': emoji,
    }, onConflict: 'message_id,user_id');
  }

  Future<void> removeReaction(String messageId) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('message_reactions')
        .delete()
        .eq('message_id', messageId)
        .eq('user_id', user.id);
  }

  /// Uploads a chat photo to the `chat-attachments` bucket and returns its
  /// public URL. The URL is sent as the message body; [isImageMessage]
  /// recognises it when rendering.
  Future<String> uploadChatImage({
    required String conversationId,
    required List<int> bytes,
    required String extension,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    final ext = extension.toLowerCase().replaceAll('.', '');
    final path =
        '$conversationId/${user.id}-${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage
        .from(chatImageBucket)
        .uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: FileOptions(
            contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );
    return _client.storage.from(chatImageBucket).getPublicUrl(path);
  }

  static const chatImageBucket = 'chat-attachments';

  static final _imageUrl = RegExp(
    r'https?://\S+/storage/v1/object/public/chat-attachments/\S+',
  );

  /// The photo URL inside a message body, if it carries one.
  static String? imageUrlIn(String content) =>
      _imageUrl.firstMatch(content)?.group(0);

  /// The message text without its photo URL.
  static String captionOf(String content) =>
      content.replaceAll(_imageUrl, '').trim();

  /// Short preview for the inbox list.
  static String previewOf(String? content) {
    if (content == null) return '';
    if (imageUrlIn(content) == null) return content;
    final caption = captionOf(content);
    return caption.isEmpty ? '📷 Photo' : '📷 $caption';
  }

  void dispose() {
    if (_inboxChannel != null) _client.removeChannel(_inboxChannel!);
    if (_threadChannel != null) _client.removeChannel(_threadChannel!);
  }

  Future<List<ConversationSummary>> fetchConversations() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final parts = await _client
        .from('conversation_participants')
        .select('conversation_id, last_read_at')
        .eq('user_id', user.id);

    final partList = List<Map<String, dynamic>>.from(parts as List);
    if (partList.isEmpty) return [];

    final convoIds = partList
        .map((p) => p['conversation_id'] as String)
        .toList();

    final convos = await _client
        .from('conversations')
        .select('id, subject, type, updated_at')
        .inFilter('id', convoIds)
        .order('updated_at', ascending: false);

    final summaries = <ConversationSummary>[];
    for (final c in List<Map<String, dynamic>>.from(convos as List)) {
      final id = c['id'] as String;
      final part = partList.firstWhere((p) => p['conversation_id'] == id);
      final lastRead = part['last_read_at'] != null
          ? DateTime.parse(part['last_read_at'] as String)
          : null;

      final msgs = await _client
          .from('messages')
          .select('content, created_at, sender_id')
          .eq('conversation_id', id)
          .order('created_at', ascending: false)
          .limit(1);

      final msgList = List<Map<String, dynamic>>.from(msgs as List);
      String? lastContent;
      DateTime updatedAt = DateTime.parse(c['updated_at'] as String);
      var unread = 0;

      if (msgList.isNotEmpty) {
        lastContent = msgList.first['content'] as String?;
        final lastMsg = msgList.first;
        final lastSender = lastMsg['sender_id'] as String;
        updatedAt = DateTime.parse(lastMsg['created_at'] as String);

        if (lastSender != user.id) {
          final staleThread =
              lastRead == null &&
              DateTime.now().difference(updatedAt).inDays > 7;

          if (staleThread) {
            await _client
                .from('conversation_participants')
                .update({
                  'last_read_at': DateTime.now().toUtc().toIso8601String(),
                })
                .eq('conversation_id', id)
                .eq('user_id', user.id);
          } else if (lastRead == null || updatedAt.isAfter(lastRead)) {
            final unreadMsgs = await _client
                .from('messages')
                .select('id')
                .eq('conversation_id', id)
                .gt(
                  'created_at',
                  lastRead?.toUtc().toIso8601String() ??
                      DateTime(1970).toUtc().toIso8601String(),
                )
                .neq('sender_id', user.id);
            unread = (unreadMsgs as List).length;
          }
        }
      }

      final participants = await _client
          .from('conversation_participants')
          .select('user_id')
          .eq('conversation_id', id);

      final userIds = (participants as List)
          .map((p) => p['user_id'] as String)
          .where((uid) => uid != user.id)
          .toList();

      final allParticipantIds = (participants as List)
          .map((p) => p['user_id'] as String)
          .toList();
      final memberCount = allParticipantIds.length;

      final profiles = await _fetchParticipantProfiles(userIds);
      final names = profiles.map((p) => p.fullName).toList();
      final initials = profiles.map((p) => p.initial).toList();

      summaries.add(
        ConversationSummary(
          id: id,
          subject: c['subject'] as String?,
          type: c['type'] as String? ?? 'direct',
          lastMessage: lastContent,
          updatedAt: updatedAt,
          unreadCount: unread,
          participantNames: names,
          memberCount: memberCount,
          participantInitials: initials,
          otherParticipantRole: profiles.isNotEmpty
              ? profiles.first.role
              : 'Coordinator',
        ),
      );
    }
    return summaries;
  }

  Future<List<ChatMessage>> fetchMessages(String conversationId) async {
    final user = _client.auth.currentUser;
    final res = await _client
        .from('messages')
        .select('id, sender_id, content, created_at')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    final msgs = List<Map<String, dynamic>>.from(res as List);
    final senderIds = msgs
        .map((m) => m['sender_id'] as String)
        .toSet()
        .toList();

    Map<String, String> names = {};
    if (senderIds.isNotEmpty) {
      final profilesRes = await _client.rpc(
        'get_participant_profiles',
        params: {'p_user_ids': senderIds},
      );
      for (final p in List<Map<String, dynamic>>.from(profilesRes as List)) {
        names[p['user_id'] as String] = p['full_name'] as String? ?? 'User';
      }
    }

    if (user != null) {
      await _client
          .from('conversation_participants')
          .update({'last_read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('conversation_id', conversationId)
          .eq('user_id', user.id);
    }

    return msgs
        .map(
          (m) => ChatMessage(
            id: m['id'] as String,
            senderId: m['sender_id'] as String,
            content: m['content'] as String? ?? '',
            createdAt: DateTime.parse(m['created_at'] as String),
            senderName: names[m['sender_id'] as String] ?? 'User',
          ),
        )
        .toList();
  }

  Future<ConversationDetail?> fetchConversationDetail(
    String conversationId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final convo = await _client
        .from('conversations')
        .select('id, subject, type')
        .eq('id', conversationId)
        .maybeSingle();
    if (convo == null) return null;

    final participants = await _client
        .from('conversation_participants')
        .select('user_id')
        .eq('conversation_id', conversationId);

    final allIds = (participants as List)
        .map((p) => p['user_id'] as String)
        .toList();
    final otherIds = allIds.where((id) => id != user.id).toList();
    final profiles = await _fetchParticipantProfiles(otherIds);

    return ConversationDetail(
      id: conversationId,
      type: convo['type'] as String? ?? 'direct',
      subject: convo['subject'] as String?,
      participants: profiles,
      memberCount: allIds.length,
    );
  }

  Future<List<ConversationParticipant>> _fetchParticipantProfiles(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return [];

    final profilesRes = await _client.rpc(
      'get_participant_profiles',
      params: {'p_user_ids': userIds},
    );

    return List<Map<String, dynamic>>.from(profilesRes as List)
        .map(
          (p) => ConversationParticipant(
            userId: p['user_id'] as String,
            fullName: p['full_name'] as String? ?? 'User',
            avatarUrl: p['avatar_url'] as String?,
            role: 'Coordinator',
          ),
        )
        .toList();
  }

  Future<void> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': user.id,
      'content': content,
    });

    await _client
        .from('conversations')
        .update({'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', conversationId);

    final participants = await _client
        .from('conversation_participants')
        .select('user_id')
        .eq('conversation_id', conversationId)
        .neq('user_id', user.id);

    final senderProfile = await _client
        .from('profiles')
        .select('full_name')
        .eq('user_id', user.id)
        .maybeSingle();
    final senderName = senderProfile?['full_name'] as String? ?? 'Someone';
    final photo = imageUrlIn(content) != null;
    final text = photo ? captionOf(content) : content;
    final preview = text.length > 80 ? '${text.substring(0, 80)}…' : text;
    final body = photo
        ? (preview.isEmpty ? '📷 Photo' : '📷 $preview')
        : preview;

    for (final p in List<Map<String, dynamic>>.from(participants as List)) {
      final recipientId = p['user_id'] as String;
      unawaited(
        _client.functions.invoke(
          'send-message-notification',
          body: {
            'recipientUserId': recipientId,
            'title': 'New message from $senderName',
            'body': body,
            'link': '/volunteer/messages?conversation=$conversationId',
          },
        ),
      );
    }
  }

  Future<String?> _firstVolunteerOrgId() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final profile = await _client
        .from('profiles')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();
    if (profile == null) return null;

    final vol = await _client
        .from('volunteer_profiles')
        .select('id')
        .eq('profile_id', profile['id'])
        .maybeSingle();
    if (vol == null) return null;

    final orgs = await _client
        .from('organization_volunteers')
        .select('organization_id')
        .eq('volunteer_profile_id', vol['id'])
        .eq('status', 'active')
        .limit(1);

    final list = List<Map<String, dynamic>>.from(orgs as List);
    if (list.isEmpty) return null;
    return list.first['organization_id'] as String?;
  }

  Future<List<MessageableUser>> fetchMessageableUsers() async {
    final user = _client.auth.currentUser;
    if (user == null) return [];

    final profile = await _client
        .from('profiles')
        .select('id')
        .eq('user_id', user.id)
        .maybeSingle();
    if (profile == null) return [];

    final vol = await _client
        .from('volunteer_profiles')
        .select('id')
        .eq('profile_id', profile['id'])
        .maybeSingle();
    if (vol == null) return [];

    final myOrgs = await _client
        .from('organization_volunteers')
        .select('organization_id')
        .eq('volunteer_profile_id', vol['id'])
        .eq('status', 'active');

    final orgIds = List<Map<String, dynamic>>.from(
      myOrgs as List,
    ).map((o) => o['organization_id'] as String).toList();
    if (orgIds.isEmpty) return [];

    final roles = await _client
        .from('user_roles')
        .select('user_id')
        .inFilter('organization_id', orgIds)
        .inFilter('role', ['admin', 'coordinator'])
        .neq('user_id', user.id);

    final userIds = List<Map<String, dynamic>>.from(
      roles as List,
    ).map((r) => r['user_id'] as String).toSet().toList();
    if (userIds.isEmpty) return [];

    final profiles = await _client
        .from('profiles')
        .select('user_id, full_name, email')
        .inFilter('user_id', userIds)
        .order('full_name');

    return List<Map<String, dynamic>>.from(profiles as List)
        .map(
          (p) => MessageableUser(
            userId: p['user_id'] as String,
            fullName: p['full_name'] as String? ?? 'User',
            email: p['email'] as String?,
          ),
        )
        .toList();
  }

  Future<String> createGroupConversation({
    required List<String> participantUserIds,
    required String subject,
    String? organizationId,
  }) async {
    final user = _client.auth.currentUser!;
    final orgId = organizationId ?? await _firstVolunteerOrgId();

    final convo = await _client
        .from('conversations')
        .insert({
          'type': 'group',
          'subject': subject,
          'organization_id': ?orgId,
        })
        .select('id')
        .single();

    final id = convo['id'] as String;
    await _client.from('conversation_participants').insert({
      'conversation_id': id,
      'user_id': user.id,
    });

    final others = participantUserIds.where((uid) => uid != user.id).toList();
    if (others.isNotEmpty) {
      await _client
          .from('conversation_participants')
          .insert(
            others
                .map((uid) => {'conversation_id': id, 'user_id': uid})
                .toList(),
          );
    }
    return id;
  }

  /// The coordinator (preferred) or admin to contact about an
  /// organization's shifts, with their role label.
  Future<(MessageableUser, String)?> fetchOrganizationContact(
    String organizationId,
  ) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final roles = List<Map<String, dynamic>>.from(
      await _client
              .from('user_roles')
              .select('user_id, role')
              .eq('organization_id', organizationId)
              .inFilter('role', ['coordinator', 'admin'])
              .neq('user_id', user.id)
          as List,
    );
    if (roles.isEmpty) return null;
    roles.sort(
      (a, b) => (a['role'] == 'coordinator' ? 0 : 1).compareTo(
        b['role'] == 'coordinator' ? 0 : 1,
      ),
    );
    final pick = roles.first;
    final profile = await _client
        .from('profiles')
        .select('user_id, full_name, email')
        .eq('user_id', pick['user_id'] as String)
        .maybeSingle();
    if (profile == null) return null;
    return (
      MessageableUser(
        userId: profile['user_id'] as String,
        fullName: profile['full_name'] as String? ?? 'Coordinator',
        email: profile['email'] as String?,
      ),
      pick['role'] == 'coordinator' ? 'Coordinator' : 'Organizer',
    );
  }

  /// Reuses an existing one-to-one conversation with [recipientUserId], or
  /// starts a new one.
  Future<String> openDirectConversation(String recipientUserId) async {
    final user = _client.auth.currentUser!;
    try {
      final mine = List<Map<String, dynamic>>.from(
        await _client
                .from('conversation_participants')
                .select('conversation_id')
                .eq('user_id', user.id)
            as List,
      ).map((r) => r['conversation_id'] as String).toList();
      if (mine.isNotEmpty) {
        final shared = List<Map<String, dynamic>>.from(
          await _client
                  .from('conversation_participants')
                  .select('conversation_id')
                  .eq('user_id', recipientUserId)
                  .inFilter('conversation_id', mine)
              as List,
        ).map((r) => r['conversation_id'] as String).toList();
        if (shared.isNotEmpty) {
          final direct = List<Map<String, dynamic>>.from(
            await _client
                    .from('conversations')
                    .select('id')
                    .inFilter('id', shared)
                    .eq('type', 'direct')
                    .limit(1)
                as List,
          );
          if (direct.isNotEmpty) return direct.first['id'] as String;
        }
      }
    } catch (_) {
      // Fall through and start a fresh conversation.
    }
    return createDirectConversation(recipientUserId);
  }

  Future<String> createDirectConversation(String recipientUserId) async {
    final user = _client.auth.currentUser!;
    final organizationId = await _firstVolunteerOrgId();

    final convo = await _client
        .from('conversations')
        .insert({'type': 'direct', 'organization_id': ?organizationId})
        .select('id')
        .single();

    final id = convo['id'] as String;

    await _client.from('conversation_participants').insert({
      'conversation_id': id,
      'user_id': user.id,
    });

    if (recipientUserId != user.id) {
      await _client.from('conversation_participants').insert({
        'conversation_id': id,
        'user_id': recipientUserId,
      });
    }

    return id;
  }
}
