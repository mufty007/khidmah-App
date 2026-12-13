import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/data/repositories/messages_repository.dart';
import 'package:khidmah/features/messages/widgets/reaction_menu.dart';
import 'package:khidmah/features/messages/widgets/shift_message_card.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// One chat message: incoming white bubble, outgoing night bubble, photo
/// messages rendered inline, shift links rendered as a shift card.
/// Long-press opens the reaction menu; reactions show under the bubble.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.showSenderName,
    this.reactions = const [],
    this.myUserId,
    this.onLongPress,
    this.onReactionTap,
    this.onShowReactors,
  });

  final ChatMessage message;
  final bool isMe;
  final bool showSenderName;
  final List<MessageReaction> reactions;
  final String? myUserId;

  /// Called with the bubble's on-screen rect, to anchor the reaction menu.
  final ValueChanged<Rect>? onLongPress;
  final ValueChanged<String>? onReactionTap;
  final VoidCallback? onShowReactors;

  @override
  Widget build(BuildContext context) {
    final shiftId = ShiftMessageCard.parseShiftId(message.content);
    if (shiftId != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ShiftMessageCard(
            shiftId: shiftId,
            onViewShift: () => context.push('/shift/$shiftId?from=Chat'),
          ),
        ),
      );
    }

    final imageUrl = MessagesRepository.imageUrlIn(message.content);
    final text = imageUrl == null
        ? message.content
        : MessagesRepository.captionOf(message.content);
    final maxWidth = MediaQuery.sizeOf(context).width * .78;
    const r = Radius.circular(20);
    const tail = Radius.circular(6);
    final shape = BorderRadius.only(
      topLeft: r,
      topRight: r,
      bottomLeft: isMe ? r : tail,
      bottomRight: isMe ? tail : r,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: isMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (showSenderName && !isMe)
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Text(
                message.senderName,
                style: NfType.meta(
                  size: 12,
                  color: KhidmahColors.violet,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          Builder(
            builder: (bubbleContext) => GestureDetector(
              onLongPress: onLongPress == null
                  ? null
                  : () {
                      final box =
                          bubbleContext.findRenderObject() as RenderBox?;
                      if (box == null || !box.hasSize) return;
                      HapticFeedback.mediumImpact();
                      onLongPress!(box.localToGlobal(Offset.zero) & box.size);
                    },
              child: Column(
                crossAxisAlignment: isMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (imageUrl != null)
                    GestureDetector(
                      onTap: () => _openPhoto(context, imageUrl),
                      child: ClipRRect(
                        borderRadius: shape,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: maxWidth * .85,
                            maxHeight: 320,
                          ),
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Container(
                              width: 220,
                              height: 220,
                              color: KhidmahColors.violetSoft,
                              alignment: Alignment.center,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: KhidmahColors.violet,
                              ),
                            ),
                            errorWidget: (_, _, _) => Container(
                              width: 220,
                              height: 140,
                              color: KhidmahColors.violetSoft,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: KhidmahColors.violet,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (text.isNotEmpty) ...[
                    if (imageUrl != null) const SizedBox(height: 4),
                    Container(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? KhidmahColors.night : Colors.white,
                        borderRadius: shape,
                        border: isMe
                            ? null
                            : Border.all(color: KhidmahColors.line),
                      ),
                      child: Text(
                        text,
                        style: NfType.body(
                          size: 14.5,
                          color: isMe ? Colors.white : KhidmahColors.ink,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (reactions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
              child: ReactionChips(
                reactions: reactions,
                myUserId: myUserId,
                onTap: (e) => onReactionTap?.call(e),
                onLongPress: () => onShowReactors?.call(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Text(
              DateFormat('h:mm a').format(message.createdAt.toLocal()),
              style: NfType.meta(
                size: 11,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  static void _openPhoto(BuildContext context, String url) {
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (ctx, _, _) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(child: CachedNetworkImage(imageUrl: url)),
                ),
              ),
              Positioned(
                top: MediaQuery.paddingOf(ctx).top + 8,
                left: 12,
                child: NfCircleButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  dark: true,
                  onTap: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small "TODAY" / "MON, JUN 2" divider between days.
class ChatDayDivider extends StatelessWidget {
  const ChatDayDivider({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(label, style: NfType.overline(size: 11.5)),
          ),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}
