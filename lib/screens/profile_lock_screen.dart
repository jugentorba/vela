import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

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

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_checking) return;
    final pin = _pin.text;
    if (pin.length != 4) {
      setState(() => _error = 'Enter your 4-digit PIN.');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    final ok = await context.read<AppState>().unlockProfile(pin);
    if (!mounted) return;
    if (ok) return; // RootShell rebuilds and shows the tabs.
    setState(() {
      _checking = false;
      _error = 'Wrong PIN. Try again.';
      _pin.clear();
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

  @override
  Widget build(BuildContext context) {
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
                      Text('This profile is locked', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: VelaColors.accentText)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter the 4-digit PIN to watch as $name.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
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
                        borderSide: const BorderSide(color: VelaColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: VelaColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: VelaColors.accent, width: 1.5),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFFF6B6B))),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: PrimaryButton(
                      key: const Key('lock-unlock-button'),
                      label: _checking ? 'Checking…' : 'Unlock',
                      icon: Icons.lock_open_rounded,
                      height: 52,
                      onTap: _checking ? null : _unlock,
                    ),
                  ),
                  if (widget.profile.id == Profile.defaultId) ...[
                    const SizedBox(height: 4),
                    TextButton(
                      key: const Key('lock-forgot-pin'),
                      onPressed: _checking ? null : _openRecovery,
                      child: Text(
                        'Forgot PIN? Reset with account password',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.accentText),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  TextButton(
                    key: const Key('lock-sign-out'),
                    onPressed: _checking ? null : () => context.read<AppState>().signOut(),
                    child: const Text('Not you? Sign out', style: TextStyle(fontSize: 12.5, color: VelaColors.muted)),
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
        hintStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: VelaColors.muted),
        counterText: '',
        filled: true,
        fillColor: VelaColors.surface2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: VelaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: VelaColors.border),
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
            const Text(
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
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFFFF6B6B)),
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
