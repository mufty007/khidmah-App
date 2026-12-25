import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

/// Nightfall UI kit: the building blocks every screen is composed from.
///
/// Mirrors the "Khidmah — Nightfall Refresh" design canvas: night-navy hero
/// surfaces, amber primary actions, 22px cards with a soft drop shadow,
/// pill chips and Outfit type.

// ════════════════════════════════════════════════════════════════════════
// Type
// ════════════════════════════════════════════════════════════════════════

abstract final class NfType {
  static TextStyle _o(
    double size,
    FontWeight w,
    Color c, {
    double? ls,
    double? h,
  }) => GoogleFonts.outfit(
    fontSize: size,
    fontWeight: w,
    color: c,
    letterSpacing: ls == null ? null : ls * size,
    height: h,
  );

  /// Page title (30 / 700).
  static TextStyle h1({Color color = KhidmahColors.ink}) =>
      _o(30, FontWeight.w700, color, ls: -.025, h: 1.15);

  /// Hero title on dark surfaces (34 / 700).
  static TextStyle hero({Color color = Colors.white}) =>
      _o(34, FontWeight.w700, color, ls: -.03, h: 1.1);

  /// Section title (18 / 700).
  static TextStyle h2({Color color = KhidmahColors.ink}) =>
      _o(18, FontWeight.w700, color, ls: -.01);

  /// Card title (16 / 700).
  static TextStyle title({Color color = KhidmahColors.ink, double size = 16}) =>
      _o(size, FontWeight.w700, color);

  /// Row title (14.5 / 700).
  static TextStyle rowTitle({Color color = KhidmahColors.ink}) =>
      _o(14.5, FontWeight.w700, color);

  /// Body copy (15 / 500).
  static TextStyle body({
    Color color = KhidmahColors.ink,
    double size = 15,
    FontWeight weight = FontWeight.w500,
  }) => _o(size, weight, color, h: 1.45);

  /// Secondary line (13 / 500).
  static TextStyle meta({
    Color color = KhidmahColors.inkMuted,
    double size = 13,
  }) => _o(size, FontWeight.w500, color, h: 1.35);

  /// Uppercase overline (12 / 700, tracked).
  static TextStyle overline({
    Color color = KhidmahColors.inkMuted,
    double size = 12,
  }) => _o(size, FontWeight.w700, color, ls: .1);

  /// Field label (12.5 / 600).
  static TextStyle label({Color color = KhidmahColors.inkMuted}) =>
      _o(12.5, FontWeight.w600, color);

  /// Big number (e.g. points).
  static TextStyle number({
    Color color = KhidmahColors.ink,
    double size = 28,
  }) => _o(size, FontWeight.w700, color, ls: -.03, h: 1);
}

// ════════════════════════════════════════════════════════════════════════
// Layout helpers
// ════════════════════════════════════════════════════════════════════════

/// Bottom padding that clears the floating nav bar on shell tabs.
const double kNfNavClearance = 110;

/// Space to leave under scrolling content so the last item clears the
/// floating nav (inside the shell, where the shell's padding includes the
/// nav height) or the gesture bar (outside it).
double nfScrollBottom(BuildContext context, {double extra = 28}) =>
    MediaQuery.paddingOf(context).bottom + extra;

/// Keeps scrolling content from running under the status bar and fades in
/// a compact title bar once the page's large title has scrolled away.
///
/// Wrap any scroll view whose [controller] is given here.
class NfScrollChrome extends StatefulWidget {
  const NfScrollChrome({
    super.key,
    required this.controller,
    required this.child,
    this.title,
    this.dark = false,
    this.onBack,
    this.actions = const [],
    this.threshold = 52,
  });

  final ScrollController controller;
  final Widget child;
  final String? title;
  final bool dark;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double threshold;

  @override
  State<NfScrollChrome> createState() => _NfScrollChromeState();
}

