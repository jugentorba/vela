import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/biometric_auth.dart';
import '../l10n/l10n.dart';
import '../data/account_store.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Full-screen gate shown when the active viewer profile has a PIN and has
/// not been unlocked in this session (e.g. after an app restart).
class ProfileLockScreen extends StatefulWidget {
  const ProfileLockScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProfileLockScreen> createState() => _ProfileLockScreenState();
}

class _ProfileLockScreenState extends State<ProfileLockScreen> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _checking = false;
  bool _bioChecking = false;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_checking) return;
    final l = AppL10n.of(context);
    final pin = _pin.text;
    if (pin.length != 4) {
      setState(() => _error = l.lockPinRequired);
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final appState = context.read<AppState>();
    final ok = await appState.unlockProfile(pin);
    if (!mounted) return;
    if (ok) return; // RootShell rebuilds and shows the tabs.
    final cooldown = appState.pinCooldownRemaining(widget.profile.id);
    setState(() {
      _checking = false;
      _error = cooldown > 0 ? null : l.lockWrongPin;
      _pin.clear();
    });
  }

  Future<void> _unlockWithBiometrics() async {
    if (_checking || _bioChecking) return;
    setState(() {
      _bioChecking = true;
      _error = null;
    });
    final appState = context.read<AppState>();
    final outcome = await appState.unlockActiveProfileWithBiometrics();
    if (!mounted) return;
    if (outcome == BiometricOutcome.success) return; // RootShell swaps the gate out.
    setState(() {
      _bioChecking = false;
      _error = biometricOutcomeText(AppL10n.of(context), outcome);
    });
  }

  Future<void> _openRecovery() async {
    final recovered = await showDialog<bool>(
      context: context,
      builder: (_) => const _ResetMainPinDialog(),
    );
    if (recovered == true && mounted) {
      _pin.clear();
      setState(() => _error = null);
    }
  }

  Future<void> _openEmailRecovery() async {
    final initialEmail = context.read<AppState>().knownAccountEmail ?? '';
    final recovered = await showDialog<bool>(
      context: context,
      builder: (_) => _EmailRecoverMainDialog(initialEmail: initialEmail),
    );
    if (recovered == true && mounted) {
      _pin.clear();
      setState(() => _error = null);
    }
  }

  Future<void> _goToMain() async {
    await context.read<AppState>().switchToMainForRecovery();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final l = AppL10n.of(context);
    final cooldown = appState.pinCooldownRemaining(widget.profile.id);
    if (cooldown > 0) {
      _cooldownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final remain = context.read<AppState>().pinCooldownRemaining(widget.profile.id);
        if (remain <= 0) {
          _cooldownTimer?.cancel();
          _cooldownTimer = null;
        }
        setState(() {});
      });
    } else if (_cooldownTimer != null) {
      _cooldownTimer!.cancel();
      _cooldownTimer = null;
    }
    final name = widget.profile.name.trim().isEmpty ? 'Main' : widget.profile.name.trim();
    final initial = name.characters.first.toUpperCase();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [VelaColors.accent2, VelaColors.accent]),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2),
                      boxShadow: [
                        BoxShadow(color: VelaColors.accent.withValues(alpha: 0.4), blurRadius: 28, offset: const Offset(0, 8)),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Color(0xFF1B0A04)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(name, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, size: 14, color: VelaColors.accentText),
                      const SizedBox(width: 5),
                      Text(l.lockTitle, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: VelaColors.accentText)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.lockPrompt(name),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    key: const Key('lock-pin-input'),
                    controller: _pin,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 4,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 12),
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _unlock(),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: VelaColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: VelaColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: VelaColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: VelaColors.accent, width: 1.5),
                      ),
                    ),
                  ),
                  if (cooldown > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      l.lockCooldown(cooldown),
                      key: const Key('lock-cooldown'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger),
                    ),
                  ] else if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      key: const Key('lock-unlock-button'),
                      label: _checking ? l.lockChecking : l.lockUnlock,
                      icon: Icons.lock_open_rounded,
                      height: 52,
                      onTap: (_checking || cooldown > 0) ? null : _unlock,
                    ),
                  ),
                  if (appState.canBiometricUnlockActiveProfile) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: GhostButton(
                        key: const Key('lock-biometric-button'),
                        label: _bioChecking ? l.lockWaitingBiometric : l.lockBiometric,
                        icon: appState.biometricAvailability.face ? Icons.face_rounded : Icons.fingerprint_rounded,
                        height: 50,
                        onTap: (_checking || _bioChecking) ? null : _unlockWithBiometrics,
                      ),
                    ),
                  ],
                  if (widget.profile.id == Profile.defaultId) ...[
                    // Recovery proves ownership with the Vela account stored on
                    // this device; guest sessions have no account.
                    if (appState.signedIn) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        key: const Key('lock-forgot-pin'),
                        onPressed: _checking ? null : _openRecovery,
                        child: Text(
                          l.lockForgotPasswordPin,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                        ),
                      ),
                      TextButton(
                        key: const Key('lock-recover-email'),
                        onPressed: _checking ? null : _openEmailRecovery,
                        child: Text(
                          l.lockForgotBoth,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                        ),
                      ),
                    ],
                  ] else ...[
                    const SizedBox(height: 4),
                    TextButton(
                      key: const Key('lock-go-main'),
                      onPressed: _checking ? null : _goToMain,
                      child: Text(
                        l.lockForgotThisPin,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  TextButton(
                    key: const Key('lock-sign-out'),
                    onPressed: _checking ? null : () => context.read<AppState>().signOut(),
                    child: Text(l.lockNotYou, style: TextStyle(fontSize: 12.5, color: VelaColors.muted)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


/// Recovery dialog shown on Main's lock gate: proves account ownership with
/// the Vela account password, then sets a new 4-digit PIN for Main.
class _ResetMainPinDialog extends StatefulWidget {
  const _ResetMainPinDialog();

  @override
  State<_ResetMainPinDialog> createState() => _ResetMainPinDialogState();
}

class _ResetMainPinDialogState extends State<_ResetMainPinDialog> {
  final TextEditingController _accountPassword = TextEditingController();
  final TextEditingController _newPin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _accountPassword.dispose();
    _newPin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_accountPassword.text.isEmpty) {
      setState(() => _error = 'Enter your Vela account password.');
      return;
    }
    if (_newPin.text.length != 4) {
      setState(() => _error = 'Enter a new 4-digit PIN.');
      return;
    }
    if (_newPin.text != _confirm.text) {
      setState(() => _error = 'PINs do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await context.read<AppState>().resetMainPinWithPassword(
          accountPassword: _accountPassword.text,
          newPin: _newPin.text,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = 'Wrong account password.';
    });
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: VelaColors.muted),
        counterText: '',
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

  Widget _pinInput({required Key key, required TextEditingController controller, required String hint}) {
    return TextField(
      key: key,
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 8),
      textInputAction: TextInputAction.done,
      onChanged: (_) => _clearError(),
      decoration: _decoration(hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: VelaColors.surface,
      title: const Text('Reset Main PIN', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Confirm it’s you with the Vela account password used to sign in on this device, then choose a new 4-digit PIN for Main. Only Main can be recovered here.',
              style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('reset-pin-account-password'),
              controller: _accountPassword,
              autofocus: true,
              obscureText: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
              decoration: _decoration('Vela account password'),
            ),
            const SizedBox(height: 10),
            _pinInput(key: const Key('reset-pin-new'), controller: _newPin, hint: 'New 4-digit PIN'),
            const SizedBox(height: 10),
            _pinInput(key: const Key('reset-pin-confirm'), controller: _confirm, hint: 'Confirm new PIN'),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const Key('reset-pin-error'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        TextButton(
          key: const Key('reset-pin-save'),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Checking…' : 'Reset PIN'),
        ),
      ],
    );
  }
}


/// Last-resort recovery shown on Main's lock gate when both the Vela account
/// password and Main's PIN are forgotten: confirms the account email stored on
/// this device, sets a new account password and a new Main PIN, and unlocks.
class _EmailRecoverMainDialog extends StatefulWidget {
  const _EmailRecoverMainDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_EmailRecoverMainDialog> createState() => _EmailRecoverMainDialogState();
}

class _EmailRecoverMainDialogState extends State<_EmailRecoverMainDialog> {
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail.trim());
  final TextEditingController _newPassword = TextEditingController();
  final TextEditingController _newPin = TextEditingController();
  final TextEditingController _confirmPin = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _newPassword.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your account email.');
      return;
    }
    if (_newPassword.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters for your new account password.');
      return;
    }
    if (_newPin.text.length != 4) {
      setState(() => _error = 'Choose a new 4-digit PIN.');
      return;
    }
    if (_newPin.text != _confirmPin.text) {
      setState(() => _error = 'PINs do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().recoverMainAccessWithEmail(
            email: email,
            newAccountPassword: _newPassword.text,
            newPin: _newPin.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not reset access. Check the email and try again.';
      });
    }
  }

  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: VelaColors.muted),
        prefixIcon: icon == null ? null : Icon(icon, size: 18, color: VelaColors.faint),
        counterText: '',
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

  Widget _pinInput({required Key key, required TextEditingController controller, required String hint}) {
    return TextField(
      key: key,
      controller: controller,
      enabled: !_busy,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 8),
      textInputAction: TextInputAction.done,
      onChanged: (_) => _clearError(),
      decoration: _decoration(hint),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: VelaColors.surface,
      title: const Text('Recover Main access', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Forgot both? Confirm the account email stored on this device, then choose a new Vela account password and a new 4-digit PIN for Main. Recovery is device-local — no email is sent in this version.',
              style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('recover-email'),
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration('Account email', icon: Icons.alternate_email_rounded),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('recover-new-password'),
              controller: _newPassword,
              enabled: !_busy,
              obscureText: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearError(),
              style: const TextStyle(fontSize: 14.5),
              decoration: _decoration('New account password (8+ characters)', icon: Icons.lock_outline_rounded),
            ),
            const SizedBox(height: 10),
            _pinInput(key: const Key('recover-new-pin'), controller: _newPin, hint: 'New 4-digit PIN for Main'),
            const SizedBox(height: 10),
            _pinInput(key: const Key('recover-confirm-pin'), controller: _confirmPin, hint: 'Confirm new PIN'),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const Key('recover-error'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        TextButton(
          key: const Key('recover-submit'),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Recovering…' : 'Reset password & PIN'),
        ),
      ],
    );
  }
}
