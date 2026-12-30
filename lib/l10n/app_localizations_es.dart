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
      'Local primero: tu cuenta se guarda solo en este dispositivo. La sincronización cifrada en la nube se activa automáticamente al iniciar sesión, usando tu contraseña de cuenta como clave.';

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

  @override
  String get commonRemove => 'Quitar';

  @override
  String get commonTurnOff => 'Desactivar';

  @override
  String get commonClear => 'Borrar';

  @override
  String get commonSeries => 'Serie';

  @override
  String get commonFilm => 'Película';

  @override
  String get commonPlay => 'Reproducir';

  @override
  String get commonInLibrary => 'En la biblioteca';

  @override
  String get commonLibrary => 'Biblioteca';

  @override
  String get commonContinue => 'Continuar';

  @override
  String commonWatchedPercent(int percent) {
    return '$percent% visto';
  }

  @override
  String get commonEpisode => 'Episodio';

  @override
  String get commonSearch => 'Buscar';

  @override
  String settingsAddedName(String name) {
    return 'Se añadió $name';
  }

  @override
  String settingsAddedChannels(String name, int count) {
    return 'Se añadió $name · $count canales';
  }

  @override
  String settingsSavedChannels(String name, int count) {
    return 'Se guardó $name · $count canales';
  }

  @override
  String get settingsSyncOnStatus => 'La sincronización cifrada está activada';

  @override
  String get settingsSynced => 'Sincronizado';

  @override
  String get settingsSyncFailed => 'No se pudo sincronizar ahora.';

  @override
  String get settingsTurnOffSyncTitle =>
      '¿Desactivar la sincronización en este dispositivo?';

  @override
  String get settingsTurnOffSyncBody =>
      'La copia cifrada en la nube permanece en el servidor para que puedas reconectarte más tarde con la misma frase de contraseña. Este dispositivo deja de sincronizar y elimina su clave de sincronización local.';

  @override
  String get settingsSyncTurnedOff =>
      'Sincronización desactivada en este dispositivo';

  @override
  String get settingsSyncing => 'Sincronizando…';

  @override
  String get settingsSyncNeedsAttention =>
      'La sincronización requiere atención';

  @override
  String settingsTodayAt(String time) {
    return 'hoy $time';
  }

  @override
  String get settingsAutoSyncOn => 'Sincronización automática activada';

  @override
  String settingsLastSynced(String when) {
    return 'Última sincronización: $when';
  }

  @override
  String settingsRemoveTitle(String name) {
    return '¿Quitar $name?';
  }

  @override
  String get settingsRemoveWebdavBody =>
      'Esto quita el servidor WebDAV de Vela. El usuario y la contraseña guardados se eliminan de este dispositivo y de la sincronización en la nube.';

  @override
  String get settingsRemoveXtreamBody =>
      'Esto quita la cuenta Xtream y sus canales de TV en vivo. El usuario y la contraseña guardados se eliminan de este dispositivo.';

  @override
  String get settingsRemovePlaylistBody =>
      'Esto quita la lista y sus canales de TV en vivo. Los canales favoritos se ignoran mientras no esté.';

  @override
  String get settingsRemoveAddonBody =>
      'Esto quita el addon y sus catálogos de Vela. Los títulos que ya están en tu biblioteca se conservan.';

  @override
  String settingsRemoved(String name) {
    return 'Se quitó $name';
  }

  @override
  String get settingsDisplayNameTitle => 'Nombre visible';

  @override
  String get settingsYourNameHint => 'Tu nombre';

  @override
  String get settingsNameEmpty => 'El nombre no puede estar vacío.';

  @override
  String get settingsNameUpdated => 'Nombre actualizado';

  @override
  String get settingsNameUpdateFailed => 'No se pudo actualizar tu nombre.';

  @override
  String get settingsSignOutTitle => '¿Cerrar sesión?';

  @override
  String get settingsSignOutBody =>
      'Tus fuentes locales, tu biblioteca y tu progreso se quedan en este dispositivo. Vuelve a iniciar sesión cuando quieras para abrirlos de nuevo.';

  @override
  String get settingsSignOut => 'Cerrar sesión';

  @override
  String get settingsDeleteAccountTitle => '¿Eliminar la cuenta?';

  @override
  String get settingsDeleteAccountBody =>
      'Esto elimina tu cuenta y todos los datos de Vela en este dispositivo: fuentes, biblioteca, historial, progreso, ajustes y bienvenida. No se puede deshacer.';

  @override
  String get settingsDeleteAccountAction => 'Eliminar cuenta';

  @override
  String get settingsVelaUser => 'Usuario de Vela';

  @override
  String get settingsEditName => 'Editar nombre visible';

  @override
  String get settingsDeleteRow => 'Eliminar cuenta y datos locales';

  @override
  String get settingsEncryptedSync => 'Sincronización cifrada en la nube';

  @override
  String get settingsSyncBody =>
      'Se activa automáticamente al iniciar sesión. Cifrado de extremo a extremo: el servidor no puede leer tus fuentes, biblioteca, progreso ni ajustes.';

  @override
  String get settingsSyncNow => 'Sincronizar ahora';

  @override
  String get settingsSyncTurnOn => 'Activar sincronización cifrada';

  @override
  String get settingsNoSources =>
      'Aún no hay fuentes. Pega el enlace del manifiesto de un addon para añadir catálogos, metadatos y fuentes de reproducción.';

  @override
  String get settingsThisAddon => 'este addon';

  @override
  String get settingsAddSource => 'Añadir fuente';

  @override
  String get settingsAddM3u => 'Añadir lista M3U';

  @override
  String get settingsAddXtream => 'Añadir cuenta Xtream';

  @override
  String get settingsAddWebdav => 'Añadir servidor WebDAV';

  @override
  String get settingsAddJellyfin => 'Añadir servidor Jellyfin / Emby';

  @override
  String get settingsLocalFiles => 'Archivos locales';

  @override
  String settingsLocalFilesCount(int count) {
    return 'Archivos locales ($count)';
  }

  @override
  String get settingsAutoPickTitle =>
      'Reproducir la mejor fuente automáticamente';

  @override
  String get settingsAutoPickSubtitle =>
      'Al pulsar Reproducir, revisa tus addons, ordena las fuentes y empieza la mejor sin preguntar.';

  @override
  String get settingsFastStartTitle => 'Inicio rápido';

  @override
  String get settingsFastStartSubtitle =>
      'Prueba las dos mejores fuentes a la vez y quédate con la que empiece antes. Solo se ejecuta al pulsar Reproducir.';

  @override
  String get settingsAutoplayNextTitle =>
      'Reproducir el siguiente episodio automáticamente';

  @override
  String get settingsAutoplayNextSubtitle =>
      'Cuando termina un episodio, muestra una tarjeta de A continuación y empieza el siguiente tras una cuenta atrás de 8 segundos.';

  @override
  String get settingsAutoSkipIntroTitle => 'Saltar la intro automáticamente';

  @override
  String get settingsAutoSkipIntroSubtitle =>
      'Salta el tramo de intro guardado automáticamente en los episodios de esa serie. Desactivado por defecto; si no, aparece un botón «Saltar intro» mientras estás dentro de la intro. Configura los marcadores por serie desde el botón Marcadores de intro del reproductor.';

  @override
  String get settingsRelockTitle => 'Volver a bloquear en segundo plano';

  @override
  String get settingsRelockSubtitle =>
      'Al salir de Vela y volver, vuelve a pedir el PIN si el perfil activo tiene uno. Solo afecta a perfiles con PIN; si está desactivado, la sesión sigue desbloqueada.';

  @override
  String get settingsBiometricTitle => 'Desbloquear con biometría';

  @override
  String get settingsBiometricSubtitle =>
      'Usa huella o Face ID en el bloqueo con PIN de este perfil y al cambiar a un perfil bloqueado. Desactivado por defecto: tu PIN siempre funciona. Requiere una biometría registrada en el dispositivo.';

  @override
  String get settingsCamTitle => 'Permitir grabaciones CAM/TS';

  @override
  String get settingsCamSubtitle =>
      'Desactivado por defecto. Cuando está desactivado, las grabaciones de cámara y telesync aparecen atenuadas como no compatibles en Fuentes.';

  @override
  String get settingsSubtitleAppearance => 'Apariencia de subtítulos';

  @override
  String get settingsTerms => 'Términos de uso';

  @override
  String get settingsAcceptableUse => 'Uso aceptable';

  @override
  String get settingsPrivacy => 'Política de privacidad';

  @override
  String get settingsCopyright => 'Derechos de autor y retiradas';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get settingsAboutBody =>
      'Un centro multimedia neutral para tus propias fuentes. No hay nada precargado ni se aloja ni ofrece contenido.';

  @override
  String get settingsLicenses => 'Licencias de código abierto';

  @override
  String get settingsLegalese =>
      'Vela es un reproductor multimedia neutral. No incluye contenido ni addons.';

  @override
  String get settingsDisclaimer =>
      'Vela no aloja, vende ni proporciona películas, canales, addons ni credenciales.\nAñade solo fuentes a las que tengas derecho a acceder.';

  @override
  String settingsDisabledHost(String host) {
    return 'Desactivado · $host';
  }

  @override
  String settingsLoadingHost(String host) {
    return 'Cargando canales… · $host';
  }

  @override
  String settingsLoadFailedHost(String host) {
    return 'No se pudo cargar · $host';
  }

  @override
  String settingsChannelsHost(int count, String host) {
    return '$count canales · $host';
  }

  @override
  String get settingsRemovePlaylist => 'Quitar lista';

  @override
  String settingsConnectFailedHost(String host) {
    return 'No se pudo conectar · $host';
  }

  @override
  String get settingsEditXtream => 'Editar cuenta Xtream';

  @override
  String get settingsRemoveXtream => 'Quitar cuenta Xtream';

  @override
  String get settingsDisabled => 'Desactivado';

  @override
  String get settingsLoadFailed => 'No se pudo cargar';

  @override
  String get settingsRemoveAddon => 'Quitar addon';

  @override
  String get settingsRemoveMediaServer => 'Quitar servidor multimedia';

  @override
  String settingsDisabledServer(String label, String host) {
    return 'Desactivado · $label · $host';
  }

  @override
  String get settingsQualityBest => 'Mejor disponible';

  @override
  String get settingsQuality1080 => 'Hasta 1080p';

  @override
  String get settingsQuality720 => 'Hasta 720p';

  @override
  String get settingsPreferredQuality => 'Calidad preferida';

  @override
  String get settingsPreferredQualityBody =>
      'La selección automática prefiere fuentes iguales o inferiores a esta. Las de mayor calidad siguen disponibles para elegirlas a mano en Fuentes.';

  @override
  String get homeEmptyTitle => 'Tu estantería está vacía';

  @override
  String get homeEmptyBody =>
      'Vela no trae nada dentro. Añade el enlace de tu propio addon o una lista para empezar a construir tu biblioteca.';

  @override
  String get homeAddSource => 'Añadir una fuente';

  @override
  String get homeLoading => 'Cargando tus fuentes…';

  @override
  String get homeLoadFailedTitle => 'No se pudieron cargar tus fuentes';

  @override
  String get homeLoadFailedBody =>
      'Tus addons no respondieron o no ofrecieron ningún catálogo.';

  @override
  String get homeTryAgain => 'Reintentar';

  @override
  String get homeFeatured => 'DESTACADO';

  @override
  String get homeContinueWatchingBadge => 'SEGUIR VIENDO';

  @override
  String get homeFromYourLibrary => 'DE TU BIBLIOTECA';

  @override
  String get homeContinueWatching => 'Seguir viendo';

  @override
  String get homeYourLibrary => 'Tu biblioteca';

  @override
  String homeTitlesCount(int count) {
    return '$count títulos';
  }

  @override
  String homeOnThisDevice(int count) {
    return '$count en este dispositivo';
  }

  @override
  String get homeAllSectionsHidden =>
      'Todas las secciones de Inicio están ocultas';

  @override
  String get homeAllSectionsHiddenBody =>
      'Vuelve a activar las secciones o reordénalas en Personalizar inicio.';

  @override
  String get homeCustomize => 'Personalizar inicio';

  @override
  String get homeRemoveFromCwQuestion => '¿Quitar de Seguir viendo?';

  @override
  String get homeRemoveFromCw => 'Quitar de Seguir viendo';

  @override
  String get homeSwitchProfile => 'Cambiar de perfil';

  @override
  String get homeMoreInfo => 'Más información';

  @override
  String get libraryClearHistoryTitle => '¿Borrar historial?';

  @override
  String get libraryClearHistoryBody =>
      'Esto elimina tu historial y Seguir viendo de este dispositivo. Tu biblioteca se conserva.';

  @override
  String librarySavedCount(int count) {
    return '$count guardados';
  }

  @override
  String get libraryWatchlist => 'Lista de guardados';

  @override
  String get libraryEmptyWatchlist =>
      'Aún no hay nada guardado. Abre cualquier título y toca Biblioteca para guardarlo aquí.';

  @override
  String get libraryHistory => 'Historial';

  @override
  String get libraryEmptyHistory =>
      'Las películas y episodios que reproduzcas aparecerán aquí con el punto donde lo dejaste.';

  @override
  String get libraryFinished => 'Terminado';

  @override
  String get libraryRemoveFromLibrary => 'Quitar de la biblioteca';

  @override
  String get libraryRemoveFromHistory => 'Quitar del historial';

  @override
  String get searchHint => 'Busca películas, series…';

  @override
  String get searchEmptyTitle => 'Busca en tus fuentes';

  @override
  String get searchEmptyBody =>
      'Explora los catálogos de tus addons y los títulos que ya están en tu biblioteca.';

  @override
  String get searchSearching => 'Buscando en tus addons…';

  @override
  String get searchNoMatches => 'Sin resultados';

  @override
  String searchNoMatchSources(String query) {
    return 'Nada coincide con «$query» en tus fuentes.';
  }

  @override
  String searchNoMatchLocal(String query) {
    return 'Nada en tus catálogos cargados o biblioteca coincide con «$query». Añade un addon con búsqueda para buscar en línea.';
  }

  @override
  String get detailChooseSourceTooltip => 'Elegir una fuente';

  @override
  String get detailChooseSource => 'Elegir fuente';

  @override
  String get detailChooseSourceEpisode => 'Elegir fuente para este episodio';

  @override
  String detailCast(String names) {
    return 'Reparto: $names';
  }

  @override
  String get detailEpisodes => 'Episodios';

  @override
  String detailSeason(int season) {
    return 'Temporada $season';
  }

  @override
  String get liveWatchChannel => 'Ver canal';

  @override
  String get liveSourcePlaylistOne => '1 lista';

  @override
  String liveSourcePlaylistMany(int count) {
    return '$count listas';
  }

  @override
  String get liveSourceAccountOne => '1 cuenta';

  @override
  String liveSourceAccountMany(int count) {
    return '$count cuentas';
  }

  @override
  String liveChannelsNoSources(int count) {
    return '$count canales · sin fuentes activas';
  }

  @override
  String liveChannelsWith(int count, String parts) {
    return '$count canales · $parts';
  }

  @override
  String get liveOwnChannelsSubtitle => 'Tus propios canales M3U o Xtream';

  @override
  String get liveChannelList => 'Lista de canales';

  @override
  String get liveTvGuide => 'Guía de TV';

  @override
  String get liveCloseSearch => 'Cerrar búsqueda';

  @override
  String get liveSearchChannels => 'Buscar canales';

  @override
  String get liveAddSource => 'Añadir fuente en vivo';

  @override
  String get liveSearchHint => 'Buscar canales o grupos…';

  @override
  String get liveNoSourcesTitle => 'Aún no hay fuentes en vivo';

  @override
  String get liveNoSourcesBody =>
      'Añade tu propia lista M3U o cuenta compatible con Xtream para ver canales aquí. Vela no incluye ningún canal.';

  @override
  String get liveLoading => 'Cargando fuentes en vivo…';

  @override
  String get liveLoadFailedTitle => 'No se pudieron cargar tus fuentes en vivo';

  @override
  String get liveLoadFailedBody =>
      'Tus listas y cuentas no devolvieron ningún canal.';

  @override
  String get liveNoFavourites => 'Aún no hay favoritos';

  @override
  String get liveNoMatches => 'Ningún canal coincide';

  @override
  String get liveNoGroupChannels => 'No hay canales en este grupo';

  @override
  String get liveNoFavouritesBody =>
      'Toca la estrella en cualquier canal para fijarlo aquí.';

  @override
  String get liveNoMatchesBody => 'Prueba con otro nombre de canal o grupo.';

  @override
  String get liveNoGroupBody => 'Elige otro grupo arriba.';

  @override
  String get liveAll => 'Todos';

  @override
  String get liveFavourites => '★ Favoritos';

  @override
  String liveNow(String title) {
    return 'Ahora · $title';
  }

  @override
  String liveNext(String title) {
    return 'A continuación · $title';
  }

  @override
  String get liveNoMoreListings => 'No hay más programación';

  @override
  String get liveRemoveFav => 'Quitar de favoritos';

  @override
  String get liveAddFav => 'Añadir a favoritos';

  @override
  String get liveLoadingGuide => 'Cargando guía…';

  @override
  String get liveNoGuideData => 'Sin datos de guía';

  @override
  String get liveNoGuideBody =>
      'Añade un enlace XMLTV / EPG a tu lista para ver Ahora y a continuación y la guía de TV.';

  @override
  String get liveGuide => 'Guía';

  @override
  String get liveNoListings => 'Sin programación';

  @override
  String get playerNoSourceStarted =>
      'Ninguna fuente pudo empezar a reproducirse. Puede que estén sin conexión o en un formato no compatible.';

  @override
  String get playerMuted => 'Silenciado';

  @override
  String get playerSoundOn => 'Sonido activado';

  @override
  String get playerPipUnavailable =>
      'Picture-in-Picture no está disponible ahora.';

  @override
  String get playerNoExternalApp =>
      'No hay ninguna app disponible para abrir esta emisión.';

  @override
  String playerAudioTrackPicked(String picked) {
    return 'Pista de audio: $picked';
  }

  @override
  String playerIntroStartSet(String time) {
    return 'Inicio de intro marcado en $time. Reproduce hasta el final de la intro y elige Marcar fin de intro aquí.';
  }

  @override
  String get playerIntroSetStartFirst =>
      'Marca primero el inicio de la intro y avanza un poco.';

  @override
  String playerIntroSaved(String start, String end) {
    return 'Marcador de intro guardado ($start – $end).';
  }

  @override
  String get playerIntroCleared => 'Marcador de intro eliminado.';

  @override
  String get playerSleepTimer => 'Temporizador de apagado';

  @override
  String get playerSleepSubtitle =>
      'Detén la reproducción tras un tiempo o pausa al final de este episodio.';

  @override
  String get commonOff => 'Desactivado';

  @override
  String playerMinutes(int count) {
    return '$count minutos';
  }

  @override
  String get playerEndOfEpisode => 'Fin del episodio';

  @override
  String get playerPlaybackSpeed => 'Velocidad de reproducción';

  @override
  String get playerSpeedSheetSubtitle =>
      'Se aplica al vídeo y al audio y se mantiene en el siguiente episodio de este reproductor.';

  @override
  String get playerNormal => 'Normal';

  @override
  String get playerSpeedCantChange =>
      'Este reproductor no puede cambiar la velocidad de este vídeo.';

  @override
  String get playerSubtitleNoLines =>
      'Ese archivo de subtítulos no tenía líneas legibles.';

  @override
  String get playerSubtitleLoadFailed =>
      'No se pudo cargar ese archivo de subtítulos.';

  @override
  String get playerFindingSource => 'Buscando la mejor fuente…';

  @override
  String get playerNoPlayableMessage =>
      'Ninguno de tus addons devolvió una fuente reproducible para este título. Las fuentes solo de torrent no son compatibles.';

  @override
  String get playerStartFailed => 'Algo salió mal al iniciar la reproducción.';

  @override
  String get playerNoSourcesTitle => 'Sin fuentes reproducibles';

  @override
  String get playerCantPlayTitle => 'No se pudo reproducir';

  @override
  String playerTriedSources(int count) {
    return 'Se probaron $count fuente(s).';
  }

  @override
  String playerAutoPlayingIn(int seconds) {
    return 'Se reproducirá automáticamente en $seconds s';
  }

  @override
  String get playerSleepEndedTapNext =>
      'Temporizador terminado · toca Reproducir siguiente cuando quieras';

  @override
  String get playerAutoplayOff =>
      'La reproducción automática del siguiente episodio está desactivada';

  @override
  String get playerReadyNext => 'Listo para el siguiente episodio';

  @override
  String get playerPickSourceToContinue => 'Elige una fuente para continuar';

  @override
  String get playerUpNext => 'A CONTINUACIÓN';

  @override
  String get playerPlayNow => 'Reproducir ahora';

  @override
  String get playerPlayNext => 'Reproducir siguiente';

  @override
  String playerResumedFrom(String time) {
    return 'Reanudado desde $time';
  }

  @override
  String get playerSkipIntro => 'Saltar intro';

  @override
  String playerNextTitle(String title) {
    return 'Siguiente: $title';
  }

  @override
  String get playerSleepEndedPaused =>
      'Temporizador terminado · reproducción en pausa';

  @override
  String get playerPrevChannel => 'Canal anterior';

  @override
  String get playerNextChannel => 'Canal siguiente';

  @override
  String get playerChannelGuide => 'Guía de canales';

  @override
  String get playerSubtitles => 'Subtítulos';

  @override
  String playerSubtitlesWith(String lang) {
    return 'Subtítulos · $lang';
  }

  @override
  String get playerIntroMarkers => 'Marcadores de intro';

  @override
  String get playerSleepEndOfEpisodeChip => 'Apagado: fin del episodio';

  @override
  String playerSleepChip(String time) {
    return 'Apagado $time';
  }

  @override
  String get playerLiveBadge => 'EN VIVO';

  @override
  String playerNowNextBoth(String now, String next) {
    return 'Ahora · $now   A continuación · $next';
  }

  @override
  String get playerBack10 => 'Retroceder 10 segundos';

  @override
  String get playerForward10 => 'Avanzar 10 segundos';

  @override
  String get playerPause => 'Pausa';

  @override
  String get playerPlay => 'Reproducir';

  @override
  String get playerMoreOptions => 'Más opciones de reproducción';

  @override
  String get playerFromYourAddons => 'de tus addons';

  @override
  String get playerNoSubtitleTracks =>
      'Ningún addon de subtítulos devolvió pistas para este título. Añade uno para ver idiomas aquí.';

  @override
  String get playerPlaybackOptions => 'Opciones de reproducción';

  @override
  String get playerMoreWays => 'Más formas de ver y escuchar.';

  @override
  String get playerAudioTrack => 'Pista de audio';

  @override
  String get playerChooseAudioLanguage => 'Elige el idioma de audio';

  @override
  String get playerPip => 'Picture-in-Picture';

  @override
  String get playerPipSubtitle => 'Sigue viendo en una ventana flotante';

  @override
  String get playerPlayInAnotherApp => 'Reproducir en otra app';

  @override
  String get playerHandToExternal =>
      'Enviar esta emisión a un reproductor externo';

  @override
  String get playerOnlyNetworkStreams =>
      'Solo disponible para emisiones de red';

  @override
  String get playerKeyboardHint =>
      'Teclado: Espacio reproducir/pausa · ←/→ ±10 s · M silenciar · Esc atrás';

  @override
  String get playerAudioUnsupported =>
      'La selección de pista de audio no es compatible con este dispositivo.';

  @override
  String get playerAudioReadFailed =>
      'No se pudieron leer las pistas de audio de esta emisión.';

  @override
  String get playerAudioSwitchFailed =>
      'No se pudo cambiar a esa pista de audio.';

  @override
  String get playerAudioSheetSubtitle =>
      'Elige el idioma o mezcla que quieras oír. Las opciones vienen de la propia emisión.';

  @override
  String get playerNoAudioTracks =>
      'No hay pistas de audio seleccionables para esta emisión.';

  @override
  String get playerIntroSheetBody =>
      'Guarda un tramo de intro por serie; cada episodio lo usa para ofrecer Saltar intro (o saltarlo automáticamente si está activado en Ajustes → Reproducción).';

  @override
  String get playerIntroNoSaved => 'Aún no hay intro guardada para esta serie.';

  @override
  String playerIntroSavedRange(String start, String end) {
    return 'Intro guardada: $start – $end';
  }

  @override
  String playerIntroPending(String time) {
    return 'Inicio pendiente: $time · reproduce hasta el final de la intro y marca el fin.';
  }

  @override
  String playerCurrentPosition(String time) {
    return 'Posición actual: $time';
  }

  @override
  String get playerSetIntroStart => 'Marcar inicio de intro aquí';

  @override
  String playerMarksStart(String time) {
    return 'Marca $time como inicio de la intro';
  }

  @override
  String get playerSetIntroEnd => 'Marcar fin de intro aquí';

  @override
  String get playerSetStartFirst => 'Marca primero el inicio';

  @override
  String playerSavesRange(String start, String end) {
    return 'Guarda $start – $end para esta serie';
  }

  @override
  String get playerMovePastStart => 'Avanza un poco más allá del inicio';

  @override
  String get playerClearIntro => 'Borrar marcadores de intro';

  @override
  String get playerClearIntroSubtitle =>
      'Elimina el tramo guardado y cualquier inicio pendiente';

  @override
  String playerGuideChannels(int count) {
    return '$count canales';
  }

  @override
  String get playerGuideSearchHint => 'Escribe un número o nombre de canal';

  @override
  String get playerGuideNoMatch =>
      'Ningún canal coincide con ese número o nombre.';

  @override
  String get settingsAudioLanguage => 'Idioma de audio preferido';

  @override
  String get settingsAudioLanguageBody =>
      'La selección automática prefiere fuentes y pistas de audio en este idioma. Si la fuente actual no lo tiene, el reproductor puede probar otras fuentes.';

  @override
  String get audioLanguageAny => 'Cualquier idioma';

  @override
  String get audioLanguageSheetNote =>
      'Siempre puedes cambiar la pista de audio desde el reproductor.';

  @override
  String get settingsPreferLighter =>
      'Reproducir primero las fuentes más ligeras';

  @override
  String get settingsPreferLighterSubtitle =>
      'La selección automática prueba primero la fuente más ligera (archivo más pequeño o menor resolución) para iniciar antes y gastar menos datos. La lista de fuentes sigue ordenada por calidad.';

  @override
  String get playerChangeSource => 'Cambiar de fuente';

  @override
  String get playerSourcesSheetTitle => 'Fuentes';

  @override
  String get playerSourcesSheetSubtitle =>
      'Ordenadas por calidad. Elige un proveedor o una fuente para reproducir.';

  @override
  String get playerAllProviders => 'Todos los proveedores';

  @override
  String get playerCurrentSource => 'En reproducción';

  @override
  String get playerSourceSwitchFailed =>
      'No se pudo reproducir esa fuente. Se mantiene la actual.';

  @override
  String playerSourceSwitched(String provider) {
    return 'Reproduciendo desde $provider';
  }

  @override
  String get playerBrightness => 'Brillo';

  @override
  String get playerVolume => 'Volumen';

  @override
  String get playerRotateLandscape => 'Horizontal';

  @override
  String get playerRotatePortrait => 'Vertical';

  @override
  String playerAudioAutoSelected(String label) {
    return 'Audio: $label';
  }

  @override
  String playerSearchingAudioLanguage(String language) {
    return 'Buscando audio en $language en otras fuentes…';
  }

  @override
  String playerAudioFoundOnSource(String label, String provider) {
    return 'Audio: $label · $provider';
  }

  @override
  String playerAudioLanguageNotFound(String language) {
    return 'Ninguna fuente tiene audio en $language. Se usa la fuente actual.';
  }

  @override
  String get playerLanguageMulti => 'Multi';

  @override
  String get playerSeekBackFeedback => '−10 s';

  @override
  String get playerSeekForwardFeedback => '+10 s';

  @override
  String get playerSpeedBoostLabel => '2×';

  @override
  String get playerAudioLanguagesTitle => 'Idioma de audio';

  @override
  String get playerAudioLanguagesHint =>
      'Elige un idioma. Si esta fuente no lo tiene, Vela lo busca en otras fuentes.';

  @override
  String get playerOtherSourcesTitle => 'Otras fuentes';

  @override
  String get playerVideoSize => 'Tamaño del vídeo';

  @override
  String get playerVideoSizeSubtitle =>
      'Cómo se ajusta el vídeo a la pantalla.';

  @override
  String get playerSizeFit => 'Ajustar a la pantalla';

  @override
  String get playerSizeFitDesc =>
      'Muestra todo el vídeo con su forma original.';

  @override
  String get playerSizeFill => 'Rellenar pantalla';

  @override
  String get playerSizeFillDesc => 'Rellena la pantalla y recorta los bordes.';

  @override
  String get playerSizeStretch => 'Estirar';

  @override
  String get playerSizeStretchDesc =>
      'Rellena la pantalla estirando la imagen.';

  @override
  String get playerSize16x9 => '16:9';

  @override
  String get playerSize16x9Desc => 'Fuerza la forma panorámica.';

  @override
  String get playerSize4x3 => '4:3';

  @override
  String get playerSize4x3Desc => 'Fuerza la forma de TV clásica.';

  @override
  String get playerSizeOriginal => '100%';

  @override
  String get playerSizeOriginalDesc => 'Tamaño original en píxeles (1:1).';

  @override
  String playerVideoSizePicked(String label) {
    return 'Tamaño del vídeo: $label';
  }

  @override
  String get authTabSignIn => 'Iniciar sesión';

  @override
  String get authTabSignUp => 'Registrarse';

  @override
  String get authGuest => 'Continuar como invitado';

  @override
  String get authGuestHint =>
      'No necesitas cuenta. Tus fuentes y tu progreso se quedan en este dispositivo hasta que crees una cuenta o inicies sesión.';

  @override
  String get authSignInNewDeviceHint =>
      '¿Dispositivo nuevo? Inicia sesión con el mismo correo y contraseña que en tu otro dispositivo para restaurar tu copia cifrada. Si este correo aún no tiene copia, al iniciar sesión se crea la cuenta en este teléfono y se suben tus datos como primera copia. ¿Olvidaste tu contraseña? Toca ¿Olvidaste tu contraseña? para recibir un código de restablecimiento por correo.';

  @override
  String get authErrSyncUnreachable =>
      'No se pudo conectar con el servidor de sincronización. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get authErrCloudDamaged =>
      'Los datos en la nube están dañados o no tienen el formato de sincronización de Vela.';

  @override
  String get settingsGuestTitle => 'Invitado';

  @override
  String get settingsGuestSubtitle =>
      'Solo en este dispositivo · sin sincronizar';

  @override
  String get settingsGuestSyncBody =>
      'Inicia sesión o crea una cuenta para activar la sincronización cifrada de extremo a extremo. Tus fuentes, biblioteca, progreso y ajustes se quedan en este dispositivo y se convierten en tu primera copia cifrada al crear una cuenta.';

  @override
  String get settingsRemoveAccount => 'Quitar cuenta de este dispositivo';

  @override
  String get settingsRemoveAccountTitle =>
      '¿Quitar la cuenta de este teléfono?';

  @override
  String get settingsRemoveAccountBody =>
      'Tu cuenta y los datos locales se quitarán de este teléfono. Tu copia cifrada en la nube se conserva, así que podrás iniciar sesión de nuevo más tarde o crear una cuenta nueva con otro correo.';

  @override
  String get settingsRemoveAccountAction => 'Quitar';

  @override
  String get authReplaceTitle => '¿Crear una cuenta nueva en este teléfono?';

  @override
  String authReplaceBody(String email) {
    return 'Este teléfono ya tiene una cuenta ($email). Si continúas, se quitará esa cuenta y sus datos locales del teléfono y se creará tu cuenta nueva. Su copia cifrada en la nube se conserva, así que podrás volver a iniciar sesión en ella más tarde.';
  }

  @override
  String get authReplaceAction => 'Quitar y crear';

  @override
  String get resetEmailTitle => 'Restablece tu contraseña';

  @override
  String get resetEmailBody =>
      'Escribe el correo de tu cuenta y te enviaremos un código de confirmación de 6 dígitos. Tras confirmarlo podrás poner una contraseña nueva; tu copia cifrada en la nube se volverá a subir con esa contraseña.';

  @override
  String get resetEmailLabel => 'Correo electrónico';

  @override
  String get resetSendCode => 'Enviar código';

  @override
  String get resetSendingCode => 'Enviando…';

  @override
  String resetCodeSent(String email) {
    return 'Enviamos un código de 6 dígitos a $email. Escríbelo abajo junto con tu nueva contraseña.';
  }

  @override
  String get resetCodeLabel => 'Código de 6 dígitos';

  @override
  String get resetCodeRequired => 'Escribe el código de 6 dígitos del correo.';

  @override
  String resetDevCodeHint(String code) {
    return 'Modo de correo de prueba · código: $code';
  }

  @override
  String get resetErrRateLimited =>
      'Se pidieron demasiados correos de restablecimiento. Espera unos minutos e inténtalo de nuevo.';

  @override
  String get resetErrNotAvailable =>
      'El restablecimiento por correo no está disponible ahora mismo.';

  @override
  String get resetErrEmailFailed =>
      'No se pudo enviar el correo. Inténtalo de nuevo más tarde.';

  @override
  String get resetErrWrongCode =>
      'El código es incorrecto. Revisa el correo e inténtalo de nuevo.';

  @override
  String get resetErrCodeExpired =>
      'El código ha caducado. Pide un código nuevo.';

  @override
  String get resetErrTooMany =>
      'Demasiados códigos incorrectos. Pide un código nuevo.';

  @override
  String get resetErrSessionExpired =>
      'La sesión de restablecimiento caducó. Pide un código nuevo.';

  @override
  String get resetChangeEmail => 'Cambiar correo';

  @override
  String get playerDesktopUnsupported =>
      'La reproducción de vídeo aún no está disponible en Windows. Iniciar sesión, sincronizar, las fuentes y la biblioteca siguen funcionando.';

  @override
  String get srcAddTitle => 'Añadir una fuente';

  @override
  String get srcAddSubtitle =>
      'Pega el enlace del manifiesto de un addon compatible con Stremio.';

  @override
  String get srcAddRights =>
      'Soy dueño de las fuentes que añado con este addon o tengo autorización para acceder a ellas.';

  @override
  String get srcAddButton => 'Añadir fuente';

  @override
  String get srcAddFooter =>
      'Vela no incluye addons ni contenido. Añade solo lo que tengas permiso para usar.';

  @override
  String get srcAddErrRights =>
      'Confirma que tienes permiso para usar las fuentes que añades.';

  @override
  String get srcAddErrUrl => 'Pega primero el enlace del manifiesto del addon.';

  @override
  String get srcAddFailed =>
      'No se pudo añadir ese addon. Revisa el enlace e inténtalo de nuevo.';

  @override
  String get plTitle => 'Añadir lista M3U';

  @override
  String get plSubtitleLocal =>
      'Pega texto M3U o elige un archivo .m3u/.m3u8 local: los canales se quedan en este dispositivo.';

  @override
  String get plSubtitleLink =>
      'Añade el enlace de una lista: los canales se quedan en este dispositivo.';

  @override
  String get plTabLink => 'Enlace';

  @override
  String get plTabLocal => 'Archivo local o texto';

  @override
  String get plNameHint => 'Nombre (opcional)';

  @override
  String get plPickFile => 'Elegir archivo .m3u / .m3u8';

  @override
  String get plEpgHint => 'Enlace EPG / XMLTV (opcional)';

  @override
  String get plEpgHelper =>
      'Añade «Ahora» y «A continuación» y la guía de TV. Si lo dejas vacío, se toma de la cabecera de la lista.';

  @override
  String get plRights =>
      'Soy dueño de los canales de esta lista o tengo autorización para acceder a ellos.';

  @override
  String get plButton => 'Añadir lista';

  @override
  String get plFooter =>
      'Vela no incluye canales ni listas. Añade solo listas que tengas permiso para usar.';

  @override
  String get plErrTooLarge =>
      'Ese archivo de lista es demasiado grande (máx. 2 MB).';

  @override
  String get plErrRead => 'No se pudo leer ese archivo.';

  @override
  String get plErrRights => 'Confirma que tienes permiso para usar esta lista.';

  @override
  String get plErrEmptyLocal =>
      'Pega una lista M3U o elige primero un archivo .m3u local.';

  @override
  String get plErrEmptyLink => 'Pega primero el enlace de una lista M3U.';

  @override
  String get plErrFailed =>
      'No se pudo añadir esa lista. Revisa el enlace e inténtalo de nuevo.';

  @override
  String get spTitle => 'Fuentes';

  @override
  String get spRefresh => 'Actualizar fuentes';

  @override
  String get spClose => 'Cerrar';

  @override
  String get spErrCheckAddons =>
      'No se pudieron buscar fuentes en tus addons. Inténtalo de nuevo.';

  @override
  String get spErrCheckSources => 'No se pudieron comprobar las fuentes';

  @override
  String get spChecking => 'Comprobando tus addons…';

  @override
  String get spNoSources => 'No se encontraron fuentes';

  @override
  String get spNoSourcesMsg =>
      'Ninguno de tus addons devolvió una fuente reproducible para este título.';

  @override
  String get spNothingPlayable =>
      'Nada de esto se puede reproducir directamente. Detalles abajo.';

  @override
  String get spNotSupported => 'No compatible';

  @override
  String get spUnsupported => 'No compatible';

  @override
  String get spTryAgain => 'Reintentar';

  @override
  String get fldNameOptional => 'Nombre (opcional)';

  @override
  String get fldUsername => 'Usuario';

  @override
  String get fldPassword => 'Contraseña';

  @override
  String get fldShowPassword => 'Mostrar contraseña';

  @override
  String get fldHidePassword => 'Ocultar contraseña';

  @override
  String get xtTitleAdd => 'Añadir cuenta Xtream';

  @override
  String get xtTitleEdit => 'Editar cuenta Xtream';

  @override
  String get xtSubAdd =>
      'Inicia sesión en tu proveedor y carga sus canales en directo.';

  @override
  String get xtSubEdit =>
      'Actualiza los datos y vuelve a conectar. Los canales se recargan al guardar.';

  @override
  String get xtServerHint => 'URL del servidor — p. ej. http://host:port';

  @override
  String get xtRights =>
      'Soy dueño de la cuenta y los canales que añado o tengo autorización para acceder a ellos.';

  @override
  String get xtSave => 'Guardar cambios';

  @override
  String get xtConnect => 'Conectar cuenta';

  @override
  String get xtFooter =>
      'Vela no incluye proveedores. Las credenciales se guardan solo en este dispositivo y se envían únicamente a tu proveedor.';

  @override
  String get xtErrRights =>
      'Confirma que tienes permiso para usar esta cuenta.';

  @override
  String get xtErrFields =>
      'Introduce el servidor, el usuario y la contraseña.';

  @override
  String get xtErrFailed =>
      'No se pudo conectar con esa cuenta. Revisa los datos e inténtalo de nuevo.';

  @override
  String get wdTitle => 'Añadir servidor WebDAV';

  @override
  String get wdSubtitle =>
      'Se conecta a tu propio recurso WebDAV y muestra sus carpetas y vídeos.';

  @override
  String get wdServerHint =>
      'URL del servidor — p. ej. https://nas.example/dav';

  @override
  String get wdRights =>
      'Soy dueño del contenido de este servidor o tengo autorización para acceder a él.';

  @override
  String get wdConnect => 'Conectar servidor';

  @override
  String get wdFooter =>
      'Vela no incluye servidores. Las credenciales se guardan en el almacén seguro de este dispositivo y se envían solo a tu servidor.';

  @override
  String get wdErrRights =>
      'Confirma que tienes permiso para acceder a este servidor.';

  @override
  String get wdErrFields =>
      'Introduce la URL del servidor, el usuario y la contraseña.';

  @override
  String get wdErrFailed =>
      'No se pudo conectar con ese servidor. Revisa los datos e inténtalo de nuevo.';

  @override
  String get jfTitle => 'Añadir servidor Jellyfin / Emby';

  @override
  String get jfSubtitle =>
      'Inicia sesión en tu propio servidor y muestra sus películas y episodios.';

  @override
  String get jfServerHint =>
      'URL del servidor — p. ej. http://home-server:8096';

  @override
  String get jfRights =>
      'Soy dueño de la biblioteca de este servidor o tengo autorización para acceder a ella.';

  @override
  String get jfConnect => 'Conectar servidor';

  @override
  String get jfFooter =>
      'Vela no incluye servidores. Las credenciales se guardan en el almacén seguro de este dispositivo y se envían solo a tu servidor.';

  @override
  String get jfErrRights =>
      'Confirma que tienes permiso para usar este servidor.';

  @override
  String get jfErrFields =>
      'Introduce la URL del servidor, el usuario y la contraseña.';

  @override
  String get jfErrFailed =>
      'No se pudo conectar con ese servidor. Revisa los datos e inténtalo de nuevo.';

  @override
  String get accentTitle => 'Color de acento';

  @override
  String get accentSubtitle =>
      'Se usa en botones, resaltados, estados de foco y la línea de «ahora» de la guía de TV en toda la app.';

  @override
  String get themeTitle => 'Tema';

  @override
  String get themeSubtitle =>
      'Elige cómo se ve Vela en todas las pantallas. Los colores de acento funcionan con los tres temas.';

  @override
  String get themeDescDark =>
      'Superficies gris carbón con texto blanco cálido: el aspecto predeterminado.';

  @override
  String get themeDescAmoled =>
      'Fondos negros puros para pantallas OLED: ahorra batería y se funde con el marco.';

  @override
  String get themeDescLight =>
      'Paleta de tinta sobre papel para habitaciones iluminadas y ver de día.';

  @override
  String get subTitle => 'Aspecto de los subtítulos';

  @override
  String get subSubtitle =>
      'Se usa para los subtítulos que Vela dibuja en el reproductor. Se guarda en tus ajustes y se sincroniza entre dispositivos.';

  @override
  String get subPreview =>
      'El rápido zorro marrón salta sobre el perro perezoso.';

  @override
  String get subTextSize => 'Tamaño del texto';

  @override
  String get subBackground => 'Fondo';

  @override
  String get subTextColor => 'Color del texto';

  @override
  String get esTitle => 'Activar la sincronización cifrada';

  @override
  String get esSubtitle =>
      'Usa la contraseña de tu cuenta Vela: no hay nada más que configurar.';

  @override
  String get esPasswordHint => 'Tu contraseña de la cuenta Vela';

  @override
  String get esPasswordHelper =>
      'Se queda en este dispositivo y también se convierte en la clave de cifrado AES-256 de tus otros dispositivos cuando inicias sesión con el mismo correo y contraseña. Nunca se envía al servidor.';

  @override
  String get esPrivacy =>
      'Tus fuentes, biblioteca, progreso y ajustes se cifran en este dispositivo (AES-256-GCM) antes de subirse y se sincronizan automáticamente con el servidor integrado de Vela. Si esta cuenta ya tiene datos en la nube, sustituyen a los datos locales; si no, tus datos actuales se convierten en la primera copia de seguridad.';

  @override
  String get esErrFailed =>
      'No se pudo activar la sincronización. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get cusTitle => 'Personalizar inicio';

  @override
  String get cusHomeAppearance => 'Aspecto de Inicio';

  @override
  String get cusHero => 'Destacado principal';

  @override
  String get cusHeroDesc =>
      'El gran cartel de la parte superior de Inicio. Desactívalo para ver solo pósters.';

  @override
  String get cusPosterSize => 'Tamaño del póster';

  @override
  String get cusPosterSizeDesc =>
      'Cómo de grandes se ven los pósters en las filas de Inicio.';

  @override
  String get cusSections => 'Secciones en Inicio';

  @override
  String get cusDragHint =>
      'Mantén pulsado el asa para arrastrar las secciones en el orden que quieras. Usa el interruptor para mostrar u ocultar una sección.';

  @override
  String get cusReset => 'Restablecer valores';

  @override
  String get cusFooter =>
      'Las filas del catálogo solo vienen de los addons que añadiste. Las secciones ocultas se pueden volver a mostrar cuando quieras.';

  @override
  String get localTitle => 'Archivos locales';

  @override
  String get localSubtitle =>
      'Reproduce vídeos guardados en este dispositivo. Los archivos elegidos se copian al almacenamiento privado de Vela solo en este dispositivo: nunca se suben ni se sincronizan en la nube.';

  @override
  String get localAddButton => 'Añadir vídeos';

  @override
  String get localNote =>
      'Usa el selector del sistema. Máx. 4 GB por archivo. La reproducción usa el reproductor de vídeo del dispositivo (MP4/HLS y lo que admita la plataforma).';

  @override
  String get localEmpty =>
      'Aún no hay archivos locales. Toca Añadir vídeos para elegir vídeos de este dispositivo.';

  @override
  String get localRemoveTitle => '¿Quitar el archivo local?';

  @override
  String localRemoveBody(String name) {
    return 'Esto borra de este dispositivo la copia de «$name» que guarda Vela. El archivo original del lugar donde lo elegiste no se toca.';
  }

  @override
  String get localRemove => 'Quitar';

  @override
  String get localRemoveTooltip => 'Quitar archivo local';

  @override
  String localAddedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Añadidos $count archivos locales',
      one: 'Añadido 1 archivo local',
    );
    return '$_temp0';
  }

  @override
  String get localImportFailed =>
      'No se pudo importar ese archivo. Comprueba su formato o tamaño (máx. 4 GB).';

  @override
  String get localPickFailed =>
      'No se pudieron elegir archivos en este dispositivo.';

  @override
  String localRemovedName(String name) {
    return 'Se quitó $name';
  }

  @override
  String get jfLoadError => 'No se pudo cargar esta biblioteca.';

  @override
  String get jfRefresh => 'Actualizar biblioteca';

  @override
  String get jfEmpty => 'Aún no hay películas ni episodios en esta biblioteca.';

  @override
  String get wdBrowseError => 'No se pudo cargar esta carpeta.';

  @override
  String get wdUp => 'Subir';

  @override
  String get wdRefreshFolder => 'Actualizar carpeta';

  @override
  String get wdEmpty => 'Aquí no hay carpetas ni archivos de vídeo.';

  @override
  String get xtLoadError => 'No se pudo cargar la biblioteca Xtream.';

  @override
  String get xtMovies => 'Películas';

  @override
  String get xtSeries => 'Series';

  @override
  String get xtAll => 'Todo';

  @override
  String get xtEmptyMovies => 'Aún no hay películas en esta categoría.';

  @override
  String get xtEmptySeries => 'Aún no hay series en esta categoría.';

  @override
  String get xtEpisodesLoadError =>
      'No se pudieron cargar los episodios de esta serie.';

  @override
  String get xtEpisodesHint => 'Episodios · toca uno para reproducir';

  @override
  String xtEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      one: '1 episodio',
    );
    return '$_temp0';
  }

  @override
  String get xtNoEpisodes => 'No se listaron episodios para esta serie.';

  @override
  String playerSubtitleDelayValue(String value) {
    return 'Retardo de subtítulos: $value';
  }

  @override
  String get playerSubtitleDelayHint =>
      'Los valores positivos muestran los subtítulos más tarde.';

  @override
  String get playerSubtitleDelayLess => '0,5 s antes';

  @override
  String get playerSubtitleDelayMore => '0,5 s después';

  @override
  String get playerSubtitleDelayReset => 'Restablecer retardo';

  @override
  String get syncDetailsTitle => 'Detalles de sincronización';

  @override
  String get syncDetailsStatus => 'Estado';

  @override
  String get syncDetailsLastSynced => 'Última sincronización';

  @override
  String get syncDetailsNever => 'Aún no sincronizado';

  @override
  String get syncDetailsChanges => 'Cambios';

  @override
  String get syncDetailsPending => 'Cambios locales pendientes de sincronizar';

  @override
  String get syncDetailsUpToDate => 'Todo está sincronizado';

  @override
  String syncDetailsEncryptionValue(String rounds) {
    return 'AES-256-GCM · PBKDF2 $rounds rondas';
  }

  @override
  String get syncDetailsWhatSyncs => 'Qué se sincroniza';

  @override
  String get syncDetailsAddons => 'Addons';

  @override
  String get syncDetailsPlaylists => 'Listas M3U';

  @override
  String get syncDetailsXtream => 'Cuentas Xtream';

  @override
  String get syncDetailsServers => 'Servidores multimedia';

  @override
  String get syncDetailsLibrary => 'Elementos en la biblioteca';

  @override
  String get syncDetailsProgress => 'Progreso de visionado';

  @override
  String get syncDetailsProfiles => 'Perfiles';

  @override
  String get syncDetailsLocalNote =>
      'Los archivos de vídeo locales se quedan en este dispositivo y nunca se suben.';

  @override
  String get syncDetailsEncryption => 'Cifrado';

  @override
  String get downloadTitle => 'Descargar un vídeo';

  @override
  String get downloadSubtitle =>
      'Guarda en este dispositivo un enlace directo a un archivo de vídeo para verlo sin conexión.';

  @override
  String get downloadUrlHint => 'https://ejemplo.com/video.mp4';

  @override
  String get downloadNameHint => 'Nombre del archivo (opcional)';

  @override
  String get downloadRights =>
      'Soy dueño de este archivo o tengo autorización para descargarlo.';

  @override
  String get downloadSubmit => 'Descargar';

  @override
  String get downloadFooter =>
      'Solo archivos de vídeo directos que sean tuyos o puedas guardar. Los streams, las listas HLS y los enlaces de addons no se pueden descargar.';

  @override
  String get downloadPrivacy =>
      'Las descargas se quedan solo en este dispositivo: nunca se suben ni se sincronizan.';

  @override
  String get downloadErrRights =>
      'Confirma que tienes permiso para guardar este archivo.';

  @override
  String get downloadErrUrl => 'Pega primero el enlace de un archivo de vídeo.';

  @override
  String get downloadErrNotVideo =>
      'Usa un enlace directo a un archivo de vídeo (mp4, webm, mov, mkv…). Los enlaces de listas y streams no se pueden descargar.';

  @override
  String get downloadButton => 'Descargar desde enlace';

  @override
  String get downloadSectionTitle => 'DESCARGAS';

  @override
  String get downloadStatusSaved => 'Guardado en este dispositivo';

  @override
  String get downloadStatusFailed => 'Error de descarga';

  @override
  String get downloadStatusCanceled => 'Descarga cancelada';

  @override
  String get downloadCancel => 'Cancelar descarga';

  @override
  String get downloadDismiss => 'Descartar';

  @override
  String downloadStarted(String name) {
    return 'Descargando $name…';
  }

  @override
  String downloadOfTotal(String received, String total) {
    return '$received de $total';
  }

  @override
  String get playerCheckSources => 'Comprobar fuentes';

  @override
  String get playerStreamDetails => 'Detalles del stream';

  @override
  String get playerStreamDetailsHint =>
      'Lo que Vela intentó para este título. Cópialo al informar de un problema de reproducción.';

  @override
  String get playerStreamDetailsCopy => 'Copiar detalles';

  @override
  String get playerStreamDetailsCopied => 'Detalles copiados';

  @override
  String get playerStreamDetailsEmpty => 'Aún no se ha probado ninguna fuente.';

  @override
  String playerStreamDetailsEngine(String engine) {
    return 'Motor: $engine';
  }

  @override
  String get playerTryMpv => 'Probar con el motor mpv';

  @override
  String get playerMpvTried => 'Motor mpv';

  @override
  String get authSwitchTitle => '¿Sustituir la cuenta de este dispositivo?';

  @override
  String authSwitchBody(String oldEmail, String newEmail) {
    return 'Este dispositivo aún tiene una cuenta local ($oldEmail). Al iniciar sesión como $newEmail se quitará esa cuenta local y sus datos locales de este dispositivo y se restaurarán tus datos cifrados en la nube de $newEmail. La copia en la nube de la otra cuenta no se toca.';
  }

  @override
  String authSwitchNoBackupBody(String oldEmail, String newEmail) {
    return 'Este dispositivo aún tiene una cuenta local ($oldEmail). Al iniciar sesión como $newEmail se quitará esa cuenta local y sus datos locales de este dispositivo. $newEmail aún no tiene copia cifrada en la nube, así que empieza de cero aquí y sube este dispositivo como su primera copia de seguridad.';
  }

  @override
  String get authSwitchAction => 'Quitar e iniciar sesión';

  @override
  String get pinResetTitle => 'Restablecer PIN de Main';

  @override
  String get pinResetBody =>
      'Confirma que eres tú con la contraseña de la cuenta Vela usada para iniciar sesión en este dispositivo y elige un nuevo PIN de 4 dígitos para Main. Solo Main se puede recuperar aquí.';

  @override
  String get pinResetAccountPasswordHint => 'Contraseña de la cuenta Vela';

  @override
  String get pinResetNewPinHint => 'Nuevo PIN de 4 dígitos';

  @override
  String get pinResetConfirmHint => 'Confirma el nuevo PIN';

  @override
  String get pinResetErrAccountPassword =>
      'Introduce la contraseña de tu cuenta Vela.';

  @override
  String get pinResetErrNewPin => 'Introduce un nuevo PIN de 4 dígitos.';

  @override
  String get pinResetErrMismatch => 'Los PIN no coinciden.';

  @override
  String get pinResetErrWrongPassword => 'Contraseña de cuenta incorrecta.';

  @override
  String get pinResetSubmit => 'Restablecer PIN';

  @override
  String get recoverTitle => 'Recuperar acceso a Main';

  @override
  String get recoverBody =>
      '¿Olvidaste ambas? Confirma el correo de la cuenta guardado en este dispositivo y elige una nueva contraseña de la cuenta Vela y un nuevo PIN de 4 dígitos para Main. La recuperación es local al dispositivo: en esta versión no se envía ningún correo.';

  @override
  String get recoverEmailHint => 'Correo de la cuenta';

  @override
  String get recoverNewPasswordHint =>
      'Nueva contraseña de la cuenta (8+ caracteres)';

  @override
  String get recoverNewPinHint => 'Nuevo PIN de 4 dígitos para Main';

  @override
  String get recoverErrEmail => 'Introduce el correo de tu cuenta.';

  @override
  String get recoverErrPasswordShort =>
      'Usa al menos 8 caracteres para la nueva contraseña de la cuenta.';

  @override
  String get recoverErrNewPin => 'Elige un nuevo PIN de 4 dígitos.';

  @override
  String get recoverErrFailed =>
      'No se pudo restablecer el acceso. Comprueba el correo e inténtalo de nuevo.';

  @override
  String get recoverSubmit => 'Restablecer contraseña y PIN';

  @override
  String get recoverBusy => 'Recuperando…';

  @override
  String get cusSectionContinueSubtitle => 'Títulos que tienes a medias';

  @override
  String get cusSectionLibrarySubtitle => 'Tu lista de guardados';

  @override
  String get cusSectionLocalSubtitle =>
      'Tus propios vídeos en este dispositivo';

  @override
  String cusSectionCatalogSubtitle(String addon) {
    return 'Catálogo · $addon';
  }

  @override
  String get syncMsgBackupCreated => 'Copia cifrada creada en la nube';

  @override
  String get syncMsgRestored => 'Datos restaurados desde la nube';

  @override
  String get syncMsgRestoredUpgraded =>
      'Datos restaurados desde la nube · seguridad actualizada';

  @override
  String get syncMsgSynced => 'Sincronizado con la nube';

  @override
  String get syncMsgUpdated => 'Actualizado desde la nube';

  @override
  String get syncMsgUpToDate => 'Al día';

  @override
  String get syncMsgMerged => 'Cambios combinados desde otro dispositivo';

  @override
  String syncMsgMergedConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Cambios combinados desde otro dispositivo · $count conflictos resueltos',
      one: 'Cambios combinados desde otro dispositivo · 1 conflicto resuelto',
    );
    return '$_temp0';
  }

  @override
  String get syncMsgReset =>
      'Contraseña restablecida · nueva copia cifrada subida';

  @override
  String get syncErrWrongPassphrase =>
      'Frase de contraseña incorrecta para los datos existentes en la nube de esta cuenta.';

  @override
  String get syncErrNewerFormat =>
      'Los datos en la nube usan un formato de seguridad más reciente. Desactiva y vuelve a activar la sincronización con tu frase de contraseña.';

  @override
  String get syncErrDamaged =>
      'Los datos en la nube están dañados o no están en formato de sincronización de Vela.';

  @override
  String get syncErrGeneric =>
      'No se pudo sincronizar ahora. Comprueba el servidor de sincronización y tu conexión.';

  @override
  String syncErrServerStatus(String code) {
    return 'El servidor de sincronización respondió con un error ($code).';
  }

  @override
  String get syncErrUnexpected =>
      'El servidor de sincronización devolvió una respuesta inesperada.';

  @override
  String get syncErrTimeout =>
      'El servidor de sincronización tardó demasiado en responder.';

  @override
  String get syncErrUnreachable =>
      'No se pudo conectar con el servidor de sincronización. Comprueba la URL y tu conexión.';

  @override
  String get syncErrSecure =>
      'No se pudo establecer una conexión segura con el servidor de sincronización.';

  @override
  String get syncErrInvalid =>
      'El servidor de sincronización devolvió una respuesta no válida.';

  @override
  String get syncErrTooLarge =>
      'Tu biblioteca y ajustes son demasiado grandes para sincronizarlos.';

  @override
  String get syncErrSignInFirst => 'Inicia sesión primero en tu cuenta Vela.';

  @override
  String get addonErrNotFound => 'Ese addon no ofrece este recurso (404).';

  @override
  String addonErrResponded(String code) {
    return 'El addon respondió con un error ($code).';
  }

  @override
  String get addonErrTimeout => 'El addon tardó demasiado en responder.';

  @override
  String get addonErrUnreachable =>
      'No se pudo conectar con ese addon. Comprueba el enlace y tu conexión.';

  @override
  String get addonErrSecure =>
      'No se pudo establecer una conexión segura con ese addon.';

  @override
  String get addonErrInvalidJson => 'Esa URL no devolvió JSON válido.';

  @override
  String get addonErrUnexpected =>
      'El addon devolvió una respuesta inesperada.';

  @override
  String get addonErrInvalidManifest =>
      'Ese enlace no es un manifiesto de addon válido.';

  @override
  String get addonErrBadScheme =>
      'Ese enlace debe empezar por http:// o https://';

  @override
  String get addonErrPasteLink =>
      'Pega primero el enlace del manifiesto del addon.';

  @override
  String get addonErrAlreadyAdded => 'Ese addon ya está añadido.';

  @override
  String get addonErrLoadFailed => 'No se pudo cargar este addon.';

  @override
  String addonErrRequestFailed(String code) {
    return 'La solicitud falló ($code).';
  }

  @override
  String get addonErrRequestTimeout =>
      'La solicitud agotó el tiempo de espera.';

  @override
  String get addonErrConnect => 'No se pudo conectar con esa fuente.';

  @override
  String dlErrServer(String code) {
    return 'El servidor respondió HTTP $code.';
  }

  @override
  String get dlErrTooLarge => 'Ese archivo es demasiado grande (máx. 4 GB).';

  @override
  String get dlErrNotVideo => 'Ese enlace no devolvió un archivo de vídeo.';

  @override
  String get dlErrUnreachable =>
      'No se pudo conectar con ese enlace. Comprueba la URL y tu conexión.';

  @override
  String get dlErrTimeout => 'La descarga agotó el tiempo de espera.';

  @override
  String get dlErrFailed => 'No se pudo descargar ese archivo.';

  @override
  String get dlErrSave => 'No se pudo guardar el archivo en este dispositivo.';
}
