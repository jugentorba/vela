import 'package:material_ui/material_ui.dart';

class VelaAccent {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;

  const VelaAccent({required this.id, required this.name, required this.primary, required this.secondary});
}

const kAccentPresets = <VelaAccent>[
  VelaAccent(id: 'ember', name: 'Ember', primary: Color(0xFFFF6B3D), secondary: Color(0xFFFF8A5C)),
  VelaAccent(id: 'ocean', name: 'Ocean', primary: Color(0xFF3BA7FF), secondary: Color(0xFF79C6FF)),
  VelaAccent(id: 'violet', name: 'Violet', primary: Color(0xFF9B7BFF), secondary: Color(0xFFBBA3FF)),
  VelaAccent(id: 'emerald', name: 'Emerald', primary: Color(0xFF2FBF8F), secondary: Color(0xFF7CE0C2)),
  VelaAccent(id: 'rose', name: 'Rose', primary: Color(0xFFFF5C8A), secondary: Color(0xFFFF8FB0)),
  VelaAccent(id: 'amber', name: 'Amber', primary: Color(0xFFF2B33D), secondary: Color(0xFFFFD27A)),
];

VelaAccent accentPresetById(String id) => kAccentPresets.firstWhere((a) => a.id == id, orElse: () => kAccentPresets.first);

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
  static const gold = Color(0xFFFFD27A);
  static const green = Color(0xFF8BE0A8);
  static const blue = Color(0xFF6AA9FF);
  static const purple = Color(0xFF9F8CFF);
  static const pink = Color(0xFFFF7DA8);
  static const divider = Color(0x14FFFFFF);
  static const border = Color(0x1FFFFFFF);

  static VelaAccent _active = kAccentPresets.first;

  static VelaAccent get activeAccent => _active;
  static Color get accent => _active.primary;
  static Color get accent2 => _active.secondary;
  /// Light accent tint for small labels (EPG "Now", UP NEXT, badges).
  static Color get accentText => Color.lerp(_active.secondary, Colors.white, 0.28)!;
  /// Even lighter accent tint for secondary highlights.
  static Color get accentSoft => Color.lerp(_active.secondary, Colors.white, 0.45)!;

  static void applyAccent(String id) {
    _active = accentPresetById(id);
  }
}

ThemeData buildVelaTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: VelaColors.bg,
    colorScheme: ColorScheme.dark(
      primary: VelaColors.accent,
      onPrimary: const Color(0xFF1B0A04),
      secondary: VelaColors.accent2,
      onSecondary: const Color(0xFF1B0A04),
      surface: VelaColors.surface,
      onSurface: VelaColors.text,
      error: const Color(0xFFFF6B6B),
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
        borderSide: BorderSide(color: VelaColors.accent, width: 1.4),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? const Color(0xFF1B0A04) : VelaColors.muted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? VelaColors.accent : VelaColors.surface3),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: VelaColors.accent),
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
TextStyle get velaEyebrowStyle => TextStyle(
      fontSize: 11,
      letterSpacing: 2.2,
      fontWeight: FontWeight.w700,
      color: VelaColors.accent2,
    );