class _NfScrollChromeState extends State<NfScrollChrome> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant NfScrollChrome old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final c = widget.controller;
    if (!c.hasClients) return;
    final v = c.positions.first.pixels > widget.threshold;
    if (v != _shown) setState(() => _shown = v);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final dark = widget.dark;
    final bg = dark ? KhidmahColors.night : KhidmahColors.page;
    final fg = dark ? Colors.white : KhidmahColors.ink;
    final overlay =
        (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);
    final hasBar = widget.title != null || widget.onBack != null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Stack(
        children: [
          Positioned.fill(child: widget.child),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Opaque status-bar strip: content never scrolls under the clock.
                Container(height: top, color: bg),
                if (hasBar)
                  IgnorePointer(
                    ignoring: !_shown,
                    child: AnimatedOpacity(
                      opacity: _shown ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: bg,
                          border: dark
                              ? null
                              : const Border(
                                  bottom: BorderSide(color: KhidmahColors.line),
                                ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x141A1333),
                              blurRadius: 14,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            if (widget.onBack != null) ...[
                              _CompactBack(dark: dark, onTap: widget.onBack!),
                              const SizedBox(width: 8),
                            ] else
                              const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.title ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: NfType.title(color: fg, size: 17),
                              ),
                            ),
                            ...widget.actions,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactBack extends StatelessWidget {
  const _CompactBack({required this.dark, required this.onTap});
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: Material(
        color: dark ? Colors.white.withValues(alpha: .1) : Colors.white,
        shape: CircleBorder(
          side: BorderSide(
            color: dark
                ? Colors.white.withValues(alpha: .14)
                : KhidmahColors.line,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              Icons.arrow_back_rounded,
              size: 20,
              color: dark ? Colors.white : KhidmahColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Light page with a large title, optional back pill and trailing actions.
///
/// Children are laid out in a scroll view with 20px side gutters. The
/// status bar stays clear, a compact title bar appears on scroll, and the
/// last child always clears the floating nav / gesture bar.
class NfPage extends StatefulWidget {
  const NfPage({
    super.key,
    this.title,
    this.subtitle,
    this.backLabel,
    this.onBack,
    this.actions = const [],
    this.titleTrailing,
    required this.children,
    this.bottomBar,
    this.inShell = false,
    this.onRefresh,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.controller,
  });

  final String? title;
  final String? subtitle;
  final String? backLabel;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget? titleTrailing;
  final List<Widget> children;
  final Widget? bottomBar;

  /// Kept for call-site compatibility; bottom clearance is now automatic.
  final bool inShell;
  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;
  final ScrollController? controller;

  @override
  State<NfPage> createState() => _NfPageState();
}

class _NfPageState extends State<NfPage> {
  ScrollController? _own;
  ScrollController get _controller =>
      widget.controller ?? (_own ??= ScrollController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final top = MediaQuery.paddingOf(context).top;
    final showBack = w.backLabel != null;
    final onBack = w.onBack ?? () => Navigator.of(context).maybePop();

    final list = ListView(
      controller: _controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: w.bottomBar != null ? 24 : nfScrollBottom(context),
      ),
      children: [
        SizedBox(height: top + (showBack ? 8 : 12)),
        if (showBack)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                NfBackPill(label: w.backLabel!, onTap: onBack),
                const Spacer(),
                ...w.actions,
              ],
            ),
          ),
        if (w.title != null)
          Padding(
            padding: EdgeInsets.fromLTRB(20, showBack ? 16 : 0, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: Text(w.title!, style: NfType.h1())),
                ?w.titleTrailing,
                if (!showBack)
                  for (final a in w.actions) ...[const SizedBox(width: 8), a],
              ],
            ),
          ),
        if (w.subtitle != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text(w.subtitle!, style: NfType.meta(size: 14)),
          ),
        for (final c in w.children)
          if (c is NfFullBleed)
            c.child
          else
            Padding(padding: w.padding, child: c),
      ],
    );

    return Scaffold(
      backgroundColor: KhidmahColors.page,
      body: NfScrollChrome(
        controller: _controller,
        title: w.title,
        onBack: showBack ? onBack : null,
        threshold: showBack ? 72 : 44,
        child: w.onRefresh == null
            ? list
            : RefreshIndicator(
                color: KhidmahColors.night,
                edgeOffset: top,
                onRefresh: w.onRefresh!,
                child: list,
              ),
      ),
      bottomNavigationBar: w.bottomBar,
    );
  }
}

