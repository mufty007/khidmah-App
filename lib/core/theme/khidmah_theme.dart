import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khidmah/core/theme/khidmah_colors.dart';

abstract final class KhidmahTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KhidmahColors.night,
        primary: KhidmahColors.night,
        onPrimary: Colors.white,
        secondary: KhidmahColors.amber,
        onSecondary: KhidmahColors.onAmber,
        surface: KhidmahColors.card,
        onSurface: KhidmahColors.ink,
        error: KhidmahColors.danger,
      ),
      scaffoldBackgroundColor: KhidmahColors.page,
      fontFamily: GoogleFonts.outfit().fontFamily,
    );

    final textTheme = GoogleFonts.outfitTextTheme(
      base.textTheme,
    ).apply(bodyColor: KhidmahColors.ink, displayColor: KhidmahColors.ink);

    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );

    return base.copyWith(
      // Android's default fade-through transition paints a white layer
      // between pages, which flashes against the lavender and night pages.
      // Slide pages in opaque instead (also gives swipe-from-edge to go back).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: KhidmahColors.page,
        foregroundColor: KhidmahColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: KhidmahColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: KhidmahColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: KhidmahColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KhidmahColors.amber,
          foregroundColor: KhidmahColors.onAmber,
          disabledBackgroundColor: KhidmahColors.amber.withValues(alpha: 0.45),
          disabledForegroundColor: KhidmahColors.onAmber.withValues(alpha: 0.6),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: pill,
          textStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KhidmahColors.night,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KhidmahColors.ink,
          backgroundColor: KhidmahColors.card,
          side: const BorderSide(color: KhidmahColors.line, width: 1.5),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: pill,
          textStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KhidmahColors.violet,
          textStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KhidmahColors.card,
        hintStyle: GoogleFonts.outfit(
          color: KhidmahColors.placeholder,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: GoogleFonts.outfit(color: KhidmahColors.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KhidmahColors.line, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KhidmahColors.line, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KhidmahColors.violet, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: KhidmahColors.danger, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: GoogleFonts.outfit(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        side: const BorderSide(color: KhidmahColors.line),
        shape: const StadiumBorder(),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: GoogleFonts.outfit(
          fontWeight: FontWeight.w700,
          fontSize: 14.5,
          color: KhidmahColors.ink,
        ),
        subtitleTextStyle: GoogleFonts.outfit(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: KhidmahColors.inkMuted,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? KhidmahColors.amber
              : KhidmahColors.line,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? KhidmahColors.night
              : Colors.transparent,
        ),
        side: const BorderSide(color: KhidmahColors.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: KhidmahColors.amber,
        linearTrackColor: KhidmahColors.violetSoft,
      ),
      dividerTheme: const DividerThemeData(
        color: KhidmahColors.line,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KhidmahColors.page,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KhidmahColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: KhidmahColors.ink,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KhidmahColors.night,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentTextStyle: GoogleFonts.outfit(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      canvasColor: Colors.white,
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shadowColor: const Color(0x401A1333),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: KhidmahColors.line),
        ),
        textStyle: GoogleFonts.outfit(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: KhidmahColors.ink,
        ),
      ),
      menuTheme: const MenuThemeData(style: _menuStyle),
      dropdownMenuTheme: const DropdownMenuThemeData(menuStyle: _menuStyle),
      tabBarTheme: TabBarThemeData(
        labelColor: KhidmahColors.ink,
        unselectedLabelColor: KhidmahColors.inkMuted,
        indicatorColor: KhidmahColors.amber,
        labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
      ),
    );
  }
}

const _menuStyle = MenuStyle(
  backgroundColor: WidgetStatePropertyAll(Colors.white),
  surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
  elevation: WidgetStatePropertyAll(10),
  shadowColor: WidgetStatePropertyAll(Color(0x401A1333)),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
      side: BorderSide(color: KhidmahColors.line),
    ),
  ),
);
