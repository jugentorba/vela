import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_playlist_sheet.dart';
import '../widgets/add_xtream_sheet.dart';
import '../widgets/add_source_sheet.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _addSource(BuildContext context) async {
    final manifest = await showAddSourceSheet(context);
    if (manifest == null || !context.mounted) return;
    // The home screen appears with the new addon's rows; no snackbar here so
    // nothing animates across the onboarding -> home transition.
    await context.read<AppState>().completeOnboarding();
  }

  Future<void> _addPlaylist(BuildContext context) async {
    final cfg = await showAddPlaylistSheet(context);
    if (cfg == null || !context.mounted) return;
    await context.read<AppState>().completeOnboarding();
  }

  Future<void> _addXtream(BuildContext context) async {
    final account = await showAddXtreamSheet(context);
    if (account == null || !context.mounted) return;
    await context.read<AppState>().completeOnboarding();
  }

  void _comingSoon(BuildContext context, String feature) {
    showVelaSnack(context, '$feature is coming in a future update. Addon links work today.');
  }

  Future<void> _skip(BuildContext context) async {
    await context.read<AppState>().completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GlowBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VelaWordmark(logoSize: 36, fontSize: 21),
                          const SizedBox(height: 44),
                          const Text('WELCOME', style: velaEyebrowStyle),
                          const SizedBox(height: 14),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Your media,\n'),
                                TextSpan(text: 'your sources.', style: const TextStyle(color: VelaColors.accent2)),
                              ],
                            ),
                            style: velaH1(context),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Nothing is preloaded. Add what you want to watch — your addons, playlists, and files.',
                            style: TextStyle(fontSize: 15.5, height: 1.5, color: VelaColors.muted),
                          ),
                          const SizedBox(height: 30),
                          _SourceOption(
                            icon: Icons.link_rounded,
                            title: 'Addon link',
                            subtitle: 'Paste a manifest URL',
                            onTap: () => _addSource(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.live_tv_rounded,
                            title: 'M3U playlist',
                            subtitle: 'Link · Live TV channels',
                            onTap: () => _addPlaylist(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.cast_connected_rounded,
                            title: 'Xtream account',
                            subtitle: 'Server, username, password · Live TV',
                            onTap: () => _addXtream(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.folder_rounded,
                            title: 'Local files',
                            subtitle: 'Pick a folder on this device',
                            badge: 'Soon',
                            onTap: () => _comingSoon(context, 'Local files'),
                          ),
                          const Spacer(),
                          const SizedBox(height: 28),
                          PrimaryButton(
                            label: 'Add your first source',
                            onTap: () => _addSource(context),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: TextButton(
                              onPressed: () => _skip(context),
                              child: const Text(
                                'Skip for now',
                                style: TextStyle(color: VelaColors.muted, fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const Center(
                            child: Text(
                              'Only add sources you are allowed to access.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: VelaColors.faint),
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
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.045),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: VelaColors.accent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: VelaColors.accent2, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.2),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: VelaColors.muted, letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 12.5, color: VelaColors.faint)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF5C5964), size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