/// Marks a child of [NfPage] that should ignore the page side gutters.
class NfFullBleed extends StatelessWidget {
  const NfFullBleed({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

/// White bar pinned to the bottom of a page holding the primary action.
class NfBottomBar extends StatelessWidget {
  const NfBottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KhidmahColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: child,
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Dark hero
// ════════════════════════════════════════════════════════════════════════

/// Night-navy header with the crescent-and-stars motif.
///
/// When [overlap] is true the content below should be pulled up with
/// [NfSheetTop] so it reads as a sheet sliding over the hero.
class NfHero extends StatelessWidget {
  const NfHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 26),
    this.radius = 0,
    this.showMoon = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool showMoon;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
        child: Container(
          color: KhidmahColors.night,
          child: Stack(
            children: [
              if (showMoon) const Positioned.fill(child: NfNightSky()),
              Padding(
                padding: padding.copyWith(top: padding.top + top),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crescent outline + a few stars, painted behind dark surfaces.
class NfNightSky extends StatelessWidget {
  const NfNightSky({super.key, this.stars = true, this.moonScale = 1});
  final bool stars;
  final double moonScale;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _NightSkyPainter(stars, moonScale)),
    );
  }
}

class _NightSkyPainter extends CustomPainter {
  _NightSkyPainter(this.stars, this.moonScale);
  final bool stars;
  final double moonScale;

  @override
  void paint(Canvas canvas, Size size) {
    final r = 150.0 * moonScale;
    final c = Offset(size.width - r * .55, -r * .15);
    final moon = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(center: c + Offset(r * .4, r * .3), radius: r * .8),
      );
    final crescent = Path.combine(PathOperation.difference, moon, cut);
    canvas.drawPath(
      crescent,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: .1),
    );
    if (!stars) return;
    final p = Paint()..color = Colors.white.withValues(alpha: .45);
    const pts = [
      (.15, .18, 1.5),
      (.46, .1, 1.0),
      (.82, .42, 1.0),
      (.24, .66, 1.0),
      (.76, .78, 1.5),
      (.9, .2, 1.0),
    ];
    for (final (x, y, s) in pts) {
      canvas.drawCircle(Offset(size.width * x, size.height * y), s, p);
    }
  }

  @override
  bool shouldRepaint(covariant _NightSkyPainter old) =>
      old.stars != stars || old.moonScale != moonScale;
}

/// Rounded top edge that overlaps the hero above by 22px.
class NfSheetTop extends StatelessWidget {
  const NfSheetTop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -22),
      child: Container(
        decoration: const BoxDecoration(
          color: KhidmahColors.page,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: child,
      ),
    );
  }
}

/// Raised card on a dark hero (stat boxes, progress).
class NfHeroCard extends StatelessWidget {
  const NfHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.radius = 18,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: KhidmahColors.nightRaised,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: .08)),
      ),
      child: child,
    );
  }
}

/// Dark rounded card used on light pages (featured certificate, shift updates).
class NfDarkCard extends StatelessWidget {
  const NfDarkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.radius = 26,
    this.moon = true,
  });
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  final bool moon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KhidmahColors.night,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            if (moon)
              const Positioned.fill(
                child: NfNightSky(stars: false, moonScale: .7),
              ),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Buttons
// ════════════════════════════════════════════════════════════════════════

enum NfButtonStyle { amber, night, outline, ghostDark, white, danger }

class NfButton extends StatelessWidget {
  const NfButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = NfButtonStyle.amber,
    this.loading = false,
    this.height = 54,
    this.expand = true,
    this.fontSize = 16,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Widget? leading;
  final NfButtonStyle style;
  final bool loading;
  final double height;
  final bool expand;
  final double fontSize;

