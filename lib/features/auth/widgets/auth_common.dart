import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/features/auth/widgets/google_logo.dart';
import 'package:khidmah/features/shared/widgets/nightfall.dart';

/// "—— OR ——" divider.
class AuthOrDivider extends StatelessWidget {
  const AuthOrDivider({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final line = dark
        ? Colors.white.withValues(alpha: .16)
        : KhidmahColors.line;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: line)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'OR',
              style: NfType.overline(
                color: dark ? KhidmahColors.lavender : KhidmahColors.inkMuted,
              ).copyWith(letterSpacing: 1),
            ),
          ),
          Expanded(child: Container(height: 1, color: line)),
        ],
      ),
    );
  }
}

/// White Google button with the multicolor mark.
class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return NfButton(
      label: label,
      onPressed: onPressed,
      style: NfButtonStyle.white,
      leading: const GoogleLogo(size: 20),
    );
  }
}

/// Inline error / success message under a form.
class AuthMessage extends StatelessWidget {
  const AuthMessage({
    super.key,
    required this.text,
    this.success = false,
    this.dark = false,
  });
  final String text;
  final bool success;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final Color bg, fg;
    if (dark) {
      bg = success
          ? KhidmahColors.live.withValues(alpha: .14)
          : const Color(0xFFFF8A80).withValues(alpha: .14);
      fg = success ? KhidmahColors.live : const Color(0xFFFFB4AB);
    } else {
      bg = success ? KhidmahColors.greenSoft : KhidmahColors.dangerSoft;
      fg = success ? KhidmahColors.green : KhidmahColors.danger;
    }
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              success
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              size: 18,
              color: fg,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eye toggle for password fields.
class AuthEyeButton extends StatelessWidget {
  const AuthEyeButton({
    super.key,
    required this.obscured,
    required this.onTap,
    this.dark = false,
  });
  final bool obscured;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured ? 'Show password' : 'Hide password',
      onPressed: onTap,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        size: 20,
        color: dark ? KhidmahColors.lavender : KhidmahColors.inkMuted,
      ),
    );
  }
}

/// "Question? Action" footer line.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
    this.dark = false,
  });
  final String question;
  final String action;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '$question ',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: dark ? KhidmahColors.lavender : KhidmahColors.inkMuted,
            ),
          ),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Text(
                action,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: dark ? KhidmahColors.amber : KhidmahColors.violet,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String? validateEmail(String? v) {
  final s = v?.trim() ?? '';
  if (s.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
    return 'Enter a valid email address';
  }
  return null;
}
