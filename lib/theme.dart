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

/// App-wide appearance mode. Dark is the default; AMOLED uses true-black
/// surfaces; Light switches to an ink-on-paper palette.
enum VelaThemeMode {
  dark('dark', 'Dark'),
  amoled('amoled', 'AMOLED'),
  light('light', 'Light');

  final String id;
  final String label;
  const VelaThemeMode(this.id, this.label);

  static const ids = ['dark', 'amoled', 'light'];

  static VelaThemeMode fromId(String? id) => values.firstWhere((m) => m.id == id, orElse: () => VelaThemeMode.dark);
}

class _VelaPalette {
  const _VelaPalette({
    required this.bg,
    required this.bgSoft,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.text,
    required this.textDim,
    required this.muted,
    required this.faint,
    required this.gold,
    required this.green,
    required this.blue,
    required this.purple,
    required this.pink,
    required this.divider,
    required this.border,
  });

  final Color bg;
  final Color bgSoft;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color text;
  final Color textDim;
  final Color muted;
  final Color faint;
  final Color gold;
  final Color green;
  final Color blue;
  final Color purple;
  final Color pink;
  final Color divider;
  final Color border;
}

const _darkPalette = _VelaPalette(
  bg: Color(0xFF0A0B10),
  bgSoft: Color(0xFF0F1118),
  surface: Color(0xFF14161D),
  surface2: Color(0xFF1B1E27),
  surface3: Color(0xFF232733),
  text: Color(0xFFF4EEE6),
  textDim: Color(0xFFD6CFC7),
  muted: Color(0xFFA3A0AA),
  faint: Color(0xFF88848F),
  gold: Color(0xFFFFD27A),
  green: Color(0xFF8BE0A8),
  blue: Color(0xFF6AA9FF),
  purple: Color(0xFF9F8CFF),
  pink: Color(0xFFFF7DA8),
  divider: Color(0x14FFFFFF),
  border: Color(0x1FFFFFFF),
);

const _amoledPalette = _VelaPalette(
  bg: Color(0xFF000000),
  bgSoft: Color(0xFF040406),
  surface: Color(0xFF0B0B0F),
  surface2: Color(0xFF141419),
  surface3: Color(0xFF1E1E26),
  text: Color(0xFFF7F3EE),
  textDim: Color(0xFFDBD5CE),
  muted: Color(0xFFA6A2AC),
  faint: Color(0xFF88848F),
  gold: Color(0xFFFFD27A),
  green: Color(0xFF8BE0A8),
  blue: Color(0xFF6AA9FF),
  purple: Color(0xFF9F8CFF),
  pink: Color(0xFFFF7DA8),
  divider: Color(0x16FFFFFF),
  border: Color(0x24FFFFFF),
);

const _lightPalette = _VelaPalette(
  bg: Color(0xFFF5F2ED),
  bgSoft: Color(0xFFECE8E1),
  surface: Color(0xFFFFFFFF),
  surface2: Color(0xFFF1EEE8),
  surface3: Color(0xFFE3DED5),
  text: Color(0xFF1A1B22),
  textDim: Color(0xFF33343E),
  muted: Color(0xFF55525C),
  faint: Color(0xFF6A6672),
  gold: Color(0xFFA66A08),
  green: Color(0xFF1D8752),
  blue: Color(0xFF2C6BCB),
  purple: Color(0xFF5F4DC4),
  pink: Color(0xFFC93F71),
  divider: Color(0x14000000),
  border: Color(0x1F000000),
);

class VelaColors {
  static VelaThemeMode _mode = VelaThemeMode.dark;
  static VelaAccent _active = kAccentPresets.first;

  static VelaThemeMode get mode => _mode;
  static bool get isLight => _mode == VelaThemeMode.light;
  static bool get isAmoled => _mode == VelaThemeMode.amoled;
  static _VelaPalette get _p {
    switch (_mode) {
      case VelaThemeMode.amoled:
        return _amoledPalette;
      case VelaThemeMode.light:
        return _lightPalette;
      case VelaThemeMode.dark:
        return _darkPalette;
    }
  }

  static Color get bg => _p.bg;
  static Color get bgSoft => _p.bgSoft;
  static Color get surface => _p.surface;
  static Color get surface2 => _p.surface2;
  static Color get surface3 => _p.surface3;
  static Color get text => _p.text;
  static Color get textDim => _p.textDim;
  static Color get muted => _p.muted;
  static Color get faint => _p.faint;
  static Color get gold => _p.gold;
  static Color get green => _p.green;
  static Color get blue => _p.blue;
  static Color get purple => _p.purple;
  static Color get pink => _p.pink;
  static Color get divider => _p.divider;
  static Color get border => _p.border;

