import 'package:material_ui/material_ui.dart';

import '../core/biometric_auth.dart';
import 'app_localizations.dart';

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
