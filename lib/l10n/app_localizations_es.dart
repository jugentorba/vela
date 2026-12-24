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
      'Mantén tus fuentes, biblioteca, progreso y ajustes sincronizados entre dispositivos. Cifrado de extremo a extremo: el servidor no puede leerlos.';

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
}
