import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/biometric_auth.dart';
import '../l10n/l10n.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Viewer profiles: switch who is watching, add profiles, rename, delete and
/// optionally lock a profile with a 4-digit PIN. Sources are shared for the
/// whole account; library, progress, channel favourites and settings are
/// separate per profile.
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  Future<void> _openProfile(BuildContext context, Profile profile) async {
    final state = context.read<AppState>();
    if (profile.id == state.activeProfileId) return;
    if (!profile.hasPin) {
      await state.switchProfile(profile.id);
      if (context.mounted) Navigator.of(context).pop();
      return;
    }
    final switched = await showDialog<bool>(
      context: context,
      builder: (_) => _PinSwitchDialog(profile: profile),
    );
    if (switched == true && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _add(BuildContext context) async {
    final name = await showProfileNameDialog(context);
    if (name == null || !context.mounted) return;
    final state = context.read<AppState>();
    final created = await state.addProfile(name);
    if (created != null && context.mounted) Navigator.of(context).pop();
  }

  Future<void> _rename(BuildContext context, Profile profile) async {
    final name = await showProfileNameDialog(context, existing: profile);
    if (name == null || !context.mounted) return;
    await context.read<AppState>().renameProfile(profile.id, name);
  }

  Future<void> _managePin(BuildContext context, Profile profile) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _PinManageDialog(profile: profile),
    );
    if (result != null && context.mounted) {
      showVelaSnack(context, result == 'removed' ? 'Profile PIN removed' : 'Profile PIN saved');
    }
  }

  Future<void> _delete(BuildContext context, Profile profile) async {
    final state = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface,
        title: const Text('Delete profile?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        content: Text(
          'This removes ${profile.name}’s library, watch progress, channel favourites and settings from this device and from cloud sync. Shared sources (addons, playlists, Xtream) stay.',
          style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          TextButton(
            key: const Key('confirm-delete-profile'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Delete', style: TextStyle(color: VelaColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.deleteProfile(profile.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profiles = state.profiles;
    final canManage = state.canManageProfiles;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onDark: false,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Profiles', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
                children: [
                  Text(
                    'Each profile keeps its own library, watch progress, channel favourites, Home layout and playback/color settings. Sources (addons, playlists, Xtream) are shared across profiles.',
                    style: TextStyle(fontSize: 13, height: 1.5, color: VelaColors.muted),
                  ),
                  const SizedBox(height: 12),
                  if (canManage)
                    Row(
                      children: [
                        Icon(Icons.admin_panel_settings_outlined, size: 15, color: VelaColors.accentText),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Main is the account owner: only Main can add, rename or delete profiles and set, reset or remove PINs.',
                            style: TextStyle(fontSize: 11.5, height: 1.4, color: VelaColors.muted),
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      key: const Key('profiles-owner-notice'),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: VelaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: VelaColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 15, color: VelaColors.accentText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Switch-only: only the Main profile can add, rename or delete profiles and set or reset PINs.',
                              style: TextStyle(fontSize: 11.5, height: 1.4, color: VelaColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  for (final profile in profiles) ...[
                    _ProfileTile(
                      key: ValueKey('profile-tile-${profile.id}'),
                      profile: profile,
                      active: profile.id == state.activeProfileId,
                      canManage: canManage,
                      canDelete: canManage && profiles.length > 1 && profile.id != Profile.defaultId,
                      onTap: profile.id == state.activeProfileId ? null : () => _openProfile(context, profile),
                      onPin: () => _managePin(context, profile),
                      onRename: () => _rename(context, profile),
                      onDelete: () => _delete(context, profile),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (canManage) ...[
                    const SizedBox(height: 6),
                    PrimaryButton(
                      key: const Key('add-profile-button'),
                      label: 'New profile',
                      icon: Icons.person_add_alt_1_rounded,
                      height: 52,
                      onTap: () => _add(context),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    canManage
                        ? 'Tap another profile to switch to it. A new profile starts empty with default settings. Use the lock icon to require a 4-digit PIN — including after restarting the app. Resetting a PIN does not require the old PIN.'
                        : 'Tap another profile to switch to it. Locked profiles ask for their 4-digit PIN. Only Main can add, rename or delete profiles or reset PINs.',
                    style: TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    super.key,
    required this.profile,
    required this.active,
    required this.canManage,
    required this.canDelete,
    required this.onTap,
    required this.onPin,
    required this.onRename,
    required this.onDelete,
  });

  final Profile profile;
  final bool active;
  final bool canManage;
  final bool canDelete;
  final VoidCallback? onTap;
  final VoidCallback onPin;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final initial = profile.name.trim().isEmpty ? '?' : profile.name.trim().characters.first.toUpperCase();
    final subtitle = active ? 'Watching now' : (profile.hasPin ? 'Locked · PIN required to switch' : 'Tap to switch');
    return Material(
      color: active ? VelaColors.accent.withValues(alpha: 0.12) : VelaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: active ? VelaColors.accent.withValues(alpha: 0.55) : VelaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: active
                      ? LinearGradient(colors: [VelaColors.accent2, VelaColors.accent])
                      : LinearGradient(colors: VelaColors.isLight ? const [Color(0xFFC9C4BC), Color(0xFFA9A49C)] : const [Color(0xFF343847), Color(0xFF232634)]),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: active ? const Color(0xFF1B0A04) : VelaColors.textDim,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active ? VelaColors.accentText : VelaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(Icons.check_circle_rounded, size: 20, color: VelaColors.accent),
                ),
              if (canManage) ...[
                IconButton(
                  key: ValueKey('pin-profile-${profile.id}'),
                  tooltip: profile.hasPin ? 'Reset or remove PIN' : 'Set PIN',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    profile.hasPin ? Icons.lock_rounded : Icons.lock_open_outlined,
                    size: 18,
                    color: profile.hasPin ? VelaColors.accentText : VelaColors.muted,
                  ),
                  onPressed: onPin,
                ),
                IconButton(
                  key: ValueKey('rename-profile-${profile.id}'),
                  tooltip: 'Rename profile',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.edit_outlined, size: 18, color: VelaColors.muted),
                  onPressed: onRename,
                ),
              ] else if (profile.hasPin)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(Icons.lock_rounded, size: 18, color: VelaColors.accentText),
                ),
              if (canDelete)
                IconButton(
                  key: ValueKey('delete-profile-${profile.id}'),
                  tooltip: 'Delete profile',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline_rounded, size: 19, color: VelaColors.muted),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _pinField({
  required Key key,
  required TextEditingController controller,
  required String label,
  bool autofocus = false,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmitted,
}) {
  return TextField(
    key: key,
    controller: controller,
    autofocus: autofocus,
    obscureText: true,
    keyboardType: TextInputType.number,
    maxLength: 4,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 8),
    textInputAction: TextInputAction.done,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    decoration: InputDecoration(
      hintText: label,
      hintStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, letterSpacing: 0, color: VelaColors.muted),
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
    ),
  );
}

/// Asks for the PIN of a locked profile when switching to it.
class _PinSwitchDialog extends StatefulWidget {
  const _PinSwitchDialog({required this.profile});

  final Profile profile;

  @override
  State<_PinSwitchDialog> createState() => _PinSwitchDialogState();
}

class _PinSwitchDialogState extends State<_PinSwitchDialog> {
  final TextEditingController _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _useBiometrics() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final appState = context.read<AppState>();
    final outcome = await appState.switchProfileWithBiometrics(widget.profile.id);
    if (!mounted) return;
    if (outcome == BiometricOutcome.success) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = biometricOutcomeText(AppL10n.of(context), outcome);
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final pin = _pin.text;
    if (pin.length != 4) {
      setState(() => _error = 'Enter the 4-digit PIN.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final appState = context.read<AppState>();
    final ok = await appState.switchProfile(widget.profile.id, pin: pin);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    final cooldown = appState.pinCooldownRemaining(widget.profile.id);
    setState(() {
      _busy = false;
      _error = cooldown > 0 ? null : 'Wrong PIN. Try again.';
      _pin.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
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
    return AlertDialog(
      backgroundColor: VelaColors.surface,
      title: const Text('Enter PIN', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.profile.name} is locked. Enter its 4-digit PIN to switch.',
            style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
          ),
          const SizedBox(height: 14),
          _pinField(
            key: const Key('profile-pin-verify-input'),
            controller: _pin,
            label: '4-digit PIN',
            autofocus: true,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          if (appState.canUseBiometrics) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('profile-pin-biometric-button'),
                onPressed: _busy ? null : _useBiometrics,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(appState.biometricAvailability.face ? Icons.face_rounded : Icons.fingerprint_rounded, size: 19, color: VelaColors.accentText),
                label: Text('Use biometrics', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: VelaColors.accentText)),
              ),
            ),
          ],
          if (cooldown > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Too many attempts. Try again in ${cooldown}s.',
              key: const Key('profile-pin-cooldown'),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger),
            ),
          ] else if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, key: const Key('profile-pin-error'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        TextButton(
          key: const Key('profile-pin-verify-button'),
          onPressed: (_busy || cooldown > 0) ? null : _submit,
          child: Text(_busy ? 'Checking…' : 'Unlock'),
        ),
      ],
    );
  }
}

/// Owner-only dialog to set, reset or remove the 4-digit PIN of a profile.
/// The Main profile does not need the old PIN.
class _PinManageDialog extends StatefulWidget {
  const _PinManageDialog({required this.profile});

  final Profile profile;

  @override
  State<_PinManageDialog> createState() => _PinManageDialogState();
}

class _PinManageDialogState extends State<_PinManageDialog> {
  final TextEditingController _newPin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _newPin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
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
    final ok = await context.read<AppState>().setProfilePin(widget.profile.id, _newPin.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop('saved');
      return;
    }
    setState(() {
      _busy = false;
      _error = 'Only the Main profile can manage PINs.';
    });
  }

  Future<void> _remove() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await context.read<AppState>().removeProfilePin(widget.profile.id);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop('removed');
      return;
    }
    setState(() {
      _busy = false;
      _error = 'Only the Main profile can manage PINs.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = widget.profile.hasPin;
    return AlertDialog(
      backgroundColor: VelaColors.surface,
      title: Text(
        hasPin ? 'Reset profile PIN' : 'Set profile PIN',
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hasPin
                  ? 'Choose a new 4-digit PIN for ${widget.profile.name}, or remove the lock. Because you are in Main, the old PIN is not required.'
                  : 'A 4-digit PIN will be required to open ${widget.profile.name}, including after restarting the app. Only the Main profile can set or reset PINs.',
              style: TextStyle(fontSize: 13, height: 1.45, color: VelaColors.muted),
            ),
            const SizedBox(height: 14),
            _pinField(
              key: const Key('profile-pin-new'),
              controller: _newPin,
              label: hasPin ? 'New 4-digit PIN' : '4-digit PIN',
              autofocus: true,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 10),
            _pinField(
              key: const Key('profile-pin-confirm'),
              controller: _confirm,
              label: 'Confirm new PIN',
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _save(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, key: const Key('profile-pin-error'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: VelaColors.danger)),
            ],
          ],
        ),
      ),
      actions: [
        if (hasPin)
          TextButton(
            key: const Key('profile-pin-remove'),
            onPressed: _busy ? null : _remove,
            child: Text('Remove PIN', style: TextStyle(color: VelaColors.dangerSoft)),
          )
        else
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Cancel')),
        TextButton(
          key: const Key('profile-pin-save'),
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Working…' : 'Save'),
        ),
      ],
    );
  }
}

/// Asks for a profile name. Returns the trimmed name, or null if cancelled.
Future<String?> showProfileNameDialog(BuildContext context, {Profile? existing}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ProfileNameDialog(existing: existing),
  );
}

class _ProfileNameDialog extends StatefulWidget {
  const _ProfileNameDialog({this.existing});

  final Profile? existing;

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<_ProfileNameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.existing?.name ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: VelaColors.surface,
      title: Text(
        widget.existing == null ? 'New profile' : 'Rename profile',
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      ),
      content: TextField(
        key: const Key('profile-name-input'),
        controller: _controller,
        autofocus: true,
        maxLength: 24,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: 'Profile name',
          filled: true,
          fillColor: VelaColors.surface2,
          counterText: '',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: VelaColors.border),
          ),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        TextButton(
          key: const Key('profile-name-save'),
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