  (Color bg, Color fg, Color border) get _colors => switch (style) {
    NfButtonStyle.amber => (
      KhidmahColors.amber,
      KhidmahColors.onAmber,
      KhidmahColors.amber,
    ),
    NfButtonStyle.night => (
      KhidmahColors.night,
      Colors.white,
      KhidmahColors.night,
    ),
    NfButtonStyle.outline => (
      Colors.white,
      KhidmahColors.ink,
      KhidmahColors.line,
    ),
    NfButtonStyle.ghostDark => (
      Colors.white.withValues(alpha: .06),
      Colors.white,
      Colors.white.withValues(alpha: .22),
    ),
    NfButtonStyle.white => (
      Colors.white,
      KhidmahColors.ink,
      KhidmahColors.line,
    ),
    NfButtonStyle.danger => (
      Colors.white,
      KhidmahColors.danger,
      KhidmahColors.line,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _colors;
    final disabled = onPressed == null || loading;
    final content = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 9)],
              if (icon != null) ...[
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: 9),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          );

    final button = Opacity(
      opacity: onPressed == null && !loading ? .5 : 1,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// "← Label" pill used for back navigation.
class NfBackPill extends StatelessWidget {
  const NfBackPill({
    super.key,
    required this.label,
    required this.onTap,
    this.dark = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : KhidmahColors.ink;
    return Semantics(
      button: true,
      label: 'Back to $label',
      child: Material(
        color: dark ? Colors.white.withValues(alpha: .1) : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: dark
                ? Colors.white.withValues(alpha: .14)
                : KhidmahColors.line,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 0, 14, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left_rounded, size: 22, color: fg),
                  const SizedBox(width: 2),
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 44px round icon button (light or on dark).
class NfCircleButton extends StatelessWidget {
  const NfCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.dark = false,
    this.badge = 0,
    this.filled = false,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final bool dark;
  final bool filled;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final bg = filled
        ? KhidmahColors.night
        : dark
        ? Colors.white.withValues(alpha: .1)
        : Colors.white;
    final fg = filled || dark ? Colors.white : KhidmahColors.ink;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: bg,
            shape: CircleBorder(
              side: BorderSide(
                color: filled
                    ? KhidmahColors.night
                    : dark
                    ? Colors.white.withValues(alpha: .14)
                    : KhidmahColors.line,
              ),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 21, color: fg),
              ),
            ),
          ),
          if (badge > 0)
            Positioned(
              top: -3,
              right: -3,
              child: NfCountBadge(
                count: badge,
                ring: dark || filled ? KhidmahColors.night : KhidmahColors.page,
              ),
            ),
        ],
      ),
    );
  }
}

/// Amber count bubble with a ring matching the surface behind it.
class NfCountBadge extends StatelessWidget {
  const NfCountBadge({
    super.key,
    required this.count,
    this.ring = KhidmahColors.night,
  });
  final int count;
  final Color ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: KhidmahColors.amber,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: ring, width: 2),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          count > 99 ? '99+' : '$count',
          style: GoogleFonts.outfit(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: KhidmahColors.onAmber,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Small text link in violet, with optional chevron.
class NfLink extends StatelessWidget {
  const NfLink({
    super.key,
    required this.label,
    required this.onTap,
    this.chevron = true,
    this.color = KhidmahColors.violet,
  });
  final String label;
  final VoidCallback onTap;
  final bool chevron;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            if (chevron)
              Icon(Icons.chevron_right_rounded, size: 18, color: color),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Cards & rows
// ════════════════════════════════════════════════════════════════════════

class NfCard extends StatelessWidget {
  const NfCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = Colors.white,
    this.radius = 22,
    this.dashed = false,
    this.borderColor,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final bool dashed;
  final Color? borderColor;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    Widget inner = Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (dashed) {
      return CustomPaint(
        foregroundPainter: _DashedRRectPainter(
          color: borderColor ?? KhidmahColors.amber,
          radius: radius,
        ),
        child: inner,
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? KhidmahColors.line),
        boxShadow: shadow && color == Colors.white ? khidmahCardShadow : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: inner,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(.75);
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final next = math.min(d + 6, metric.length);
        canvas.drawPath(metric.extractPath(d, next), paint);
        d = next + 4;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

/// A white card holding rows separated by hairlines.
class NfListCard extends StatelessWidget {
  const NfListCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(const Divider(height: 1, thickness: 1));
      items.add(children[i]);
    }
    return NfCard(
      padding: EdgeInsets.zero,
      child: Column(mainAxisSize: MainAxisSize.min, children: items),
    );
  }
}

/// Standard row: icon tile, title + subtitle, trailing.
class NfRow extends StatelessWidget {
  const NfRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.chevron,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.titleStyle,
    this.subtitleMaxLines = 2,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? chevron;
  final EdgeInsets padding;
  final TextStyle? titleStyle;
  final int subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final showChevron = chevron ?? (onTap != null && trailing == null);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 13)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: titleStyle ?? NfType.rowTitle()),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: subtitleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: NfType.meta(size: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            if (showChevron)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: KhidmahColors.inkMuted,
                  size: 22,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Toggle row with an amber switch.
class NfSwitchRow extends StatelessWidget {
  const NfSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = KhidmahTone.violet,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final KhidmahTone tone;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return NfRow(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      leading: icon == null
          ? null
          : NfIconTile(icon: icon!, tone: tone, size: 38),
      title: title,
      subtitle: subtitle,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      chevron: false,
      trailing: Semantics(
        toggled: value,
        label: title,
        child: Switch(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// Rounded-square tile holding an icon in a tone pair.
class NfIconTile extends StatelessWidget {
  const NfIconTile({
    super.key,
    required this.icon,
    this.tone = KhidmahTone.violet,
    this.size = 42,
    this.iconSize,
    this.radius,
  });
  final IconData icon;
  final KhidmahTone tone;
  final double size;
  final double? iconSize;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: BorderRadius.circular(radius ?? size * .31),
      ),
      child: Icon(icon, size: iconSize ?? size * .48, color: tone.strong),
    );
  }
}

/// Date block: "THU / 11".
class NfDateBlock extends StatelessWidget {
  const NfDateBlock({super.key, required this.date, this.dark = false});
  final DateTime date;
  final bool dark;

  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 56,
      decoration: BoxDecoration(
        color: dark ? KhidmahColors.night : KhidmahColors.violetSoft,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _days[date.weekday - 1],
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.05,
              color: dark ? KhidmahColors.lavender : KhidmahColors.inkMuted,
            ),
          ),
          Text(
            '${date.day}',
            style: GoogleFonts.outfit(
              fontSize: 21,
              height: 1.05,
              fontWeight: FontWeight.w700,
              color: dark ? Colors.white : KhidmahColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Tags, chips, pills
// ════════════════════════════════════════════════════════════════════════

/// Uppercase status tag (CONFIRMED, SAT 6 AM…).
class NfTag extends StatelessWidget {
  const NfTag({
    super.key,
    required this.label,
    this.tone = KhidmahTone.amber,
    this.icon,
  });
  final String label;
  final KhidmahTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: tone.strong),
            const SizedBox(width: 4),
          ],
          Text(
            label.toUpperCase(),
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: .44,
              color: tone == KhidmahTone.night ? Colors.white : tone.strong,
            ),
          ),
        ],
      ),
    );
  }
}

