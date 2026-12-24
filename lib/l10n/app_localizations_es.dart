// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppL10nEs extends AppL10n {
  AppL10nEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navLiveTv => 'TV en vivo';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get sectionAccount => 'Cuenta';

  @override
  String get sectionSync => 'Sincronización';

  @override
  String get sectionSources => 'Fuentes';

  @override
  String get sectionCustomization => 'Personalización';

  @override
  String get sectionPlayback => 'Reproducción';

  @override
  String get sectionLegal => 'Legal';

  @override
  String get sectionAbout => 'Acerca de';

  @override
  String get settingsProfiles => 'Perfiles';

  @override
  String get settingsHomeLayout => 'Inicio, pósters y secciones';

  @override
  String get settingsAccentColor => 'Color de acento';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageSheetTitle => 'Idioma';

  @override
  String get languageSheetSubtitle => 'Elige el idioma de la interfaz de Vela.';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get languageSheetNote =>
      'El español cubre la navegación, los ajustes y la pantalla de bloqueo; el resto de pantallas sigue en inglés por ahora.';

  @override
  String get languageSystemDesc =>
      'Sigue el idioma de tu dispositivo (English o Español).';

  @override
  String get languageEnDesc => 'Usar Vela en inglés.';

  @override
  String get languageEsDesc => 'Usar Vela en español.';

  @override
  String get lockTitle => 'Este perfil está bloqueado';

  @override
  String lockPrompt(String name) {
    return 'Introduce el PIN de 4 dígitos para ver contenido como $name.';
  }

  @override
  String get lockPinRequired => 'Introduce tu PIN de 4 dígitos.';

  @override
  String get lockWrongPin => 'PIN incorrecto. Inténtalo de nuevo.';

  @override
  String lockCooldown(int seconds) {
    return 'Demasiados intentos. Inténtalo de nuevo en $seconds s.';
  }

  @override
  String get lockUnlock => 'Desbloquear';

  @override
  String get lockChecking => 'Comprobando…';

  @override
  String get lockBiometric => 'Desbloquear con biometría';

  @override
  String get lockWaitingBiometric => 'Esperando biometría…';

  @override
  String get lockForgotPasswordPin =>
      '¿Olvidaste el PIN? Restablécelo con la contraseña de la cuenta';

  @override
  String get lockForgotBoth =>
      '¿Olvidaste el PIN y la contraseña? Recupera el acceso con el correo de la cuenta';

  @override
  String get lockForgotThisPin =>
      '¿Olvidaste este PIN? Ve a Main para restablecerlo';

  @override
  String get lockNotYou => '¿No eres tú? Cierra sesión';

  @override
  String get bioCancelled => 'Desbloqueo biométrico cancelado. Usa tu PIN.';

  @override
  String get bioLockedOut => 'La biometría está bloqueada. Usa tu PIN.';

  @override
  String get bioUnavailable =>
      'La biometría no está disponible ahora. Usa tu PIN.';

  @override
  String get bioFailed => 'No se pudo desbloquear con biometría. Usa tu PIN.';

  @override
  String get bioError => 'No se pudo usar la biometría. Usa tu PIN.';
}
