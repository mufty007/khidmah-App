import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

/// Central Outfit-based text styles for consistent UI across the app.
abstract final class KhidmahTypography {
  static TextStyle display({Color? color}) => GoogleFonts.outfit(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: color ?? KhidmahColors.primary,
      );

  static TextStyle title({Color? color}) => GoogleFonts.outfit(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: color ?? KhidmahColors.primary,
      );

  static TextStyle subtitle({Color? color}) => GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: color ?? KhidmahColors.muted,
        height: 1.4,
      );

  static TextStyle body({Color? color, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: weight,
        color: color,
      );

  static TextStyle label({Color? color}) => GoogleFonts.outfit(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: color ?? KhidmahColors.muted,
      );

  static TextStyle chip({Color? color, bool selected = false}) =>
      GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: color ?? (selected ? Colors.white : KhidmahColors.muted),
      );
}