/// "+250 pts" pill.
class NfPointsPill extends StatelessWidget {
  const NfPointsPill({
    super.key,
    required this.points,
    this.solid = false,
    this.prefix = '+',
  });
  final num points;
  final bool solid;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: solid ? 28 : 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: solid ? KhidmahColors.amber : KhidmahColors.amberSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (solid) ...[
            const Icon(
              Icons.auto_awesome,
              size: 14,
              color: KhidmahColors.onAmber,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            '$prefix${_fmt(points)} pts',
            style: GoogleFonts.outfit(
              fontSize: solid ? 12.5 : 12,
              fontWeight: FontWeight.w800,
              color: KhidmahColors.onAmber,
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(num n) {
    final s = n.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

/// Translucent info pill used on dark heroes ("Thu, 11 June").
class NfGlassPill extends StatelessWidget {
  const NfGlassPill({
    super.key,
    required this.label,
    this.icon,
    this.height = 34,
    this.color = Colors.white,
  });
  final String label;
  final IconData? icon;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: .14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Selectable filter chip.
class NfChip extends StatelessWidget {
  const NfChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.dark = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Chip sits on a night surface.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final Color bg, fg, border;
    if (dark) {
      bg = selected ? KhidmahColors.amber : Colors.white.withValues(alpha: .06);
      fg = selected ? KhidmahColors.onAmber : Colors.white;
      border = selected
          ? KhidmahColors.amber
          : Colors.white.withValues(alpha: .18);
    } else {
      bg = selected ? KhidmahColors.night : Colors.white;
      fg = selected ? Colors.white : KhidmahColors.inkMuted;
      border = selected ? KhidmahColors.night : KhidmahColors.line;
    }
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: BorderSide(color: border, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrolling chip row that bleeds to the screen edges.
/// The selected pill scrolls into view when Next or Previous changes it.
class NfChipBar extends StatefulWidget {
  const NfChipBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final EdgeInsets padding;

  @override
  State<NfChipBar> createState() => _NfChipBarState();
}

class _NfChipBarState extends State<NfChipBar> {
  final _keys = <int, GlobalKey>{};

  GlobalKey _keyFor(int index) => _keys.putIfAbsent(index, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void didUpdateWidget(covariant NfChipBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected ||
        oldWidget.labels.length != widget.labels.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  void _revealSelected() {
    if (!mounted || widget.labels.isEmpty) return;
    final index = widget.selected.clamp(0, widget.labels.length - 1);
    final chipContext = _keyFor(index).currentContext;
    if (chipContext == null) return;
    Scrollable.ensureVisible(
      chipContext,
      alignment: 0.35,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: widget.padding,
        child: Row(
          children: [
            for (var i = 0; i < widget.labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              KeyedSubtree(
                key: _keyFor(i),
                child: NfChip(
                  label: widget.labels[i],
                  selected: i == widget.selected,
                  onTap: () => widget.onSelected(i),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Segmented tabs (white track, night thumb).
class NfSegmented extends StatelessWidget {
  const NfSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.dark = false,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: .08) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: .12)
              : KhidmahColors.line,
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected
                          ? (dark ? KhidmahColors.amber : KhidmahColors.night)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: i == selected
                            ? (dark ? KhidmahColors.onAmber : Colors.white)
                            : (dark
                                  ? KhidmahColors.lavender
                                  : KhidmahColors.inkMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Section headings
// ════════════════════════════════════════════════════════════════════════

class NfSectionHeader extends StatelessWidget {
  const NfSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.only(top: 24, bottom: 12),
    this.dark = false,
  });
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets padding;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: NfType.h2(color: dark ? Colors.white : KhidmahColors.ink),
            ),
          ),
          if (actionLabel != null && onAction != null)
            NfLink(
              label: actionLabel!,
              onTap: onAction!,
              color: dark ? KhidmahColors.amber : KhidmahColors.violet,
            ),
        ],
      ),
    );
  }
}

class NfOverline extends StatelessWidget {
  const NfOverline(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(2, 22, 2, 10),
    this.color = KhidmahColors.inkMuted,
  });
  final String text;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(text.toUpperCase(), style: NfType.overline(color: color)),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Inputs
// ════════════════════════════════════════════════════════════════════════

class NfSearchField extends StatelessWidget {
  const NfSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.height = 52,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KhidmahColors.line, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            color: KhidmahColors.inkMuted,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: KhidmahColors.ink,
              ),
              decoration: InputDecoration(
                hintText: hint,
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, _) => v.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear search',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: KhidmahColors.inkMuted,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Labelled text field. Set [dark] on night surfaces (auth screens).
class NfField extends StatelessWidget {
  const NfField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.dark = false,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.trailing,
    this.maxLines = 1,
    this.maxLength,
    this.autofillHints,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final bool dark;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final Widget? trailing;
  final int maxLines;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : KhidmahColors.ink;
    final sub = dark ? KhidmahColors.lavender : KhidmahColors.inkMuted;
    final fill = dark ? Colors.white.withValues(alpha: .06) : Colors.white;
    final border = dark
        ? Colors.white.withValues(alpha: .18)
        : KhidmahColors.line;
    final focus = dark ? KhidmahColors.amber : KhidmahColors.violet;
    OutlineInputBorder ob(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: 1.5),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: NfType.label(color: sub)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          maxLines: obscure ? 1 : maxLines,
          minLines: maxLines > 1 ? 3 : null,
          maxLength: maxLength,
          autofillHints: autofillHints,
          onFieldSubmitted: onSubmitted,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          textCapitalization: textCapitalization,
          cursorColor: focus,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: maxLines > 1 ? FontWeight.w500 : FontWeight.w600,
            color: fg,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(
              color: dark
                  ? sub.withValues(alpha: .8)
                  : KhidmahColors.placeholder,
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: fill,
            counterStyle: NfType.meta(size: 12, color: sub),
            prefixIcon: icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: Icon(icon, size: 20, color: sub),
                  ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            suffixIcon: trailing,
            contentPadding: EdgeInsets.fromLTRB(
              icon == null ? 15 : 0,
              17,
              12,
              17,
            ),
            border: ob(border),
            enabledBorder: ob(border),
            disabledBorder: ob(border.withValues(alpha: .5)),
            focusedBorder: ob(focus),
            errorBorder: ob(
              dark ? const Color(0xFFFF8A80) : KhidmahColors.danger,
            ),
            focusedErrorBorder: ob(
              dark ? const Color(0xFFFF8A80) : KhidmahColors.danger,
            ),
            errorStyle: GoogleFonts.outfit(
              color: dark ? const Color(0xFFFF8A80) : KhidmahColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// Avatars, progress, misc
// ════════════════════════════════════════════════════════════════════════

class NfAvatar extends StatelessWidget {
  const NfAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.imageUrl,
    this.tone,
    this.ring,
  });
  final String name;
  final double size;
  final String? imageUrl;
  final KhidmahTone? tone;
  final Color? ring;

  static const _cycle = [
    KhidmahTone.violet,
    KhidmahTone.amber,
    KhidmahTone.green,
    KhidmahTone.blue,
    KhidmahTone.rose,
  ];

  static KhidmahTone toneFor(String seed) {
    if (seed.isEmpty) return KhidmahTone.violet;
    final h = seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return _cycle[h % _cycle.length];
  }

  static String initialsOf(String name, {int max = 1}) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.map((p) => p[0].toUpperCase()).take(max).join();
    return letters.isEmpty ? '?' : letters;
  }

  @override
  Widget build(BuildContext context) {
    final t = tone ?? toneFor(name);
    final solidAmber = t == KhidmahTone.amber && tone != null;
    final bg = solidAmber ? KhidmahColors.amber : t.soft;
    final fg = solidAmber ? KhidmahColors.onAmber : t.strong;
    final initials = Text(
      initialsOf(name),
      style: GoogleFonts.outfit(
        fontSize: size * .4,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 3),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: imageUrl == null || imageUrl!.isEmpty
          ? initials
          : Image.network(
              imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => initials,
            ),
    );
  }
}

/// Overlapping avatars ("Fatima, Yusuf + 6 going").
class NfAvatarStack extends StatelessWidget {
  const NfAvatarStack({super.key, required this.names, this.size = 28});
  final List<String> names;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = names.take(3).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: size + (shown.length - 1) * size * .7,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * size * .7,
              child: NfAvatar(name: shown[i], size: size, ring: Colors.white),
            ),
        ],
      ),
    );
  }
}

class NfProgressBar extends StatelessWidget {
  const NfProgressBar({
    super.key,
    required this.value,
    this.color = KhidmahColors.amber,
    this.track = KhidmahColors.violetSoft,
    this.height = 6,
  });
  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track)),
            FractionallySizedBox(
              widthFactor: v,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Amber banner ("Ends 24 min before Maghrib").
class NfNotice extends StatelessWidget {
  const NfNotice({
    super.key,
    required this.text,
    this.icon = Icons.nights_stay_outlined,
    this.tone = KhidmahTone.amber,
  });
  final String text;
  final IconData icon;
  final KhidmahTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: tone.strong),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: tone.strong,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Khidmah mark: navy rounded square with orange hands cradling a white heart.
class NfLogo extends StatelessWidget {
  const NfLogo({super.key, this.size = 60});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A1635).withValues(alpha: .45),
            blurRadius: 28,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .22),
        child: Image.asset(
          'assets/khidmah-icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// Big ring with an icon in the middle, used on success screens.
class NfSuccessBadge extends StatelessWidget {
  const NfSuccessBadge({
    super.key,
    this.icon = Icons.check_rounded,
    this.size = 120,
  });
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.5,
      height: size * 1.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.5,
            height: size * 1.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .07)),
            ),
          ),
          Container(
            width: size * 1.2,
            height: size * 1.2,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: KhidmahColors.nightRaised,
            ),
          ),
          Container(
            width: size * .72,
            height: size * .72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: KhidmahColors.amber,
              boxShadow: [
                BoxShadow(
                  color: KhidmahColors.amber.withValues(alpha: .5),
                  blurRadius: 30,
                  spreadRadius: -6,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(icon, size: size * .38, color: KhidmahColors.onAmber),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// States
// ════════════════════════════════════════════════════════════════════════

class NfEmpty extends StatelessWidget {
  const NfEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return NfCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      child: Column(
        children: [
          NfIconTile(icon: icon, tone: KhidmahTone.violet, size: 52),
          const SizedBox(height: 14),
          Text(title, style: NfType.title(), textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: NfType.meta(size: 13.5),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            NfButton(
              label: actionLabel!,
              onPressed: onAction,
              style: NfButtonStyle.night,
              height: 46,
              fontSize: 14.5,
            ),
          ],
        ],
      ),
    );
  }
}

class NfLoading extends StatelessWidget {
  const NfLoading({super.key, this.padding = const EdgeInsets.all(40)});
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            color: KhidmahColors.night,
          ),
        ),
      ),
    );
  }
}

