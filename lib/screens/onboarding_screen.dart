import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_playlist_sheet.dart';
import '../widgets/add_xtream_sheet.dart';
import '../widgets/add_webdav_sheet.dart';
import '../widgets/add_source_sheet.dart';
import '../widgets/common.dart';
import '../widgets/focus_ring.dart';
import 'local_media_screen.dart';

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

  Future<void> _addWebDav(BuildContext context) async {
    final server = await showAddWebDavSheet(context);
    if (server == null || !context.mounted) return;
    await context.read<AppState>().completeOnboarding();
  }

  Future<void> _openLocalFiles(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LocalMediaScreen()));
    if (!context.mounted) return;
    final state = context.read<AppState>();
    if (state.localMedia.isNotEmpty) await state.completeOnboarding();
  }

  Future<void> _skip(BuildContext context) async {
    await context.read<AppState>().completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GlowBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Centered, width-capped onboarding column on tablets / wide windows.
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
                  child: Center(
                    child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: (constraints.maxHeight - 48).clamp(0.0, double.infinity)),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VelaWordmark(logoSize: 36, fontSize: 21),
                          const SizedBox(height: 44),
                          Text(l.onboardingWelcome, style: velaEyebrowStyle),
                          const SizedBox(height: 14),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: l.onboardingTitleLead),
                                TextSpan(text: l.onboardingTitleAccent, style: TextStyle(color: VelaColors.accent2)),
                              ],
                            ),
                            style: velaH1(context),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l.onboardingLead,
                            style: TextStyle(fontSize: 15.5, height: 1.5, color: VelaColors.muted),
                          ),
                          const SizedBox(height: 30),
                          _SourceOption(
                            icon: Icons.link_rounded,
                            title: l.onboardingAddonTitle,
                            subtitle: l.onboardingAddonSubtitle,
                            onTap: () => _addSource(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.live_tv_rounded,
                            title: l.onboardingM3uTitle,
                            subtitle: l.onboardingM3uSubtitle,
                            onTap: () => _addPlaylist(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.cast_connected_rounded,
                            title: l.onboardingXtreamTitle,
                            subtitle: l.onboardingXtreamSubtitle,
                            onTap: () => _addXtream(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.folder_shared_outlined,
                            title: l.onboardingWebdavTitle,
                            subtitle: l.onboardingWebdavSubtitle,
                            onTap: () => _addWebDav(context),
                          ),
                          const SizedBox(height: 10),
                          _SourceOption(
                            icon: Icons.folder_rounded,
                            title: l.onboardingLocalTitle,
                            subtitle: l.onboardingLocalSubtitle,
                            onTap: () => _openLocalFiles(context),
                          ),
                          const Spacer(),
                          const SizedBox(height: 28),
                          PrimaryButton(
                            label: l.onboardingAddFirst,
                            onTap: () => _addSource(context),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: TextButton(
                              onPressed: () => _skip(context),
                              child: Text(
                                l.onboardingSkip,
                                style: TextStyle(color: VelaColors.muted, fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          Center(
                            child: Text(
                              l.onboardingLegal,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: VelaColors.faint),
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
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VelaColors.tint(0.045),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: VelaFocusRing(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: VelaColors.tint(0.07)),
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
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12.5, color: VelaColors.faint)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: VelaColors.faint, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
