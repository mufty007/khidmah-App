import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/chat_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/messages/widgets/stacked_avatars.dart';
import 'package:timeago/timeago.dart' as timeago;

class ConversationListRow extends StatelessWidget {
  const ConversationListRow({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final ConversationSummary conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = conversation.displayTitle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (conversation.isGroup)
                StackedAvatars(
                  initials: conversation.participantInitials.take(2).toList(),
                )
              else
                CircleAvatar(
                  radius: 22,
                  backgroundColor:
                      avatarBackgroundColor(
                        conversation.participantNames.isNotEmpty
                            ? conversation.participantNames.first
                            : '?',
                      ),
                  child: Text(
                    conversation.participantInitials.isNotEmpty
                        ? conversation.participantInitials.first
                        : (title.isNotEmpty ? title[0].toUpperCase() : '?'),
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      color: avatarTextColor(
                        conversation.participantNames.isNotEmpty
                            ? conversation.participantNames.first
                            : title,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: KhidmahColors.discoverNavy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      conversation.lastMessage ?? 'No messages',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: KhidmahColors.discoverTextMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatTime(conversation.updatedAt),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: KhidmahColors.muted,
                    ),
                  ),
                  if (conversation.unreadCount > 0) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: KhidmahColors.discoverOrange,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        conversation.unreadCount > 9
                            ? '9+'
                            : '${conversation.unreadCount}',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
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

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (now.difference(dt).inDays < 1) {
      return DateFormat('h:mm a').format(dt);
    }
    return timeago.format(dt, locale: 'en_short');
  }
}