class NfError extends StatelessWidget {
  const NfError({super.key, required this.onRetry, this.message});
  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return NfEmpty(
      icon: Icons.cloud_off_rounded,
      title: 'Couldn’t load this',
      message: message ?? 'Check your connection and try again.',
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

/// Grab handle + title row for bottom sheets.
class NfSheetHeader extends StatelessWidget {
  const NfSheetHeader({
    super.key,
    required this.title,
    this.trailing,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            decoration: BoxDecoration(
              color: KhidmahColors.line,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(title, style: NfType.h1().copyWith(fontSize: 24)),
            ),
            ?trailing,
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: NfType.meta(size: 14)),
        ],
      ],
    );
  }
}

/// Shows a themed snackbar.
void nfToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? KhidmahColors.danger : KhidmahColors.night,
      ),
    );
}

/// Formats 1234 → "1,234".
String nfNumber(num n) => NfPointsPill._fmt(n);

// ════════════════════════════════════════════════════════════════════════
// Sheets, selects, fixed bars
// ════════════════════════════════════════════════════════════════════════

/// Opens a Nightfall bottom sheet above the floating nav (root navigator),
/// lifted over the keyboard and clear of the gesture bar.
Future<T?> showNfSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: isDismissible,
    backgroundColor: KhidmahColors.page,
    barrierColor: KhidmahColors.night.withValues(alpha: .5),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .92,
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(top: false, child: builder(ctx)),
    ),
  );
}