  static VelaAccent get activeAccent => _active;
  static Color get accent => _active.primary;
  /// Secondary accent. Slightly darkened in light mode so labels on light
  /// surfaces keep their contrast.
  static Color get accent2 => isLight ? Color.lerp(_active.secondary, Colors.black, 0.5)! : _active.secondary;
  /// Light accent tint for small labels (EPG "Now", UP NEXT, badges).
  static Color get accentText => isLight
      ? Color.lerp(_active.primary, Colors.black, 0.48)!
      : Color.lerp(_active.secondary, Colors.white, 0.28)!;
  /// Even lighter accent tint for secondary highlights.
  static Color get accentSoft => isLight
      ? Color.lerp(_active.primary, Colors.black, 0.1)!
      : Color.lerp(_active.secondary, Colors.white, 0.45)!;

  /// Text/icon color used on top of accent-colored fills.
  static const Color onAccent = Color(0xFF1B0A04);

  /// Destructive / error accents that stay legible on both dark and light
  /// surfaces.
  static Color get danger => isLight ? const Color(0xFFC0392B) : const Color(0xFFFF6B6B);
  static Color get dangerText => isLight ? const Color(0xFFB3261E) : const Color(0xFFFF9B9B);
  static Color get dangerSoft => isLight ? const Color(0xFFB3261E) : const Color(0xFFFF8A8A);
  static Color get positive => isLight ? const Color(0xFF1D8752) : const Color(0xFF8FE3C0);
  static Color get info => isLight ? const Color(0xFF2C6BCB) : const Color(0xFF9CC4FF);

  /// Translucent overlay tint for cards, chips and hairline borders: white in
  /// dark/AMOLED modes, ink in light mode (slightly stronger so subtle tints
  /// stay visible on paper-like surfaces).
  static Color tint(double alpha) {
    final a = (isLight ? alpha * 1.35 : alpha).clamp(0.0, 1.0);
    return (isLight ? Colors.black : Colors.white).withValues(alpha: a);
  }

  static void applyAccent(String id) {
    _active = accentPresetById(id);
  }

  static void applyTheme(String id) {
    _mode = VelaThemeMode.fromId(id);
  }
}

ThemeData buildVelaTheme() {
  final light = VelaColors.isLight;
  final base = ThemeData(
    brightness: light ? Brightness.light : Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: VelaColors.bg,
    canvasColor: VelaColors.bg,
    colorScheme: (light ? ColorScheme.light() : ColorScheme.dark()).copyWith(
      primary: VelaColors.accent,
      onPrimary: VelaColors.onAccent,
      secondary: VelaColors.accent2,
      onSecondary: VelaColors.onAccent,
      surface: VelaColors.surface,
      onSurface: VelaColors.text,
      error: light ? const Color(0xFFC0392B) : const Color(0xFFFF6B6B),
      outline: VelaColors.border,
    ),
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
  );
  return base.copyWith(
    // Visible keyboard focus ring colour on top of Material controls.
    focusColor: VelaColors.accent.withValues(alpha: 0.28),
    textTheme: base.textTheme.apply(bodyColor: VelaColors.text, displayColor: VelaColors.text),
    dividerColor: VelaColors.divider,
    iconTheme: IconThemeData(color: VelaColors.text),
    appBarTheme: AppBarTheme(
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
      contentTextStyle: TextStyle(color: VelaColors.text, fontSize: 13.5, fontWeight: FontWeight.w500),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VelaColors.surface2,
      hintStyle: TextStyle(color: VelaColors.faint, fontSize: 14),
      labelStyle: TextStyle(color: VelaColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: VelaColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: VelaColors.accent, width: 1.4),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? VelaColors.onAccent : VelaColors.muted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? VelaColors.accent : VelaColors.surface3),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: VelaColors.accent),
  );
}

const kPagePadding = EdgeInsets.symmetric(horizontal: 22);

TextStyle velaH1(BuildContext context) => TextStyle(
      fontSize: 40,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.6,
      color: VelaColors.text,
    );

TextStyle velaH2(BuildContext context) => TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      color: VelaColors.text,
    );

TextStyle get velaMutedStyle => TextStyle(fontSize: 13, color: VelaColors.muted, height: 1.45);
TextStyle get velaEyebrowStyle => TextStyle(
      fontSize: 11,
      letterSpacing: 2.2,
      fontWeight: FontWeight.w700,
      color: VelaColors.accent2,
    );
