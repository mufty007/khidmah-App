import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/utils/chat_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/messages/widgets/stacked_avatars.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.detail,
    required this.onBack,
  });

  final ConversationDetail detail;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: KhidmahColors.cardBorder)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 10),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: onBack,
                color: KhidmahColors.discoverNavy,
              ),
              if (detail.isGroup) ...[
                StackedAvatars(
                  initials: detail.participants
                      .map((p) => p.initial)
                      .take(2)
                      .toList(),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.subject ?? 'Group chat',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: KhidmahColors.discoverNavy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${detail.memberCount} members · ${detail.onlineCount} online',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: KhidmahColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                _DirectAvatar(participant: detail.otherParticipant),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _directName(detail),
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: KhidmahColors.discoverNavy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${detail.otherParticipant?.role ?? 'Coordinator'} · online',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: KhidmahColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                color: KhidmahColors.discoverNavy,
                onPressed: () => context.go('/notifications'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _directName(ConversationDetail detail) {
    final p = detail.otherParticipant;
    if (p == null) return 'Conversation';
    final parts = p.fullName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first} ${parts.last[0]}.';
    }
    return p.fullName;
  }
}

class _DirectAvatar extends StatelessWidget {
  const _DirectAvatar({required this.participant});

  final ConversationParticipant? participant;

  @override
  Widget build(BuildContext context) {
    final p = participant;
    if (p == null) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: avatarBackgroundColor('?'),
        child: Text('?', style: TextStyle(color: avatarTextColor('?'))),
      );
    }

    if (p.avatarUrl != null && p.avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 20,
        backgroundImage: CachedNetworkImageProvider(p.avatarUrl!),
      );
    }

    return CircleAvatar(
      radius: 20,
      backgroundColor: avatarBackgroundColor(p.fullName),
      child: Text(
        p.initial,
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.w700,
          color: avatarTextColor(p.fullName),
        ),
      ),
    );
  }
}
