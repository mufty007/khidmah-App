import 'package:flutter/material.dart';

abstract final class KhidmahColors {
  static const primary = Color(0xFF140856);
  static const gold = Color(0xFFFAC066);
  static const scaffold = Color(0xFFF9FAFB);
  static const cardBorder = Color(0xFFE5E7EB);
  static const muted = Color(0xFF6B7280);
  static const emerald = Color(0xFF059669);
  static const emeraldLight = Color(0xFF10B981);
  static const amber = Color(0xFFD97706);

  // Discover page palette (mockup-specific)
  static const discoverBackground = Color(0xFFF5F5F9);

  /// Standard background for shell-tab and sub-pages.
  static const pageBackground = discoverBackground;
  static const discoverNavy = Color(0xFF2D264B);
  static const discoverOrange = Color(0xFFF9A825);
  static const discoverGreen = Color(0xFF2E7D32);
  static const discoverBadgeBg = Color(0xFFFDF2D0);
  static const discoverBadgeText = Color(0xFF6B4E2E);
  static const discoverTextMuted = Color(0xFF757575);

  // Auth screens (login/signup mockups)
  static const authDark = Color(0xFF1A1635);
  static const authNavy = Color(0xFF1D1B41);
  static const authSignupBg = Color(0xFFF8F8FB);
  static const authAccent = Color(0xFFFFB347);
  static const authMuted = Color(0xFF8E8CA3);
  static const authInputBorder = Color(0xFF3D385E);
  static const authInputFill = Color(0xFF231F45);
  static const authHeaderTile = Color(0xFF2A2652);

  // Home dashboard hero (mockup-specific)
  static const homeHeroBg = Color(0xFF2E235C);
  static const homeInsightBg = Color(0xFF3D3558);
  static const homeMutedOnDark = Color(0xFFB8B5CC);

  // Profile hub header (mockup-specific)
  static const profileHeroBg = Color(0xFF231F40);
  static const profileIconBg = Color(0xFFE8E7F2);
  static const profileProgressTrack = Color(0xFFE8E7F2);

  // Growth hub header (mockup-specific)
  static const growthHeroBg = Color(0xFF1C143F);
}
