import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/data/models/message_models.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// What the person picked from [showReactionMenu].
typedef ReactionChoice = ({String? emoji, bool copy});

/// Long-press menu for a chat message: a row of quick reactions floating
/// above the bubble (below it when there's no room), plus "Copy" for text.
Future<ReactionChoice?> showReactionMenu(
  BuildContext context, {
  required Rect anchor,
  required bool alignRight,
  String? selected,
  bool canCopy = false,
}) {
  return showGeneralDialog<ReactionChoice>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Close reactions',
    barrierColor: KhidmahColors.night.withValues(alpha: .18),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, animation, _) => _ReactionMenu(
      animation: animation,
      anchor: anchor,
      alignRight: alignRight,
      selected: selected,
      canCopy: canCopy,
    ),
  );
}

class _ReactionMenu extends StatelessWidget {
  const _ReactionMenu({
    required this.animation,
    required this.anchor,
    required this.alignRight,
    required this.selected,
    required this.canCopy,
  });

  final Animation<double> animation;
  final Rect anchor;
  final bool alignRight;
  final String? selected;
  final bool canCopy;

  static const _cell = 46.0;
  static const _pillHeight = 58.0;
  static const _copyHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final pillWidth = _cell * kReactionEmojis.length + 12;

    final minTop = pad.top + 8;
    final maxTop = size.height - pad.bottom - _pillHeight - 8;
    final above = anchor.top - _pillHeight - 10 >= minTop;
    final top = above
        ? anchor.top - _pillHeight - 10
        : math.min(math.max(anchor.bottom + 10, minTop), maxTop);
    final left = (alignRight ? anchor.right - pillWidth : anchor.left)
        .clamp(12.0, math.max(12.0, size.width - 12 - pillWidth))
        .toDouble();

    // "Copy" sits under the bubble (or under the pill when the pill is below).
    final copyTop = math.min(
      above ? anchor.bottom + 8 : top + _pillHeight + 8,
      size.height - pad.bottom - _copyHeight - 8,
    );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );

    Widget pop(Widget child, Alignment origin) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: .85, end: 1).animate(curved),
        alignment: origin,
        child: child,
      ),
    );

    return Stack(
      children: [
        Positioned(
          top: top,
          left: left,
          child: pop(
            _EmojiPill(
              selected: selected,
              cell: _cell,
              height: _pillHeight,
              onPick: (e) => Navigator.of(context).pop((emoji: e, copy: false)),
            ),
            alignRight
                ? (above ? Alignment.bottomRight : Alignment.topRight)
                : (above ? Alignment.bottomLeft : Alignment.topLeft),
          ),
        ),
        if (canCopy)
          Positioned(
            top: copyTop,
            left: alignRight ? null : math.max(12.0, anchor.left),
            right: alignRight
                ? math.max(12.0, size.width - anchor.right)
                : null,
            child: pop(
              _CopyPill(
                height: _copyHeight,
                onTap: () =>
                    Navigator.of(context).pop((emoji: null, copy: true)),
              ),
              alignRight ? Alignment.topRight : Alignment.topLeft,
            ),
          ),
      ],
    );
  }
}

class _EmojiPill extends StatelessWidget {
  const _EmojiPill({
    required this.selected,
    required this.cell,
    required this.height,
    required this.onPick,
  });

  final String? selected;
  final double cell;
  final double height;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: const Color(0x401A1333),
      shape: const StadiumBorder(side: BorderSide(color: KhidmahColors.line)),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final e in kReactionEmojis)
                Semantics(
                  button: true,
                  selected: e == selected,
                  label: 'React $e',
                  child: InkResponse(
                    onTap: () => onPick(e),
                    radius: cell / 2,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: cell,
                      height: cell,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: e == selected
                            ? KhidmahColors.violetSoft
                            : Colors.transparent,
                      ),
                      child: Text(
                        e,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 27, height: 1.1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyPill extends StatelessWidget {
  const _CopyPill({required this.height, required this.onTap});
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: const Color(0x401A1333),
      shape: const StadiumBorder(side: BorderSide(color: KhidmahColors.line)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: KhidmahColors.ink,
                ),
                const SizedBox(width: 8),
                Text('Copy', style: NfType.rowTitle().copyWith(fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reaction counts under a bubble. Mine is highlighted; tapping a chip
/// toggles that reaction for me, long-pressing shows who reacted.
class ReactionChips extends StatelessWidget {
  const ReactionChips({
    super.key,
    required this.reactions,
    required this.myUserId,
    required this.onTap,
    required this.onLongPress,
  });

  final List<MessageReaction> reactions;
  final String? myUserId;
  final ValueChanged<String> onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final counts = <String, int>{};
    for (final r in reactions) {
      counts[r.emoji] = (counts[r.emoji] ?? 0) + 1;
    }
    final order = [
      ...kReactionEmojis.where(counts.containsKey),
      ...counts.keys.where((e) => !kReactionEmojis.contains(e)),
    ];
    final mine = reactions
        .where((r) => r.userId == myUserId)
        .map((r) => r.emoji)
        .toSet();

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final e in order)
          Semantics(
            button: true,
            selected: mine.contains(e),
            label: '$e ${counts[e]}',
            child: GestureDetector(
              onTap: () => onTap(e),
              onLongPress: onLongPress,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: mine.contains(e)
                      ? KhidmahColors.violetSoft
                      : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: mine.contains(e)
                        ? KhidmahColors.violet
                        : KhidmahColors.line,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(e, style: const TextStyle(fontSize: 14, height: 1.2)),
                    if (counts[e]! > 1) ...[
                      const SizedBox(width: 3),
                      Text(
                        '${counts[e]}',
                        style: NfType.meta(
                          size: 12,
                          color: mine.contains(e)
                              ? KhidmahColors.violet
                              : KhidmahColors.inkMuted,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
