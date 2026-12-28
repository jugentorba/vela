import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_store.dart';
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'legal_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _isCreate = true;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    // Default: Sign in when this device already has an account (or when the
    // user asked for Sign in from guest mode); otherwise create one. Both
    // modes are always one tap apart in the switcher.
    _isCreate = !(state.hasLocalAccount || state.authPreferSignIn);
    state.authPreferSignIn = false;
    if (!_isCreate) {
      _email.text = state.knownAccountEmail ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppL10n.of(context);
    FocusScope.of(context).unfocus();
    // Capture the fields now: on success the gate swaps this screen out and
    // disposes the controllers before the awaits below resume.
    final email = _email.text;
    final password = _password.text;
    final name = _name.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      if (_isCreate) {
        try {
          await state.createAccount(email: email, name: name, password: password);
        } on AuthException catch (e) {
          // Sign up on a phone that already has an account: validate the new
          // credentials first, then offer to remove the existing local
          // account (its encrypted cloud backup is kept) and create the new one.
          if (e.message == 'An account already exists on this device. Sign in or delete it first.' && state.hasLocalAccount) {
            final normalized = email.trim().toLowerCase();
            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized)) {
              throw const AuthException('Enter a valid email address.');
            }
            if (password.length < 8) {
              throw const AuthException('Use at least 8 characters for your password.');
            }
            final replace = await _confirmReplaceAccount(state.knownAccountEmail ?? '');
            if (replace != true) {
              if (mounted) setState(() => _busy = false);
              return;
            }
            await state.removeLocalAccount();
            await state.createAccount(email: email, name: name, password: password);
          } else {
            rethrow;
          }
        }
      } else {
        try {
          await state.signIn(email: email, password: password);
        } on AuthException catch (e) {
          // A leftover local account on this device blocks signing in with
          // another account: local sign-in fails before the cloud is ever
          // consulted. Verify the entered credentials against the encrypted
          // cloud copy; if they match, offer to replace the local account and
          // restore the cloud data.
          if (state.hasLocalAccount && e.message == 'Email or password is incorrect.') {
            final check = await state.checkCloudSignIn(email: email, password: password);
            if (check == CloudSignInCheck.verified || check == CloudSignInCheck.noBackup) {
              final replace = await _confirmSwitchAccount(
                state.knownAccountEmail ?? '',
                email.trim().toLowerCase(),
                hasBackup: check == CloudSignInCheck.verified,
              );
              if (replace != true) {
                if (mounted) setState(() => _busy = false);
                return;
              }
              await state.removeLocalAccount();
              await state.signIn(email: email, password: password);
            } else if (check == CloudSignInCheck.damaged) {
              throw const AuthException(AppState.authErrCloudDamaged);
            } else {
              rethrow;
            }
          } else {
            rethrow;
          }
        }
      }
      // On success the root gate swaps this screen out automatically. Turn on
      // encrypted cloud sync automatically in the background (key derived from
      // the credentials just entered; built-in server; no prompts).
      unawaited(state.autoEnableSync(email: email, password: password));
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = localizedAuthError(l, e.message);
      });
      _password.selection = TextSelection(baseOffset: 0, extentOffset: _password.text.length);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.authGenericError;
      });
    }
  }

  void _openLegal(LegalDoc doc) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => LegalScreen(doc: doc)));
  }

  /// Asks before replacing the local account with a new one (the old account's
  /// encrypted cloud backup is kept).
  /// Sign-in with another account while a local account still exists on this
  /// device (e.g. a leftover test account). Confirming removes the local
  /// account (keeping its cloud backup) and restores [newEmail]'s cloud data.
  Future<bool?> _confirmSwitchAccount(String oldEmail, String newEmail, {required bool hasBackup}) {
    final l = AppL10n.of(context);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('switch-account-dialog'),
        backgroundColor: VelaColors.surface2,
        title: Text(l.authSwitchTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(
          hasBackup ? l.authSwitchBody(oldEmail, newEmail) : l.authSwitchNoBackupBody(oldEmail, newEmail),
          style: velaMutedStyle,
        ),
        actions: [
          TextButton(
            key: const Key('switch-account-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.commonCancel),
          ),
          TextButton(
            key: const Key('switch-account-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.authSwitchAction, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmReplaceAccount(String oldEmail) {
    final l = AppL10n.of(context);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('replace-account-dialog'),
        backgroundColor: VelaColors.surface2,
        title: Text(l.authReplaceTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.authReplaceBody(oldEmail), style: velaMutedStyle),
        actions: [
          TextButton(
            key: const Key('replace-account-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.commonCancel),
          ),
          TextButton(
            key: const Key('replace-account-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.authReplaceAction, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _setMode(bool create) {
    if (_busy || _isCreate == create) return;
    final state = context.read<AppState>();
    setState(() {
      _isCreate = create;
      _error = null;
      if (!create && _email.text.trim().isEmpty) _email.text = state.knownAccountEmail ?? '';
    });
  }

  Future<void> _continueAsGuest() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final state = context.read<AppState>();
    try {
      await state.continueAsGuest();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = localizedAuthError(AppL10n.of(context), e.message));
    }
  }

  Future<void> _openResetPassword() async {
    FocusScope.of(context).unfocus();
    await showDialog<void>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _email.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final appState = context.watch<AppState>();
    final hasLocalAccount = appState.hasLocalAccount;
    final headline = _isCreate ? l.authHeadlineCreate : l.authHeadlineSignIn;
    final lead = _isCreate ? l.authLeadCreate : l.authLeadSignIn;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GlowBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Centered, width-capped form column on tablets / wide windows.
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
                  child: Center(
                    child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: (constraints.maxHeight - 46).clamp(0.0, double.infinity)),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VelaWordmark(logoSize: 36, fontSize: 21),
                          const SizedBox(height: 34),
                          Text(l.authEyebrow, style: velaEyebrowStyle),
                          const SizedBox(height: 12),
                          Text(headline, style: velaH1(context)),
                          const SizedBox(height: 14),
                          Text(lead, style: TextStyle(fontSize: 15, height: 1.5, color: VelaColors.muted)),
                          const SizedBox(height: 26),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: VelaColors.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: VelaColors.tint(0.08)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _AuthModeSwitch(
                                  isCreate: _isCreate,
                                  onChanged: _busy ? null : _setMode,
                                ),
                                const SizedBox(height: 16),
                                if (_isCreate) ...[
                                  TextField(
                                    key: const Key('auth-name'),
                                    controller: _name,
                                    enabled: !_busy,
                                    textCapitalization: TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    style: const TextStyle(fontSize: 14.5),
                                    decoration: InputDecoration(
                                      labelText: l.authName,
                                      prefixIcon: Icon(Icons.person_outline_rounded, size: 20, color: VelaColors.faint),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextField(
                                  key: const Key('auth-email'),
                                  controller: _email,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.emailAddress,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textInputAction: TextInputAction.next,
                                  onSubmitted: (_) => _passwordFocus.requestFocus(),
                                  style: const TextStyle(fontSize: 14.5),
                                  decoration: InputDecoration(
                                    labelText: l.authEmail,
                                    prefixIcon: Icon(Icons.alternate_email_rounded, size: 20, color: VelaColors.faint),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  key: const Key('auth-password'),
                                  controller: _password,
                                  focusNode: _passwordFocus,
                                  enabled: !_busy,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _submit(),
                                  style: const TextStyle(fontSize: 14.5),
                                  decoration: InputDecoration(
                                    labelText: l.authPassword,
                                    helperText: _isCreate ? l.authPasswordHelper : null,
                                    helperStyle: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                      tooltip: _obscure ? l.authShowPassword : l.authHidePassword,
                                      icon: Icon(
                                        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                        size: 19,
                                        color: VelaColors.faint,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0x1FFF5A5A),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0x33FF5A5A)),
                                    ),
                                    child: Text(
                                      _error!,
                                      style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                PrimaryButton(
                                  key: const Key('auth-submit'),
                                  label: _isCreate ? l.authCreateAccount : l.authSignIn,
                                  icon: _isCreate ? Icons.person_add_alt_1_rounded : Icons.login_rounded,
                                  loading: _busy,
                                  onTap: _busy ? null : _submit,
                                  height: 54,
                                ),
                                if (!_isCreate) ...[
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      key: const Key('forgot-password-button'),
                                      onPressed: _busy ? null : _openResetPassword,
                                      child: Text(
                                        l.authForgotPassword,
                                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                                      ),
                                    ),
                                  ),
                                ],
                                if (!_isCreate && !hasLocalAccount) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    l.authSignInNewDeviceHint,
                                    key: const Key('auth-new-device-hint'),
                                    style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (!hasLocalAccount) ...[
                            const SizedBox(height: 16),
                            GhostButton(
                              key: const Key('auth-guest'),
                              label: l.authGuest,
                              icon: Icons.person_outline_rounded,
                              onTap: _busy ? null : _continueAsGuest,
                              height: 50,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l.authGuestHint,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, height: 1.4, color: VelaColors.faint),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(Icons.lock_outline_rounded, size: 14, color: VelaColors.faint),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  l.authLocalFirst,
                                  style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const SizedBox(height: 22),
                          Center(
                            child: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(l.authAgreePrefix, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                _inlineLink(l.authTerms, () => _openLegal(LegalDoc.terms)),
                                Text('&', style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                _inlineLink(l.authPrivacy, () => _openLegal(LegalDoc.privacy)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _inlineLink(String label, VoidCallback onTap) {
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
          child: Text(
            label,
            style: TextStyle(fontSize: 11.5, color: VelaColors.accent2, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}


/// Sign in / Sign up switcher shown at the top of the auth form, so a user on
/// a new device can always choose to sign in to an existing account instead of
/// being forced to create one (and vice versa).
class _AuthModeSwitch extends StatelessWidget {
  const _AuthModeSwitch({required this.isCreate, required this.onChanged});

  final bool isCreate;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: VelaColors.tint(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VelaColors.tint(0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _AuthModeTab(
              key: const Key('auth-tab-signin'),
              label: l.authTabSignIn,
              selected: !isCreate,
              onTap: onChanged == null ? null : () => onChanged!(false),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _AuthModeTab(
              key: const Key('auth-tab-signup'),
              label: l.authTabSignUp,
              selected: isCreate,
              onTap: onChanged == null ? null : () => onChanged!(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthModeTab extends StatelessWidget {
  const _AuthModeTab({super.key, required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? VelaColors.accent.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? VelaColors.accentText : VelaColors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Forgot-password dialog: resets the local account password when the email
/// matches the account stored on this device, then signs in with the new one.
class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail.trim());
  final TextEditingController _code = TextEditingController();
  final TextEditingController _newPassword = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  // Email-verified reset mode (when the sync server can send emails). Until
  // the check finishes — or when email reset is not configured — the dialog
  // shows the device-local reset that needs no network.
  bool _emailMode = false;
  bool _codeSent = false;
  String? _devCode;

  @override
  void initState() {
    super.initState();
    _checkEmailReset();
  }

  Future<void> _checkEmailReset() async {
    final ok = await context.read<AppState>().emailResetAvailable();
    if (!ok || !mounted) return;
    setState(() {
      _emailMode = true;
      _error = null;
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    final l = AppL10n.of(context);
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = l.resetEmailRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final devCode = await context.read<AppState>().requestPasswordResetCode(email);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _codeSent = true;
        _devCode = devCode;
        _error = null;
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = localizedAuthError(l, e.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.authGenericError;
      });
    }
  }

  Future<void> _submitEmailReset() async {
    if (_busy) return;
    final l = AppL10n.of(context);
    final email = _email.text.trim();
    final code = _code.text.trim();
    final password = _newPassword.text;
    if (email.isEmpty) {
      setState(() => _error = l.resetEmailRequired);
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l.resetCodeRequired);
      return;
    }
    if (password.length < 8) {
      setState(() => _error = l.resetPasswordTooShort);
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = l.resetMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().resetPasswordWithEmailCode(email: email, code: code, newPassword: password);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = localizedAuthError(l, e.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.authGenericError;
      });
    }
  }

  Widget _errorBox() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0x1FFF5A5A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x33FF5A5A)),
        ),
        child: Text(
          _error!,
          key: const Key('reset-password-error'),
          style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppL10n.of(context);
    final email = _email.text.trim();
    final password = _newPassword.text;
    if (email.isEmpty) {
      setState(() => _error = l.resetEmailRequired);
      return;
    }
    if (password.length < 8) {
      setState(() => _error = l.resetPasswordTooShort);
      return;
    }
    if (password != _confirm.text) {
      setState(() => _error = l.resetMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final appState = context.read<AppState>();
      await appState.resetPasswordWithEmail(email: email, newPassword: password);
      unawaited(appState.autoEnableSync(email: email, password: password));
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = localizedAuthError(l, e.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l.authGenericError;
      });
    }
  }

  InputDecoration _decoration({required String hint, IconData? icon}) => InputDecoration(
        labelText: hint,
        prefixIcon: icon == null ? null : Icon(icon, size: 19, color: VelaColors.faint),
        filled: true,
        fillColor: VelaColors.surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: VelaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: VelaColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: VelaColors.accent, width: 1.5),
        ),
      );

  Widget _buildEmailMode(BuildContext context, AppL10n l) {
    return AlertDialog(
      key: const Key('reset-email-dialog'),
      backgroundColor: VelaColors.surface,
      title: Text(l.resetEmailTitle, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.resetEmailBody, style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted)),
            const SizedBox(height: 14),
            TextField(
              key: const Key('reset-email'),
              controller: _email,
              enabled: !_busy && !_codeSent,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onChanged: (_) => _clearError(),
              onSubmitted: (_) => _codeSent ? null : _sendCode(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration(hint: l.resetEmailLabel, icon: Icons.alternate_email_rounded),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 12),
              Text(l.resetCodeSent(_email.text.trim()), style: TextStyle(fontSize: 12.5, height: 1.4, color: VelaColors.muted)),
              const SizedBox(height: 10),
              TextField(
                key: const Key('reset-code'),
                controller: _code,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 6,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _clearError(),
                style: const TextStyle(fontSize: 14.5, letterSpacing: 2),
                decoration: _decoration(hint: l.resetCodeLabel, icon: Icons.pin_outlined).copyWith(counterText: ''),
              ),
              if (_devCode != null) ...[
                const SizedBox(height: 8),
                Text(
                  l.resetDevCodeHint(_devCode!),
                  key: const Key('reset-dev-code'),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: VelaColors.accentText),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                key: const Key('reset-new-password'),
                controller: _newPassword,
                enabled: !_busy,
                obscureText: true,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _clearError(),
                style: const TextStyle(fontSize: 14.5),
                decoration: _decoration(hint: l.resetNewPassword, icon: Icons.lock_outline_rounded),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('reset-confirm-password'),
                controller: _confirm,
                enabled: !_busy,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _clearError(),
                onSubmitted: (_) => _submitEmailReset(),
                style: const TextStyle(fontSize: 14.5),
                decoration: _decoration(hint: l.resetConfirm, icon: Icons.lock_outline_rounded),
              ),
            ],
            _errorBox(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l.commonCancel),
        ),
        if (!_codeSent)
          TextButton(
            key: const Key('reset-send-code'),
            onPressed: _busy ? null : _sendCode,
            child: Text(_busy ? l.resetSendingCode : l.resetSendCode),
          ),
        if (_codeSent) ...[
          TextButton(
            key: const Key('reset-change-email'),
            onPressed: _busy
                ? null
                : () => setState(() {
                      _codeSent = false;
                      _devCode = null;
                      _code.clear();
                      _error = null;
                    }),
            child: Text(l.resetChangeEmail),
          ),
          TextButton(
            key: const Key('reset-password-submit'),
            onPressed: _busy ? null : _submitEmailReset,
            child: Text(_busy ? l.resetBusy : l.resetSubmit),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    if (_emailMode) return _buildEmailMode(context, l);
    return AlertDialog(
      key: const Key('reset-local-dialog'),
      backgroundColor: VelaColors.surface,
      title: Text(l.resetTitle, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.resetBody,
              style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('reset-email'),
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration(hint: l.resetEmail, icon: Icons.alternate_email_rounded),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('reset-new-password'),
              controller: _newPassword,
              enabled: !_busy,
              obscureText: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration(hint: l.resetNewPassword, icon: Icons.lock_outline_rounded),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('reset-confirm-password'),
              controller: _confirm,
              enabled: !_busy,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onChanged: (_) => _clearError(),
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration(hint: l.resetConfirm, icon: Icons.lock_outline_rounded),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0x1FFF5A5A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x33FF5A5A)),
                ),
                child: Text(
                  _error!,
                  key: const Key('reset-password-error'),
                  style: TextStyle(fontSize: 12.5, color: VelaColors.dangerText, height: 1.35),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(l.commonCancel)),
        TextButton(
          key: const Key('reset-password-submit'),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l.resetBusy : l.resetSubmit),
        ),
      ],
    );
  }
}
