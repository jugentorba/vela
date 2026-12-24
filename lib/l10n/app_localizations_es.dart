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
      'El español cubre la navegación, el inicio de sesión y la bienvenida, los ajustes, los perfiles y la pantalla de bloqueo; el resto de pantallas sigue en inglés por ahora.';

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

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get commonBack => 'Atrás';

  @override
  String get authGenericError => 'Algo salió mal. Inténtalo de nuevo.';

  @override
  String get authHeadlineCreate => 'Crea tu\ncuenta.';

  @override
  String get authHeadlineSignIn => 'Bienvenido\nde nuevo.';

  @override
  String get authLeadCreate =>
      'Una sola cuenta mantiene juntas tus fuentes, tu biblioteca y tu progreso: inicia sesión antes de añadir contenido.';

  @override
  String get authLeadSignIn =>
      'Inicia sesión para abrir tu biblioteca, tus fuentes y tu progreso.';

  @override
  String get authEyebrow => 'CUENTA';

  @override
  String get authName => 'Nombre (opcional)';

  @override
  String get authEmail => 'Correo electrónico';

  @override
  String get authPassword => 'Contraseña';

  @override
  String get authPasswordHelper => 'Al menos 8 caracteres';

  @override
  String get authShowPassword => 'Mostrar contraseña';

  @override
  String get authHidePassword => 'Ocultar contraseña';

  @override
  String get authCreateAccount => 'Crear cuenta';

  @override
  String get authSignIn => 'Iniciar sesión';

  @override
  String get authForgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get authLocalFirst =>
      'Local primero: esta cuenta se guarda solo en este dispositivo. La sincronización cifrada en la nube llegará en una próxima actualización.';

  @override
  String get authAgreePrefix => 'Al continuar, aceptas nuestros';

  @override
  String get authTerms => 'Términos';

  @override
  String get authPrivacy => 'Política de Privacidad';

  @override
  String get resetTitle => 'Restablecer contraseña de la cuenta';

  @override
  String get resetBody =>
      'Introduce el correo de la cuenta en este dispositivo y elige una nueva contraseña. La recuperación es local: en esta versión no se envía ningún correo.';

  @override
  String get resetEmail => 'Correo de la cuenta';

  @override
  String get resetNewPassword => 'Nueva contraseña (8+ caracteres)';

  @override
  String get resetConfirm => 'Confirmar nueva contraseña';

  @override
  String get resetBusy => 'Restableciendo…';

  @override
  String get resetSubmit => 'Restablecer contraseña';

  @override
  String get resetEmailRequired => 'Introduce el correo de tu cuenta.';

  @override
  String get resetPasswordTooShort =>
      'Usa al menos 8 caracteres para tu nueva contraseña.';

  @override
  String get resetMismatch => 'Las contraseñas no coinciden.';

  @override
  String get authErrAccountExists =>
      'Ya existe una cuenta en este dispositivo. Inicia sesión o elimínala primero.';

  @override
  String get authErrInvalidEmail => 'Introduce un correo electrónico válido.';

  @override
  String get authErrPasswordShort =>
      'Usa al menos 8 caracteres para tu contraseña.';

  @override
  String get authErrNoAccount =>
      'Aún no existe ninguna cuenta en este dispositivo. Crea una primero.';

  @override
  String get authErrBadCredentials =>
      'El correo o la contraseña son incorrectos.';

  @override
  String get authErrEmailMismatch =>
      'Ese correo no coincide con la cuenta de este dispositivo.';

  @override
  String get authErrNewPasswordShort =>
      'Usa al menos 8 caracteres para tu nueva contraseña.';

  @override
  String get authErrAccountNotFound => 'No se encontró ninguna cuenta.';

  @override
  String get authErrNameEmpty => 'El nombre no puede estar vacío.';

  @override
  String get onboardingWelcome => 'BIENVENIDO';

  @override
  String get onboardingTitleLead => 'Tu contenido,\n';

  @override
  String get onboardingTitleAccent => 'tus fuentes.';

  @override
  String get onboardingLead =>
      'No hay nada precargado. Añade lo que quieras ver: tus addons, listas y archivos.';

  @override
  String get onboardingAddonTitle => 'Enlace de addon';

  @override
  String get onboardingAddonSubtitle => 'Pega la URL del manifiesto';

  @override
  String get onboardingM3uTitle => 'Lista M3U';

  @override
  String get onboardingM3uSubtitle => 'Enlace · Canales de TV en vivo';

  @override
  String get onboardingXtreamTitle => 'Cuenta Xtream';

  @override
  String get onboardingXtreamSubtitle =>
      'Servidor, usuario, contraseña · TV en vivo';

  @override
  String get onboardingWebdavTitle => 'Servidor WebDAV';

  @override
  String get onboardingWebdavSubtitle =>
      'Tu propio recurso de red · Películas y vídeos';

  @override
  String get onboardingLocalTitle => 'Archivos locales';

  @override
  String get onboardingLocalSubtitle => 'Elige vídeos de este dispositivo';

  @override
  String get onboardingAddFirst => 'Añade tu primera fuente';

  @override
  String get onboardingSkip => 'Omitir por ahora';

  @override
  String get onboardingLegal =>
      'Añade solo fuentes a las que tengas derecho a acceder.';

  @override
  String get profilesTitle => 'Perfiles';

  @override
  String get profilesIntro =>
      'Cada perfil mantiene su propia biblioteca, progreso, canales favoritos, inicio y ajustes de reproducción y color. Las fuentes (addons, listas, Xtream) se comparten entre perfiles.';

  @override
  String get profilesOwnerNote =>
      'Main es el propietario de la cuenta: solo Main puede añadir, renombrar o eliminar perfiles y establecer, restablecer o quitar PIN.';

  @override
  String get profilesSwitchOnlyNote =>
      'Solo cambio: solo el perfil Main puede añadir, renombrar o eliminar perfiles y establecer o restablecer PIN.';

  @override
  String get profilesNew => 'Nuevo perfil';

  @override
  String get profilesFooterManage =>
      'Toca otro perfil para cambiar a él. Un perfil nuevo empieza vacío con los ajustes predeterminados. Usa el icono de candado para pedir un PIN de 4 dígitos, incluso tras reiniciar la app. Restablecer un PIN no requiere el PIN anterior.';

  @override
  String get profilesFooterSwitchOnly =>
      'Toca otro perfil para cambiar a él. Los perfiles bloqueados piden su PIN de 4 dígitos. Solo Main puede añadir, renombrar o eliminar perfiles o restablecer PIN.';

  @override
  String get profilesWatchingNow => 'Viendo ahora';

  @override
  String get profilesLockedSubtitle => 'Bloqueado · PIN para cambiar';

  @override
  String get profilesTapToSwitch => 'Toca para cambiar';

  @override
  String get profilesResetOrRemovePin => 'Restablecer o quitar PIN';

  @override
  String get profilesSetPin => 'Establecer PIN';

  @override
  String get profilesRename => 'Renombrar perfil';

  @override
  String get profilesDelete => 'Eliminar perfil';

  @override
  String get profilesDeleteTitle => '¿Eliminar perfil?';

  @override
  String profilesDeleteBody(String name) {
    return 'Esto elimina la biblioteca, el progreso, los canales favoritos y los ajustes de $name de este dispositivo y de la sincronización en la nube. Las fuentes compartidas (addons, listas, Xtream) se conservan.';
  }

  @override
  String get profilesPinRemoved => 'PIN del perfil eliminado';

  @override
  String get profilesPinSaved => 'PIN del perfil guardado';

  @override
  String get profilesRenameTitle => 'Renombrar perfil';

  @override
  String get profilesNameHint => 'Nombre del perfil';

  @override
  String get pinSwitchTitle => 'Introduce el PIN';

  @override
  String pinSwitchBody(String name) {
    return '$name está bloqueado. Introduce su PIN de 4 dígitos para cambiar.';
  }

  @override
  String get pin4 => 'PIN de 4 dígitos';

  @override
  String get pinUseBiometrics => 'Usar biometría';

  @override
  String get pinManageResetTitle => 'Restablecer PIN del perfil';

  @override
  String get pinManageSetTitle => 'Establecer PIN del perfil';

  @override
  String pinManageResetBody(String name) {
    return 'Elige un nuevo PIN de 4 dígitos para $name o quita el bloqueo. Como estás en Main, no se necesita el PIN anterior.';
  }

  @override
  String pinManageSetBody(String name) {
    return 'Se pedirá un PIN de 4 dígitos para abrir $name, incluso tras reiniciar la app. Solo el perfil Main puede establecer o restablecer PIN.';
  }

  @override
  String get pinManageNewLabel => 'Nuevo PIN de 4 dígitos';

  @override
  String get pinManageConfirmLabel => 'Confirmar nuevo PIN';

  @override
  String get pinManageRemove => 'Quitar PIN';

  @override
  String get pinManageBusy => 'Guardando…';

  @override
  String get pinManageRequired => 'Introduce un nuevo PIN de 4 dígitos.';

  @override
  String get pinManageMismatch => 'Los PIN no coinciden.';

  @override
  String get pinManageOwnerOnly => 'Solo el perfil Main puede gestionar PIN.';
}
