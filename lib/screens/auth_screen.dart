import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/account_store.dart';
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
    _isCreate = !state.hasLocalAccount;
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
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      if (_isCreate) {
        await state.createAccount(
          email: _email.text,
          name: _name.text,
          password: _password.text,
        );
      } else {
        await state.signIn(email: _email.text, password: _password.text);
      }
      // On success the root gate swaps this screen out automatically.
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
      _password.selection = TextSelection(baseOffset: 0, extentOffset: _password.text.length);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  void _openLegal(LegalDoc doc) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => LegalScreen(doc: doc)));
  }

  @override
  Widget build(BuildContext context) {
    final headline = _isCreate ? 'Create your\naccount.' : 'Welcome\nback.';
    final lead = _isCreate
        ? 'One account keeps your sources, library and watch progress together — sign in before you add anything.'
        : 'Sign in to open your library, sources and watch progress.';
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GlowBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 46),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VelaWordmark(logoSize: 36, fontSize: 21),
                          const SizedBox(height: 34),
                          Text('ACCOUNT', style: velaEyebrowStyle),
                          const SizedBox(height: 12),
                          Text(headline, style: velaH1(context)),
                          const SizedBox(height: 14),
                          Text(lead, style: const TextStyle(fontSize: 15, height: 1.5, color: VelaColors.muted)),
                          const SizedBox(height: 26),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: VelaColors.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_isCreate) ...[
                                  TextField(
                                    key: const Key('auth-name'),
                                    controller: _name,
                                    enabled: !_busy,
                                    textCapitalization: TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    style: const TextStyle(fontSize: 14.5),
                                    decoration: const InputDecoration(
                                      labelText: 'Name (optional)',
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
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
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
                                    labelText: 'Password',
                                    helperText: _isCreate ? 'At least 8 characters' : null,
                                    helperStyle: const TextStyle(fontSize: 11.5, color: VelaColors.faint),
                                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: VelaColors.faint),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                      tooltip: _obscure ? 'Show password' : 'Hide password',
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
                                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFFF9B9B), height: 1.35),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                PrimaryButton(
                                  key: const Key('auth-submit'),
                                  label: _isCreate ? 'Create account' : 'Sign in',
                                  icon: _isCreate ? Icons.person_add_alt_1_rounded : Icons.login_rounded,
                                  loading: _busy,
                                  onTap: _busy ? null : _submit,
                                  height: 54,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(Icons.lock_outline_rounded, size: 14, color: VelaColors.faint),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  'Local-first: this account is stored on this device only. Encrypted cloud sync is coming in a later update.',
                                  style: const TextStyle(fontSize: 11.5, height: 1.45, color: VelaColors.faint),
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
                                const Text('By continuing you agree to our', style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                _inlineLink('Terms', () => _openLegal(LegalDoc.terms)),
                                const Text('&', style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                                _inlineLink('Privacy Policy', () => _openLegal(LegalDoc.privacy)),
                              ],
                            ),
                          ),
                        ],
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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, color: VelaColors.accent2, fontWeight: FontWeight.w600),
      ),
    );
  }
}