/// Scrollable sheet body: grab handle + title, then [children] with
/// 20px gutters, and an optional pinned [footer] (primary action).
class NfSheetBody extends StatelessWidget {
  const NfSheetBody({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
    this.footer,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: NfSheetHeader(
            title: title,
            subtitle: subtitle,
            trailing: trailing,
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
        if (footer != null)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: KhidmahColors.line)),
            ),
            child: footer,
          ),
      ],
    );
  }
}

/// Replacement for dropdowns: a field that opens a Nightfall option sheet.
class NfSelectField<T> extends StatelessWidget {
  const NfSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint = 'Select',
    this.icon,
  });

  final String label;
  final T? value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String hint;
  final IconData? icon;

  String? get _selectedLabel {
    for (final (v, l) in options) {
      if (v == value) return l;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showNfSheet<(T,)>(
      context,
      builder: (ctx) => NfSheetBody(
        title: label,
        children: [
          NfListCard(
            children: [
              for (final (v, l) in options)
                NfRow(
                  title: l,
                  chevron: false,
                  trailing: v == value
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: KhidmahColors.violet,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop((v,)),
                ),
            ],
          ),
        ],
      ),
    );
    if (picked != null) onChanged(picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: NfType.label()),
        const SizedBox(height: 6),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: KhidmahColors.line, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _open(context),
            child: SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: KhidmahColors.inkMuted),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        selected ?? hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: NfType.body(
                          color: selected == null
                              ? KhidmahColors.placeholder
                              : KhidmahColors.ink,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: KhidmahColors.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fixed white top bar (chat, detail screens): back circle, title block,
/// trailing actions. Sits under the status bar.
class NfAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NfAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.onBack,
    this.actions = const [],
  });
  final String? title;
  final Widget? titleWidget;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(14, top + 8, 14, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: KhidmahColors.line)),
        ),
        child: Row(
          children: [
            NfCircleButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child:
                  titleWidget ??
                  Text(
                    title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NfType.title(size: 17),
                  ),
            ),
            for (final a in actions) ...[const SizedBox(width: 8), a],
          ],
        ),
      ),
    );
  }
}
