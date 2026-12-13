import 'package:flutter/material.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// Inline emoji keyboard shown under the chat composer.
class EmojiPanel extends StatefulWidget {
  const EmojiPanel({super.key, required this.onPick, this.height = 280});

  final ValueChanged<String> onPick;
  final double height;

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  int _tab = 0;

  static const _groups = <(IconData, String, String)>[
    (
      Icons.emoji_emotions_outlined,
      'Smileys',
      '😀 😃 😄 😁 😆 😅 😂 🤣 😊 😇 🙂 🙃 😉 😌 😍 🥰 😘 😋 😛 😜 🤪 🤗 🤭 🤫 🤔 😐 😑 😶 🙄 😏 😬 😮 😯 😲 🥱 😴 😪 😵 🤯 🥳 😎 🤓 🧐 😕 😟 🙁 😮‍💨 😢 😭 😤 😠 🥺 😳 🤒 🤕 🤧 😷',
    ),
    (
      Icons.waving_hand_outlined,
      'Hands',
      '👋 🤚 ✋ 🖐️ 👌 🤌 ✌️ 🤞 🤟 🤘 🤙 👈 👉 👆 👇 ☝️ 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 👐 🤲 🤝 🙏 💪 ✍️ 💅 🫶 🫡 🫂',
    ),
    (
      Icons.favorite_border_rounded,
      'Hearts',
      '❤️ 🧡 💛 💚 💙 💜 🤎 🖤 🤍 💖 💗 💓 💞 💕 💘 💝 💟 ❣️ 💔 ❤️‍🔥 ✨ ⭐ 🌟 💫 🔥 💯 ✅ ☑️ ✔️ ❗ ❓ 💬 💭',
    ),
    (
      Icons.mosque_outlined,
      'Community',
      '🕌 🕋 📿 🌙 ☪️ 🤲 📖 🕯️ 🏮 🎉 🎊 🎈 🎁 🏆 🥇 🎖️ 🙌 👨‍👩‍👧‍👦 👪 🧕 👳 🧒 👶 🧓 🚗 🚌 📦 🧹 🧺 🧽 🧤 🩺 🩹 📚 ✏️ 📝 📅 ⏰ 📍',
    ),
    (
      Icons.restaurant_outlined,
      'Food',
      '🍎 🍊 🍋 🍌 🍉 🍇 🍓 🫐 🍒 🍑 🥭 🍍 🥥 🥝 🍅 🥑 🥦 🥕 🌽 🥔 🍞 🥐 🧀 🥚 🍳 🥞 🍗 🍖 🍔 🍟 🍕 🌯 🥙 🍝 🍜 🍲 🍛 🍚 🍰 🍪 🍩 🍫 🍯 🫖 ☕ 🍵 🧃 🥤 💧',
    ),
    (
      Icons.wb_sunny_outlined,
      'Nature',
      '☀️ 🌤️ ⛅ 🌧️ ⛈️ ❄️ 🌈 🌊 🌸 🌺 🌻 🌹 🌷 🌱 🌿 🍀 🌳 🌴 🌵 🍂 🍁 🐱 🐶 🐦 🦋 🐝 🐢 🐪 🐎',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final (_, _, raw) = _groups[_tab];
    final emojis = raw.split(' ');

    return Container(
      height: widget.height,
      color: Colors.white,
      child: Column(
        children: [
          Container(
            height: 46,
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: KhidmahColors.line)),
            ),
            child: Row(
              children: [
                for (var i = 0; i < _groups.length; i++)
                  Expanded(
                    child: Tooltip(
                      message: _groups[i].$2,
                      child: InkWell(
                        onTap: () => setState(() => _tab = i),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                width: 2.5,
                                color: i == _tab
                                    ? KhidmahColors.amber
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          child: Icon(
                            _groups[i].$1,
                            size: 21,
                            color: i == _tab
                                ? KhidmahColors.ink
                                : KhidmahColors.inkMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 46,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
              ),
              itemCount: emojis.length,
              itemBuilder: (_, i) => InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => widget.onPick(emojis[i]),
                child: Center(
                  child: Text(emojis[i], style: const TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              _groups[_tab].$2.toUpperCase(),
              style: NfType.overline(size: 10.5),
            ),
          ),
        ],
      ),
    );
  }
}
