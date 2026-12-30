import 'package:material_ui/material_ui.dart';

import '../core/biometric_auth.dart';
import 'app_localizations.dart';
import 'app_localizations_es.dart';

export 'app_localizations.dart';

/// Localization delegates for MaterialApp: the app's own strings plus the
/// material_ui-compatible Material/Cupertino/Widgets delegates (the generated
/// `AppL10n.localizationsDelegates` list points at flutter_localizations'
/// legacy classes, which material_ui does not recognise).
const List<LocalizationsDelegate<dynamic>> velaLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppL10n.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// Localized fallback message for a failed/cancelled biometric attempt.
/// The PIN is always available as the fallback.
String biometricOutcomeText(AppL10n l, BiometricOutcome outcome) {
  switch (outcome) {
    case BiometricOutcome.success:
      return '';
    case BiometricOutcome.cancelled:
      return l.bioCancelled;
    case BiometricOutcome.lockedOut:
      return l.bioLockedOut;
    case BiometricOutcome.unavailable:
      return l.bioUnavailable;
    case BiometricOutcome.failed:
      return l.bioFailed;
    case BiometricOutcome.error:
      return l.bioError;
  }
}

/// Maps the English messages thrown by AccountStore for the sign-in /
/// create-account / password-reset flows to the active locale. Messages that
/// aren't in this list pass through unchanged.
String localizedAuthError(AppL10n l, String message) {
  if (l is! AppL10nEs) return message;
  switch (message) {
    case 'An account already exists on this device. Sign in or delete it first.':
      return l.authErrAccountExists;
    case 'Enter a valid email address.':
      return l.authErrInvalidEmail;
    case 'Use at least 8 characters for your password.':
      return l.authErrPasswordShort;
    case 'No account exists on this device yet. Create one first.':
      return l.authErrNoAccount;
    case 'Email or password is incorrect.':
      return l.authErrBadCredentials;
    case 'That email doesn’t match the account on this device.':
      return l.authErrEmailMismatch;
    case 'Use at least 8 characters for your new password.':
      return l.authErrNewPasswordShort;
    case 'No account found.':
      return l.authErrAccountNotFound;
    case 'Name cannot be empty.':
      return l.authErrNameEmpty;
    case 'Could not reach the sync server. Check your connection and try again.':
      return l.authErrSyncUnreachable;
    case 'Cloud data is damaged or not in a Vela sync format.':
      return l.authErrCloudDamaged;
    case 'Too many reset emails requested. Wait a few minutes and try again.':
      return l.resetErrRateLimited;
    case 'Email reset is not available right now.':
      return l.resetErrNotAvailable;
    case 'Could not send the email. Try again later.':
      return l.resetErrEmailFailed;
    case 'That code is wrong. Check the email and try again.':
      return l.resetErrWrongCode;
    case 'That code has expired. Request a new code.':
      return l.resetErrCodeExpired;
    case 'Too many wrong codes. Request a new code.':
      return l.resetErrTooMany;
    case 'The reset session expired. Request a new code.':
      return l.resetErrSessionExpired;
    default:
      return message;
  }
}

/// Maps the English sync status/error messages produced by AppState and
/// SyncClient to the active locale. Unknown messages pass through unchanged.
String localizedSyncMessage(AppL10n l, String message) {
  if (l is! AppL10nEs) return message;
  final conflicts = RegExp(r'^Merged changes from another device · (\d+) conflicts? resolved$').firstMatch(message);
  if (conflicts != null) return l.syncMsgMergedConflicts(int.tryParse(conflicts.group(1)!) ?? 0);
  final status = RegExp(r'^Sync server responded with an error \((\d+)\)\.$').firstMatch(message);
  if (status != null) return l.syncErrServerStatus(status.group(1)!);
  switch (message) {
    case 'Encrypted backup created in the cloud':
      return l.syncMsgBackupCreated;
    case 'Restored your data from the cloud':
      return l.syncMsgRestored;
    case 'Restored your data from the cloud · security upgraded':
      return l.syncMsgRestoredUpgraded;
    case 'Synced to the cloud':
      return l.syncMsgSynced;
    case 'Updated from the cloud':
      return l.syncMsgUpdated;
    case 'Up to date':
      return l.syncMsgUpToDate;
    case 'Merged changes from another device':
      return l.syncMsgMerged;
    case 'Password reset · new encrypted backup uploaded':
      return l.syncMsgReset;
    case 'Wrong passphrase for the existing cloud data on this account.':
      return l.syncErrWrongPassphrase;
    case 'Cloud data uses a newer security format. Turn sync off and on again with your passphrase.':
      return l.syncErrNewerFormat;
    case 'Cloud data is damaged or not in a Vela sync format.':
      return l.syncErrDamaged;
    case 'Could not sync right now. Check the sync server and your connection.':
      return l.syncErrGeneric;
    case 'The sync server returned an unexpected response.':
      return l.syncErrUnexpected;
    case 'The sync server took too long to respond.':
      return l.syncErrTimeout;
    case 'Could not reach the sync server. Check the URL and your connection.':
      return l.syncErrUnreachable;
    case 'Could not make a secure connection to the sync server.':
      return l.syncErrSecure;
    case 'The sync server returned an invalid response.':
      return l.syncErrInvalid;
    case 'Your library and settings are too large to sync.':
      return l.syncErrTooLarge;
    case 'Sign in to your Vela account first.':
      return l.syncErrSignInFirst;
    default:
      return localizedAuthError(l, message);
  }
}
