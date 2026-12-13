import 'package:flutter/material.dart';

/// "Nightfall" palette — deep night navy, warm amber, soft lavender.
///
/// New UI should use the semantic tokens in the first block. The legacy
/// names further down are kept so older widgets keep compiling, and they
/// now resolve to the closest Nightfall token.
abstract final class KhidmahColors {
  // ── Core surfaces ────────────────────────────────────────────────────
  /// Hero / dark surfaces (headers, nav bar, dark cards).
  static const night = Color(0xFF1C1538);

  /// Raised card on a [night] surface.
  static const nightRaised = Color(0xFF261D4D);

  /// Light page background.
  static const page = Color(0xFFF5F3FA);

  /// Card surface on light pages.
  static const card = Color(0xFFFFFFFF);

  /// Hairline border on light surfaces.
  static const line = Color(0xFFE7E3F1);

  // ── Text ─────────────────────────────────────────────────────────────
  static const ink = Color(0xFF1A1333);
  static const inkMuted = Color(0xFF5F5878);
  static const placeholder = Color(0xFF6F6889);

  /// Secondary text on [night].
  static const lavender = Color(0xFFB9AEEA);

  // ── Accents ──────────────────────────────────────────────────────────
  static const amber = Color(0xFFFFB23E);
  static const onAmber = Color(0xFF3A2A00);
  static const amberSoft = Color(0xFFFDF0D6);

  static const violet = Color(0xFF5643B0);
  static const violetSoft = Color(0xFFEEEBFA);

  static const green = Color(0xFF16744A);
  static const greenSoft = Color(0xFFE1F3EA);
  static const live = Color(0xFF3DDC97);

  static const blue = Color(0xFF1F4E8C);
  static const blueSoft = Color(0xFFE3EDFA);

  static const rose = Color(0xFF8C2350);
  static const roseSoft = Color(0xFFFBE6EE);

  static const danger = Color(0xFFB3261E);
  static const dangerSoft = Color(0xFFFCE8E6);

  // ── Legacy aliases (resolve to Nightfall) ────────────────────────────
  static const primary = night;
  static const gold = amber;
  static const scaffold = page;
  static const cardBorder = line;
  static const muted = inkMuted;
  static const emerald = green;
  static const emeraldLight = live;

  static const discoverBackground = page;
  static const pageBackground = page;
  static const discoverNavy = ink;
  static const discoverOrange = amber;
  static const discoverGreen = green;
  static const discoverBadgeBg = amberSoft;
  static const discoverBadgeText = onAmber;
  static const discoverTextMuted = inkMuted;

  static const authDark = night;
  static const authNavy = night;
  static const authSignupBg = page;
  static const authAccent = amber;
  static const authMuted = lavender;
  static const authInputBorder = Color(0x2EFFFFFF);
  static const authInputFill = Color(0x0FFFFFFF);
  static const authHeaderTile = nightRaised;

  static const homeHeroBg = night;
  static const homeInsightBg = nightRaised;
  static const homeMutedOnDark = lavender;

  static const profileHeroBg = night;
  static const profileIconBg = violetSoft;
  static const profileProgressTrack = violetSoft;

  static const growthHeroBg = night;
}

/// Soft background + strong foreground pairs used for icon tiles and tags.
enum KhidmahTone { amber, violet, green, blue, rose, night, neutral }

extension KhidmahToneColors on KhidmahTone {
  Color get soft => switch (this) {
        KhidmahTone.amber => KhidmahColors.amberSoft,
        KhidmahTone.violet => KhidmahColors.violetSoft,
        KhidmahTone.green => KhidmahColors.greenSoft,
        KhidmahTone.blue => KhidmahColors.blueSoft,
        KhidmahTone.rose => KhidmahColors.roseSoft,
        KhidmahTone.night => KhidmahColors.night,
        KhidmahTone.neutral => KhidmahColors.page,
      };

  Color get strong => switch (this) {
        KhidmahTone.amber => KhidmahColors.onAmber,
        KhidmahTone.violet => KhidmahColors.violet,
        KhidmahTone.green => KhidmahColors.green,
        KhidmahTone.blue => KhidmahColors.blue,
        KhidmahTone.rose => KhidmahColors.rose,
        KhidmahTone.night => KhidmahColors.amber,
        KhidmahTone.neutral => KhidmahColors.inkMuted,
      };
}

/// Shared card shadow from the design: a hairline lift plus a soft drop.
const khidmahCardShadow = [
  BoxShadow(color: Color(0x0D1A1333), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(
    color: Color(0x2E1A1333),
    blurRadius: 24,
    spreadRadius: -14,
    offset: Offset(0, 10),
  ),
];
