import 'package:material_ui/material_ui.dart';

class VelaColors {
  static const bg = Color(0xFF0A0B10);
  static const bgSoft = Color(0xFF0F1118);
  static const surface = Color(0xFF14161D);
  static const surface2 = Color(0xFF1B1E27);
  static const surface3 = Color(0xFF232733);
  static const text = Color(0xFFF4EEE6);
  static const textDim = Color(0xFFD6CFC7);
  static const muted = Color(0xFF9A96A0);
  static const faint = Color(0xFF6F6B77);
  static const accent = Color(0xFFFF6B3D);
  static const accent2 = Color(0xFFFF8A5C);
  static const accentSoft = Color(0x29FF6B3D);
  static const gold = Color(0xFFFFD27A);
  static const green = Color(0xFF8BE0A8);
  static const blue = Color(0xFF6AA9FF);
  static const purple = Color(0xFF9F8CFF);
  static const pink = Color(0xFFFF7DA8);
  static const divider = Color(0x14FFFFFF);
  static const border = Color(0x1FFFFFFF);
}

ThemeData buildVelaTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: VelaColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: VelaColors.accent,
      onPrimary: Color(0xFF1B0A04),
      secondary: VelaColors.accent2,
      onSecondary: Color(0xFF1B0A04),
      surface: VelaColors.surface,
      onSurface: VelaColors.text,
      error: Color(0xFFFF6B6B),
      outline: VelaColors.border,
    ),
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: VelaColors.text, displayColor: VelaColors.text),
    dividerColor: VelaColors.divider,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: VelaColors.text,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: VelaColors.surface3,
      contentTextStyle: const TextStyle(color: VelaColors.text, fontSize: 13.5, fontWeight: FontWeight.w500),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VelaColors.surface2,
      hintStyle: const TextStyle(color: VelaColors.faint, fontSize: 14),
      labelStyle: const TextStyle(color: VelaColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelaColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: VelaColors.accent, width: 1.4),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? const Color(0xFF1B0A04) : VelaColors.muted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? VelaColors.accent : VelaColors.surface3),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: VelaColors.accent),
  );
}

const kPagePadding = EdgeInsets.symmetric(horizontal: 22);

TextStyle velaH1(BuildContext context) => const TextStyle(
      fontSize: 40,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.6,
      color: VelaColors.text,
    );

TextStyle velaH2(BuildContext context) => const TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      color: VelaColors.text,
    );

const velaMutedStyle = TextStyle(fontSize: 13, color: VelaColors.muted, height: 1.45);
const velaEyebrowStyle = TextStyle(
  fontSize: 11,
  letterSpacing: 2.2,
  fontWeight: FontWeight.w700,
  color: VelaColors.accent2,
);
