import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/utils/chat_colors.dart';

class StackedAvatars extends StatelessWidget {
  const StackedAvatars({
    super.key,
    required this.initials,
    this.size = 36,
  });

  final List<String> initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = initials.take(2).toList();
    if (shown.isEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: avatarBackgroundColor('?'),
        child: Text(
          '?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            color: avatarTextColor('?'),
          ),
        ),
      );
    }

    final width = size + (shown.length - 1) * (size * 0.55);
    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: List.generate(shown.length, (i) {
          final seed = shown[i];
          return Positioned(
            left: i * (size * 0.55),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: avatarBackgroundColor(seed),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(
                seed,
                style: GoogleFonts.outfit(
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.w700,
                  color: avatarTextColor(seed),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
