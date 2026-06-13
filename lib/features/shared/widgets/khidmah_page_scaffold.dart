import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';
import 'package:khidmah/core/theme/khidmah_spacing.dart';
import 'package:khidmah/core/theme/khidmah_typography.dart';
import 'package:khidmah/features/shared/widgets/khidmah_page_safe_header.dart';

enum KhidmahPageHeaderMode { light, back, none }

/// Standard page wrapper for in-app surfaces (shell tabs and overlays).
class KhidmahPageScaffold extends StatelessWidget {
  const KhidmahPageScaffold({
    super.key,
    required this.body,
    this.title,
    this.subtitle,
    this.trailing,
    this.headerMode = KhidmahPageHeaderMode.light,
    this.onBack,
    this.backLabel = 'Back',
    this.backgroundColor,
    this.paddingBody = false,
    this.headerFooter,
  });

  final Widget body;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final KhidmahPageHeaderMode headerMode;
  final VoidCallback? onBack;
  final String backLabel;
  final Color? backgroundColor;
  final bool paddingBody;
  /// Pinned below the title row (filters, search, tab pills).
  final Widget? headerFooter;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? KhidmahColors.pageBackground;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (headerMode != KhidmahPageHeaderMode.none) _buildHeader(),
            if (headerFooter != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KhidmahSpacing.pageHorizontal,
                  KhidmahSpacing.itemGap,
                  KhidmahSpacing.pageHorizontal,
                  0,
                ),
                child: headerFooter!,
              ),
            Expanded(
              child: paddingBody
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KhidmahSpacing.pageHorizontal,
                      ),
                      child: body,
                    )
                  : body,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    if (headerMode == KhidmahPageHeaderMode.back) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          4,
          KhidmahSpacing.headerTop,
          KhidmahSpacing.pageHorizontal,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onBack != null)
              TextButton.icon(
                onPressed: onBack,
                icon: const Icon(
                  Icons.arrow_back,
                  color: KhidmahColors.discoverNavy,
                  size: 20,
                ),
                label: Text(
                  backLabel,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: KhidmahColors.discoverNavy,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: KhidmahPageTitleRow(
                  title: title!,
                  subtitle: subtitle,
                  trailing: trailing,
                ),
              ),
          ],
        ),
      );
    }

    if (title == null) return const SizedBox.shrink();

    return KhidmahPageSafeHeader(
      child: KhidmahPageTitleRow(
        title: title!,
        subtitle: subtitle,
        trailing: trailing,
      ),
    );
  }
}

/// Shared auth/marketing title styling aligned with shell pages.
class KhidmahAuthTitle extends StatelessWidget {
  const KhidmahAuthTitle({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: KhidmahTypography.display(color: KhidmahColors.discoverNavy),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: KhidmahTypography.subtitle(
              color: KhidmahColors.discoverTextMuted,
            ),
          ),
        ],
      ],
    );
  }
}
