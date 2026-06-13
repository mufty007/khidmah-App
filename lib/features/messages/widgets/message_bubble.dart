import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/chat_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/messages/widgets/shift_message_card.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.showSenderName,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showSenderName;

  @override
  Widget build(BuildContext context) {
    final shiftId = ShiftMessageCard.parseShiftId(message.content);
    if (shiftId != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ShiftMessageCard(
            shiftId: shiftId,
            onViewShift: () => context.push('/discover/$shiftId'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showSenderName && !isMe) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text(
                message.senderName,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: senderNameColor(message.senderId),
                ),
              ),
            ),
          ],
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? KhidmahColors.discoverNavy : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: isMe
                  ? null
                  : Border.all(color: KhidmahColors.cardBorder),
              boxShadow: isMe
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Text(
              message.content,
              style: GoogleFonts.outfit(
                fontSize: 15,
                color: isMe ? Colors.white : KhidmahColors.discoverNavy,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: isMe ? 0 : 4, right: isMe ? 4 : 0),
            child: Text(
              DateFormat('h:mm a').format(message.createdAt),
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: KhidmahColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
