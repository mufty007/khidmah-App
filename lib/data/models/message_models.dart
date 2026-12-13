class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.subject,
    required this.type,
    required this.lastMessage,
    required this.updatedAt,
    required this.unreadCount,
    required this.participantNames,
    this.memberCount = 0,
    this.participantInitials = const [],
    this.otherParticipantRole = 'Coordinator',
  });

  final String id;
  final String? subject;
  final String type;
  final String? lastMessage;
  final DateTime updatedAt;
  final int unreadCount;
  final List<String> participantNames;
  final int memberCount;
  final List<String> participantInitials;
  final String otherParticipantRole;

  bool get isGroup => type == 'group';

  String get displayTitle {
    if (subject != null && subject!.isNotEmpty) return subject!;
    if (participantNames.isNotEmpty) return participantNames.join(', ');
    return 'Conversation';
  }
}

class ConversationParticipant {
  const ConversationParticipant({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    this.role = 'Coordinator',
  });

  final String userId;
  final String fullName;
  final String? avatarUrl;
  final String role;

  String get initial {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class ConversationDetail {
  const ConversationDetail({
    required this.id,
    required this.type,
    required this.subject,
    required this.participants,
    required this.memberCount,
  });

  final String id;
  final String type;
  final String? subject;
  final List<ConversationParticipant> participants;
  final int memberCount;

  bool get isGroup => type == 'group';

  ConversationParticipant? get otherParticipant =>
      participants.isNotEmpty ? participants.first : null;

  int get onlineCount => isGroup ? (memberCount > 3 ? 3 : memberCount) : 1;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.content,
    required this.createdAt,
    required this.senderName,
  });

  final String id;
  final String senderId;
  final String content;
  final DateTime createdAt;
  final String senderName;
}

class MessageableUser {
  const MessageableUser({
    required this.userId,
    required this.fullName,
    required this.email,
  });

  final String userId;
  final String fullName;
  final String? email;
}

/// The quick reactions offered on a long-press, in display order.
const kReactionEmojis = ['👍', '❤️', '🤲', '😂', '😮', '😢'];

class MessageReaction {
  const MessageReaction({
    required this.messageId,
    required this.userId,
    required this.emoji,
  });

  final String messageId;
  final String userId;
  final String emoji;
}
