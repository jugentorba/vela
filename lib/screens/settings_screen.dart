import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/sync_client.dart';
import '../l10n/l10n.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/add_playlist_sheet.dart';
import '../widgets/add_source_sheet.dart';
import '../widgets/accent_sheet.dart';
import '../widgets/theme_sheet.dart';
import '../widgets/language_sheet.dart';
import '../widgets/audio_language_sheet.dart';
import '../widgets/focus_ring.dart';
import '../widgets/subtitle_style_sheet.dart';
import '../widgets/responsive.dart';
import '../widgets/add_xtream_sheet.dart';
import '../widgets/add_jellyfin_sheet.dart';
import '../widgets/add_webdav_sheet.dart';
import '../widgets/enable_sync_sheet.dart';
import '../widgets/common.dart';
import 'customize_screen.dart';
import 'jellyfin_browser_screen.dart';
import 'local_media_screen.dart';
import 'profiles_screen.dart';
import 'webdav_browser_screen.dart';
import 'xtream_library_screen.dart';
import 'legal_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _addSource(BuildContext context) async {
    final manifest = await showAddSourceSheet(context);
    if (manifest != null && context.mounted) showVelaSnack(context, AppL10n.of(context).settingsAddedName(manifest.name));
  }

  Future<void> _addPlaylist(BuildContext context) async {
    final cfg = await showAddPlaylistSheet(context);
    if (cfg != null && context.mounted) {
      final count = context.read<AppState>().countChannelsForPlaylist(cfg.url);
      showVelaSnack(context, AppL10n.of(context).settingsAddedChannels(cfg.name, count));
    }
  }

  Future<void> _enableSync(BuildContext context, AppState state) async {
    final ok = await showEnableSyncSheet(context);
    if (ok == true && context.mounted) {
      final msg = state.syncMessage;
      showVelaSnack(context, msg == null || msg.isEmpty ? AppL10n.of(context).settingsSyncOnStatus : localizedSyncMessage(AppL10n.of(context), msg));
    }
  }

  Future<void> _syncNow(BuildContext context, AppState state) async {
    try {
      await state.syncNow();
      if (context.mounted) {
        final msg = state.syncMessage;
        showVelaSnack(context, msg == null || msg.isEmpty ? AppL10n.of(context).settingsSynced : localizedSyncMessage(AppL10n.of(context), msg));
      }
    } on SyncException catch (e) {
      if (context.mounted) showVelaSnack(context, localizedSyncMessage(AppL10n.of(context), e.message));
    } catch (_) {
      if (context.mounted) showVelaSnack(context, AppL10n.of(context).settingsSyncFailed);
    }
  }

  Future<void> _turnOffSync(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsTurnOffSyncTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsTurnOffSyncBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonTurnOff, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.disableSync();
      if (context.mounted) showVelaSnack(context, l.settingsSyncTurnedOff);
    }
  }

  String _syncStatus(AppState state, AppL10n l) {
    if (state.syncBusy) return l.settingsSyncing;
    if (state.syncError != null) return l.settingsSyncNeedsAttention;
    if (state.syncMessage != null && state.syncMessage!.isNotEmpty) return localizedSyncMessage(l, state.syncMessage!);
    return l.settingsSyncOnStatus;
  }

  String _formatLastSync(AppL10n l, String localeCode, DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final hm = DateFormat('HH:mm', localeCode).format(local);
    if (local.year == now.year && local.month == now.month && local.day == now.day) return l.settingsTodayAt(hm);
    return '${DateFormat.MMMd(localeCode).format(local)}, $hm';
  }

  String _syncSubtitle(AppState state, AppL10n l, String localeCode) {
    // The server address is an implementation detail and never shown.
    final parts = <String>[
      l.settingsAutoSyncOn,
      if (state.lastSyncedAt != null) l.settingsLastSynced(_formatLastSync(l, localeCode, state.lastSyncedAt!)),
    ];
    return parts.join(' · ');
  }

  Future<void> _addXtream(BuildContext context) async {
    final account = await showAddXtreamSheet(context);
    if (account != null && context.mounted) {
      final count = context.read<AppState>().countChannelsForXtream(account);
      showVelaSnack(context, AppL10n.of(context).settingsAddedChannels(account.displayName, count));
    }
  }

  Future<void> _editXtream(BuildContext context, XtreamAccount account) async {
    final updated = await showAddXtreamSheet(context, existing: account);
    if (updated != null && context.mounted) {
      final count = context.read<AppState>().countChannelsForXtream(updated);
      showVelaSnack(context, AppL10n.of(context).settingsSavedChannels(updated.displayName, count));
    }
  }

  Future<void> _addWebDav(BuildContext context) async {
    final server = await showAddWebDavSheet(context);
    if (server != null && context.mounted) {
      showVelaSnack(context, AppL10n.of(context).settingsAddedName(server.displayName));
    }
  }

  void _openMediaServer(BuildContext context, MediaServerConfig server) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => server.kind == 'webdav' ? WebDavBrowserScreen(server: server) : JellyfinBrowserScreen(server: server),
    ));
  }

  Future<void> _addJellyfin(BuildContext context) async {
    final server = await showAddJellyfinSheet(context);
    if (server != null && context.mounted) {
      showVelaSnack(context, AppL10n.of(context).settingsAddedName(server.displayName));
    }
  }

  Future<void> _confirmRemoveMediaServer(BuildContext context, AppState state, MediaServerConfig server) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface,
        title: Text(l.settingsRemoveTitle(server.displayName), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsRemoveWebdavBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            key: const Key('confirm-remove-media-server'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonRemove, style: TextStyle(color: VelaColors.dangerSoft, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removeMediaServer(server.key);
      if (context.mounted) showVelaSnack(context, l.settingsRemoved(server.displayName));
    }
  }

  Future<void> _confirmRemoveXtream(BuildContext context, AppState state, XtreamAccount account) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsRemoveTitle(account.displayName), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsRemoveXtreamBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonRemove, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removeXtreamAccount(account.key);
      if (context.mounted) showVelaSnack(context, l.settingsRemoved(account.displayName));
    }
  }

  Future<void> _confirmRemovePlaylist(BuildContext context, AppState state, PlaylistConfig cfg) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsRemoveTitle(cfg.name), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsRemovePlaylistBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonRemove, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removePlaylist(cfg.url);
      if (context.mounted) showVelaSnack(context, l.settingsRemoved(cfg.name));
    }
  }

  Future<void> _confirmRemove(BuildContext context, AppState state, AddonConfig cfg, String name) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsRemoveTitle(name), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsRemoveAddonBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.commonRemove, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.removeAddon(cfg.url);
      if (context.mounted) showVelaSnack(context, l.settingsRemoved(name));
    }
  }

  Future<void> _editName(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final controller = TextEditingController(text: state.account?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsDisplayNameTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: TextField(
          key: const Key('account-name-field'),
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 14.5),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
          decoration: InputDecoration(hintText: l.settingsYourNameHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(l.commonSave, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final trimmed = result.trim();
    if (trimmed.isEmpty) {
      if (context.mounted) showVelaSnack(context, l.settingsNameEmpty);
      return;
    }
    try {
      await state.updateDisplayName(trimmed);
      if (context.mounted) showVelaSnack(context, l.settingsNameUpdated);
    } catch (_) {
      if (context.mounted) showVelaSnack(context, l.settingsNameUpdateFailed);
    }
  }

  Future<void> _signOut(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsSignOutTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsSignOutBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.settingsSignOut, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.signOut();
  }

  Future<void> _removeAccount(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('remove-account-dialog'),
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsRemoveAccountTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsRemoveAccountBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            key: const Key('remove-account-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.settingsRemoveAccountAction, style: TextStyle(color: VelaColors.accent2, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.removeLocalAccount();
  }

  Future<void> _deleteAccount(BuildContext context, AppState state) async {
    final l = AppL10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: VelaColors.surface2,
        title: Text(l.settingsDeleteAccountTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Text(l.settingsDeleteAccountBody, style: velaMutedStyle),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l.commonCancel)),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.settingsDeleteAccountAction, style: TextStyle(color: VelaColors.dangerSoft, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final localeCode = Localizations.localeOf(context).languageCode;
    return SafeArea(
      bottom: false,
      // Centered, width-capped column on tablets / wide windows.
      child: ReadableWidth(
        maxWidth: VelaLayout.maxSettingsWidth,
        child: ListView(
        // Restores the scroll position if the list is recreated (for example
        // around the player's landscape rotation / rail switch on iOS).
        key: const PageStorageKey('settings-list'),
        padding: const EdgeInsets.only(top: 14, bottom: 122),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
            child: Text(l.settingsTitle, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1.0)),
          ),
          _SectionLabel(l.sectionAccount),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: _withDividers([
                if (state.account == null)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        AddonLetterBadge(name: 'G', size: 46),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.settingsGuestTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l.settingsGuestSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: VelaColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        AddonLetterBadge(
                          name: (state.account!.name.isNotEmpty) ? state.account!.name : state.account!.email,
                          size: 46,
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.account!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.account!.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: VelaColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (state.account == null) ...[
                  _NavRow(
                    key: const Key('settings-guest-sign-in'),
                    icon: Icons.login_rounded,
                    title: l.authSignIn,
                    onTap: () => state.exitGuest(preferSignIn: true),
                  ),
                  _NavRow(
                    key: const Key('settings-guest-create'),
                    icon: Icons.person_add_alt_1_rounded,
                    title: l.authCreateAccount,
                    onTap: () => state.exitGuest(preferSignIn: false),
                  ),
                ] else ...[
                  _NavRow(icon: Icons.badge_outlined, title: l.settingsEditName, onTap: () => _editName(context, state)),
                  _ActionRow(icon: Icons.logout_rounded, title: l.settingsSignOut, onTap: () => _signOut(context, state)),
                  _ActionRow(
                    key: const Key('settings-remove-account'),
                    icon: Icons.person_remove_outlined,
                    title: l.settingsRemoveAccount,
                    onTap: () => _removeAccount(context, state),
                  ),
                  _ActionRow(
                    icon: Icons.delete_forever_outlined,
                    title: l.settingsDeleteRow,
                    destructive: true,
                    onTap: () => _deleteAccount(context, state),
                  ),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l.sectionSync),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: state.syncEnabled ? const Color(0x222FBF8F) : VelaColors.tint(0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          state.syncEnabled ? Icons.cloud_done_rounded : Icons.cloud_off_outlined,
                          size: 21,
                          color: state.syncEnabled ? VelaColors.positive : VelaColors.muted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.syncEnabled ? _syncStatus(state, l) : l.settingsEncryptedSync,
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              state.syncEnabled
                                  ? _syncSubtitle(state, l, localeCode)
                                  : (state.signedIn ? l.settingsSyncBody : l.settingsGuestSyncBody),
                              style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted),
                            ),
                            if (state.syncError != null && (state.syncEnabled || state.syncConfig == null)) ...[
                              const SizedBox(height: 6),
                              Text(localizedSyncMessage(l, state.syncError!), style: TextStyle(fontSize: 11.5, height: 1.35, color: VelaColors.dangerText)),
                            ] else if (state.syncEnabled && state.syncMessage != null) ...[
                              const SizedBox(height: 4),
                              Text(localizedSyncMessage(l, state.syncMessage!), style: TextStyle(fontSize: 11.5, color: VelaColors.positive, fontWeight: FontWeight.w600)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.signedIn) Divider(height: 1, indent: 14, endIndent: 14, color: VelaColors.divider),
                if (state.signedIn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: state.syncEnabled
                      ? Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: GhostButton(
                                    label: state.syncBusy ? l.settingsSyncing : l.settingsSyncNow,
                                    icon: Icons.sync_rounded,
                                    onTap: state.syncBusy ? null : () => _syncNow(context, state),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GhostButton(
                                    label: l.commonTurnOff,
                                    icon: Icons.cloud_off_outlined,
                                    onTap: state.syncBusy ? null : () => _turnOffSync(context, state),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: GhostButton(
                                key: const Key('sync-details-button'),
                                label: l.syncDetailsTitle,
                                icon: Icons.fact_check_outlined,
                                height: 42,
                                onTap: () => _showSyncDetails(context),
                              ),
                            ),
                          ],
                        )
                      : GhostButton(
                          label: l.settingsSyncTurnOn,
                          icon: Icons.cloud_upload_outlined,
                          onTap: state.syncBusy ? null : () => _enableSync(context, state),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l.sectionSources),
          if (state.addons.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
              child: _HintBox(
                icon: Icons.extension_outlined,
                text: l.settingsNoSources,
              ),
            )
          else
            for (final cfg in state.addons) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: _AddonTile(
                  cfg: cfg,
                  manifest: state.manifests[cfg.url],
                  error: state.addonErrors[cfg.url] == null ? null : localizedAddonError(l, state.addonErrors[cfg.url]!),
                  onToggle: (v) => state.setAddonEnabled(cfg.url, v),
                  onRemove: () => _confirmRemove(
                    context,
                    state,
                    cfg,
                    state.manifests[cfg.url]?.name ?? Uri.tryParse(cfg.url)?.host ?? l.settingsThisAddon,
                  ),
                ),
              ),
            ],
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GhostButton(
                  label: l.settingsAddSource,
                  icon: Icons.add_link_rounded,
                  onTap: () => _addSource(context),
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: l.settingsAddM3u,
                  icon: Icons.playlist_add_rounded,
                  onTap: () => _addPlaylist(context),
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: l.settingsAddXtream,
                  icon: Icons.cast_connected_rounded,
                  onTap: () => _addXtream(context),
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: l.settingsAddWebdav,
                  icon: Icons.folder_shared_outlined,
                  onTap: () => _addWebDav(context),
                ),
                const SizedBox(height: 8),
                GhostButton(
                  label: l.settingsAddJellyfin,
                  icon: Icons.subscriptions_outlined,
                  onTap: () => _addJellyfin(context),
                ),
                const SizedBox(height: 12),
                _Panel(
                  children: [
                    _NavRow(
                      icon: Icons.folder_outlined,
                      title: state.localMedia.isEmpty ? l.settingsLocalFiles : l.settingsLocalFilesCount(state.localMedia.length),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LocalMediaScreen())),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (state.playlists.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final cfg in state.playlists) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: _PlaylistTile(
                  cfg: cfg,
                  channelCount: state.countChannelsForPlaylist(cfg.url),
                  error: state.playlistErrors[cfg.url],
                  loading: state.playlistsLoading,
                  onToggle: (v) => state.setPlaylistEnabled(cfg.url, v),
                  onRemove: () => _confirmRemovePlaylist(context, state, cfg),
                ),
              ),
            ],
          ],
          if (state.xtreamAccounts.isNotEmpty) ...[
            const SizedBox(height: 2),
            for (final account in state.xtreamAccounts) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: _XtreamTile(
                  account: account,
                  channelCount: state.countChannelsForXtream(account),
                  error: state.xtreamErrors[account.key],
                  loading: state.xtreamLoading,
                  onToggle: (v) => state.setXtreamEnabled(account.key, v),
                  onOpen: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => XtreamLibraryScreen(account: account))),
                  onEdit: () => _editXtream(context, account),
                  onRemove: () => _confirmRemoveXtream(context, state, account),
                ),
              ),
            ],
          ],
          if (state.mediaServers.isNotEmpty) ...[
            const SizedBox(height: 2),
            for (final server in state.mediaServers) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: _MediaServerTile(
                  server: server,
                  onOpen: () => _openMediaServer(context, server),
                  onToggle: (v) => state.setMediaServerEnabled(server.key, v),
                  onRemove: () => _confirmRemoveMediaServer(context, state, server),
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
          _SectionLabel(l.sectionCustomization),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: _withDividers([
                _NavRow(
                  icon: Icons.people_alt_outlined,
                  title: l.settingsProfiles,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilesScreen())),
                ),
                _NavRow(
                  icon: Icons.dashboard_customize_outlined,
                  title: l.settingsHomeLayout,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CustomizeScreen())),
                ),
                _NavRow(
                  icon: Icons.palette_outlined,
                  title: l.settingsAccentColor,
                  onTap: () => showAccentColorSheet(context),
                ),
                _NavRow(
                  icon: Icons.contrast_rounded,
                  title: l.settingsTheme,
                  onTap: () => showThemeSheet(context),
                ),
                _NavRow(
                  key: const Key('language-row'),
                  icon: Icons.language_rounded,
                  title: l.settingsLanguage,
                  onTap: () => showLanguageSheet(context),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l.sectionPlayback),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: _withDividers([
                _SwitchRow(
                  title: l.settingsAutoPickTitle,
                  subtitle: l.settingsAutoPickSubtitle,
                  value: state.settings.autoPickBestSource,
                  onChanged: (v) => state.setAutoPick(v),
                ),
                _SwitchRow(
                  title: l.settingsFastStartTitle,
                  subtitle: l.settingsFastStartSubtitle,
                  value: state.settings.fastStart,
                  onChanged: (v) => state.setFastStart(v),
                ),
                _SwitchRow(
                  title: l.settingsPreferLighter,
                  subtitle: l.settingsPreferLighterSubtitle,
                  value: state.settings.preferLighterStreams,
                  onChanged: (v) => state.setPreferLighterStreams(v),
                ),
                _SwitchRow(
                  title: l.settingsAutoplayNextTitle,
                  subtitle: l.settingsAutoplayNextSubtitle,
                  value: state.settings.autoplayNext,
                  onChanged: (v) => state.setAutoplayNext(v),
                ),
                _SwitchRow(
                  title: l.settingsAutoSkipIntroTitle,
                  subtitle: l.settingsAutoSkipIntroSubtitle,
                  value: state.settings.autoSkipIntro,
                  onChanged: (v) => state.setAutoSkipIntro(v),
                ),
                _SwitchRow(
                  title: l.settingsRelockTitle,
                  subtitle: l.settingsRelockSubtitle,
                  value: state.settings.relockOnBackground,
                  onChanged: (v) => state.setRelockOnBackground(v),
                ),
                _SwitchRow(
                  title: l.settingsBiometricTitle,
                  subtitle: l.settingsBiometricSubtitle,
                  value: state.settings.biometricUnlock,
                  onChanged: (v) => state.setBiometricUnlock(v),
                ),
                _QualityBlock(
                  value: state.settings.preferredQuality,
                  onChanged: (v) => state.setPreferredQuality(v),
                ),
                _NavRow(
                  key: const Key('audio-language-row'),
                  icon: Icons.record_voice_over_outlined,
                  title: l.settingsAudioLanguage,
                  onTap: () => showAudioLanguageSheet(context),
                ),
                _SwitchRow(
                  title: l.settingsCamTitle,
                  subtitle: l.settingsCamSubtitle,
                  value: state.settings.allowCamSources,
                  onChanged: (v) => state.setAllowCamSources(v),
                ),
                _NavRow(
                  key: const Key('subtitle-style-row'),
                  icon: Icons.closed_caption_rounded,
                  title: l.settingsSubtitleAppearance,
                  onTap: () => showSubtitleStyleSheet(context),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l.sectionLegal),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: _withDividers([
                _NavRow(
                  icon: Icons.gavel_rounded,
                  title: l.settingsTerms,
                  onTap: () => _openLegal(context, LegalDoc.terms),
                ),
                _NavRow(
                  icon: Icons.rule_rounded,
                  title: l.settingsAcceptableUse,
                  onTap: () => _openLegal(context, LegalDoc.acceptableUse),
                ),
                _NavRow(
                  icon: Icons.privacy_tip_outlined,
                  title: l.settingsPrivacy,
                  onTap: () => _openLegal(context, LegalDoc.privacy),
                ),
                _NavRow(
                  icon: Icons.copyright_rounded,
                  title: l.settingsCopyright,
                  onTap: () => _openLegal(context, LegalDoc.copyright),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel(l.sectionAbout),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _Panel(
              children: _withDividers([
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const VelaLogo(size: 42),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Vela', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(l.settingsVersion('1.54.0 (M55)'), style: TextStyle(fontSize: 12, color: VelaColors.muted)),
                            const SizedBox(height: 8),
                            Text(
                              l.settingsAboutBody,
                              style: velaMutedStyle.copyWith(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _NavRow(
                  icon: Icons.description_outlined,
                  title: l.settingsLicenses,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Vela',
                    applicationVersion: '1.54.0',
                    applicationLegalese: l.settingsLegalese,
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Text(
              l.settingsDisclaimer,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: VelaColors.faint, height: 1.5),
            ),
          ),
        ],
        ),
      ),
    );
  }

  static List<Widget> _withDividers(List<Widget> children) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      out.add(children[i]);
      if (i < children.length - 1) {
        out.add(Divider(height: 1, indent: 14, endIndent: 14, color: VelaColors.divider));
      }
    }
    return out;
  }

  static void _openLegal(BuildContext context, LegalDoc doc) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => LegalScreen(doc: doc)));
  }
}

class _PlaylistTile extends StatelessWidget {
  const _PlaylistTile({
    required this.cfg,
    required this.channelCount,
    required this.error,
    required this.loading,
    required this.onToggle,
    required this.onRemove,
  });

  final PlaylistConfig cfg;
  final int channelCount;
  final String? error;
  final bool loading;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final uri = Uri.tryParse(cfg.url);
    final host = uri == null ? cfg.url : '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
    final String subtitle;
    if (!cfg.enabled) {
      subtitle = l.settingsDisabledHost(host);
    } else if (loading && channelCount == 0 && error == null) {
      subtitle = l.settingsLoadingHost(host);
    } else if (error != null && channelCount == 0) {
      subtitle = l.settingsLoadFailedHost(host);
    } else {
      subtitle = l.settingsChannelsHost(channelCount, host);
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      decoration: BoxDecoration(
        color: VelaColors.tint(0.035),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VelaColors.tint(0.07)),
      ),
      // Hide trailing switches/actions when transiently very narrow instead
      // of overflowing; at normal widths every control is shown.
      child: LayoutBuilder(builder: (context, row) {
        final compact = row.maxWidth < 230;
        return Row(
        children: [
          Opacity(
            opacity: cfg.enabled ? 1 : 0.45,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [VelaColors.accent2, VelaColors.accent],
                ),
              ),
              child: const Icon(Icons.live_tv_rounded, color: Color(0xFF1A0B05), size: 21),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cfg.name.isNotEmpty ? cfg.name : host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: cfg.enabled ? VelaColors.text : VelaColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                ),
                if (cfg.enabled && error != null && channelCount == 0) ...[
                  const SizedBox(height: 5),
                  Text(error!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.dangerText)),
                ],
              ],
            ),
          ),
          if (!compact) ...[
            Switch(value: cfg.enabled, onChanged: onToggle),
            IconButton(
              onPressed: onRemove,
              tooltip: l.settingsRemovePlaylist,
              icon: Icon(Icons.delete_outline_rounded, size: 21, color: VelaColors.muted),
            ),
          ],
        ],
        );
      }),
    );
  }
}

class _XtreamTile extends StatelessWidget {
  const _XtreamTile({
    required this.account,
    required this.channelCount,
    required this.error,
    required this.loading,
    required this.onToggle,
    required this.onOpen,
    required this.onEdit,
    required this.onRemove,
  });

  final XtreamAccount account;
  final int channelCount;
  final String? error;
  final bool loading;
  final ValueChanged<bool> onToggle;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final hostInfo = '${account.username}@${account.host}';
    final String subtitle;
    if (!account.enabled) {
      subtitle = l.settingsDisabledHost(hostInfo);
    } else if (loading && channelCount == 0 && error == null) {
      subtitle = l.settingsLoadingHost(hostInfo);
    } else if (error != null && channelCount == 0) {
      subtitle = l.settingsConnectFailedHost(hostInfo);
    } else {
      subtitle = l.settingsChannelsHost(channelCount, hostInfo);
    }
    return GestureDetector(
      key: ValueKey('xtream-tile-${account.key}'),
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
        decoration: BoxDecoration(
          color: VelaColors.tint(0.035),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: VelaColors.tint(0.07)),
        ),
        child: LayoutBuilder(builder: (context, row) {
        final compact = row.maxWidth < 230;
        return Row(
        children: [
          Opacity(
            opacity: account.enabled ? 1 : 0.45,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7FB6FF), Color(0xFF2A55B8)],
                ),
              ),
              child: const Icon(Icons.cast_connected_rounded, color: Colors.white, size: 21),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: account.enabled ? VelaColors.text : VelaColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                ),
                if (account.enabled && error != null && channelCount == 0) ...[
                  const SizedBox(height: 5),
                  Text(error!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.dangerText)),
                ],
              ],
            ),
          ),
          if (!compact) ...[
            Switch(value: account.enabled, onChanged: onToggle),
            IconButton(
              key: ValueKey('edit-xtream-${account.key}'),
              onPressed: onEdit,
              tooltip: l.settingsEditXtream,
              icon: Icon(Icons.edit_outlined, size: 20, color: VelaColors.muted),
            ),
            IconButton(
              onPressed: onRemove,
              tooltip: l.settingsRemoveXtream,
              icon: Icon(Icons.delete_outline_rounded, size: 21, color: VelaColors.muted),
            ),
          ],
        ],
        );
        }),
      ),
    );
  }
}

class _MediaServerTile extends StatelessWidget {
  const _MediaServerTile({
    required this.server,
    required this.onOpen,
    required this.onToggle,
    required this.onRemove,
  });

  final MediaServerConfig server;
  final VoidCallback onOpen;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final label = server.kind == 'webdav' ? 'WebDAV' : (server.kind == 'emby' ? 'Emby' : 'Jellyfin');
    final subtitle = server.enabled ? '$label · ${server.username}@${server.host}' : l.settingsDisabledServer(label, server.host);
    return Material(
      color: VelaColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: VelaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('webdav-tile-${server.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
          child: LayoutBuilder(builder: (context, row) {
          final compact = row.maxWidth < 230;
          return Row(
            children: [
              Opacity(
                opacity: server.enabled ? 1 : 0.45,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (server.kind == 'webdav' ? VelaColors.green : VelaColors.purple).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    server.kind == 'webdav' ? Icons.folder_shared_outlined : Icons.subscriptions_outlined,
                    color: server.kind == 'webdav' ? VelaColors.green : VelaColors.purple,
                    size: 21,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      server.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: server.enabled ? VelaColors.text : VelaColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.faint)),
                  ],
                ),
              ),
              if (!compact) ...[
                Switch(value: server.enabled, onChanged: onToggle),
                IconButton(
                  key: ValueKey('webdav-remove-${server.id}'),
                  onPressed: onRemove,
                  tooltip: l.settingsRemoveMediaServer,
                  icon: Icon(Icons.delete_outline_rounded, size: 21, color: VelaColors.muted),
                ),
              ],
            ],
          );
          }),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: VelaColors.faint),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VelaColors.tint(0.035),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: VelaColors.tint(0.07)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _HintBox extends StatelessWidget {
  const _HintBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VelaColors.tint(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VelaColors.tint(0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: VelaColors.faint),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: velaMutedStyle)),
        ],
      ),
    );
  }
}

class _AddonTile extends StatelessWidget {
  const _AddonTile({
    required this.cfg,
    required this.manifest,
    required this.error,
    required this.onToggle,
    required this.onRemove,
  });

  final AddonConfig cfg;
  final AddonManifest? manifest;
  final String? error;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final uri = Uri.tryParse(cfg.url);
    final host = uri == null ? cfg.url : '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
    final name = manifest?.name ?? host;
    final subtitle = !cfg.enabled
        ? l.settingsDisabled
        : manifest != null
            ? 'v${manifest!.version} · ${manifest!.types.join(', ')}'
            : l.settingsLoadFailed;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      decoration: BoxDecoration(
        color: VelaColors.tint(0.035),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VelaColors.tint(0.07)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Opacity(opacity: cfg.enabled ? 1 : 0.45, child: AddonLetterBadge(name: name, size: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: cfg.enabled ? VelaColors.text : VelaColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$subtitle · $host',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: VelaColors.faint),
                ),
                if (cfg.enabled && error != null && manifest == null) ...[
                  const SizedBox(height: 5),
                  Text(error!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: VelaColors.dangerText)),
                ],
              ],
            ),
          ),
          Switch(value: cfg.enabled, onChanged: onToggle),
          IconButton(
            onPressed: onRemove,
            tooltip: l.settingsRemoveAddon,
            icon: Icon(Icons.delete_outline_rounded, size: 21, color: VelaColors.muted),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? VelaColors.dangerSoft : VelaColors.text;
    return InkWell(
      onTap: onTap,
      child: VelaFocusRing(
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 20, color: destructive ? VelaColors.dangerSoft : VelaColors.muted),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QualityBlock extends StatelessWidget {
  const _QualityBlock({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final choices = [('best', l.settingsQualityBest), ('1080p', l.settingsQuality1080), ('720p', l.settingsQuality720)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.settingsPreferredQuality, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(
            l.settingsPreferredQualityBody,
            style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (key, label) in choices) ...[
                Expanded(
                  child: _PillChoice(
                    label: label,
                    selected: value == key,
                    onTap: () => onChanged(key),
                  ),
                ),
                if (key != '720p') const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PillChoice extends StatelessWidget {
  const _PillChoice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VelaColors.accent : VelaColors.tint(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: selected ? VelaColors.accent : VelaColors.tint(0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: selected ? const Color(0xFF1B0A04) : VelaColors.textDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({super.key, required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: VelaFocusRing(
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 20, color: VelaColors.muted),
              const SizedBox(width: 13),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, size: 20, color: VelaColors.faint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats the last-sync timestamp: today shows only the time, older days add
/// the short date (mirrors the Sync card subtitle).
String _formatSyncTime(AppL10n l, String localeCode, DateTime dt) {
  final local = dt.toLocal();
  final now = DateTime.now();
  final hm = DateFormat('HH:mm', localeCode).format(local);
  if (local.year == now.year && local.month == now.month && local.day == now.day) return l.settingsTodayAt(hm);
  return '${DateFormat.MMMd(localeCode).format(local)}, $hm';
}

Future<void> _showSyncDetails(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SyncDetailsSheet(),
  );
}

/// Read-only sync diagnostics (M45): current status, last sync time, whether
/// local changes are waiting to upload, the encryption/KDF in use and how many
/// items of each kind are part of the encrypted backup. Local video files are
/// explicitly device-only. Includes a "Sync now" action.
class _SyncDetailsSheet extends StatelessWidget {
  const _SyncDetailsSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final l = AppL10n.of(context);
    final localeCode = Localizations.localeOf(context).toLanguageTag();
    final cfg = state.syncConfig;
    final error = state.syncError;
    final busy = state.syncBusy;
    final statusText = busy ? l.settingsSyncing : (error != null ? l.settingsSyncNeedsAttention : l.settingsSyncOnStatus);
    final last = state.lastSyncedAt;
    final lastText = last == null ? l.syncDetailsNever : _formatSyncTime(l, localeCode, last);
    final pending = state.syncHasPendingChanges;
    final rounds = (cfg?.kdfVersion ?? 2) >= 2 ? '210,000' : '60,000';

    Widget row(String label, String value, {Key? key, Color? valueColor}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: VelaColors.muted))),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  key: key,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? VelaColors.text),
                ),
              ),
            ],
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: VelaColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: VelaColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(color: VelaColors.tint(0.2), borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.cloud_done_rounded, size: 22, color: VelaColors.accent),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l.syncDetailsTitle, style: velaH2(context))),
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      tooltip: l.spClose,
                      size: 36,
                      iconSize: 18,
                      onDark: false,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                row(l.syncDetailsStatus, statusText,
                    key: const Key('sync-details-status'),
                    valueColor: error != null ? VelaColors.dangerText : (pending ? VelaColors.accent : VelaColors.positive)),
                row(l.syncDetailsLastSynced, lastText, key: const Key('sync-details-last')),
                row(
                  l.syncDetailsChanges,
                  pending ? l.syncDetailsPending : l.syncDetailsUpToDate,
                  key: const Key('sync-details-changes'),
                  valueColor: pending ? VelaColors.accent : VelaColors.positive,
                ),
                row(l.syncDetailsEncryption, l.syncDetailsEncryptionValue(rounds)),
                if (error != null && error.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(localizedSyncMessage(l, error), key: const Key('sync-details-error'), style: TextStyle(fontSize: 12, height: 1.4, color: VelaColors.dangerText)),
                ],
                const SizedBox(height: 12),
                Divider(height: 1, color: VelaColors.divider),
                const SizedBox(height: 14),
                Text(
                  l.syncDetailsWhatSyncs.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: VelaColors.faint),
                ),
                const SizedBox(height: 4),
                row(l.syncDetailsAddons, '${state.addons.length}'),
                row(l.syncDetailsPlaylists, '${state.playlists.length}'),
                row(l.syncDetailsXtream, '${state.xtreamAccounts.length}'),
                row(l.syncDetailsServers, '${state.mediaServers.length}'),
                row(l.syncDetailsLibrary, '${state.library.length}'),
                row(l.syncDetailsProgress, '${state.progressCount}'),
                row(l.syncDetailsProfiles, '${state.profiles.length}'),
                const SizedBox(height: 8),
                Text(l.syncDetailsLocalNote, style: TextStyle(fontSize: 11.5, height: 1.4, color: VelaColors.faint)),
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const Key('sync-details-now'),
                  label: busy ? l.settingsSyncing : l.settingsSyncNow,
                  icon: Icons.sync_rounded,
                  loading: busy,
                  height: 48,
                  onTap: busy
                      ? null
                      : () async {
                          try {
                            await state.syncNow();
                          } catch (_) {
                            // state.syncError is rendered right above the button.
                          }
                        },
                ),
                if (error == null && state.syncMessage != null && state.syncMessage!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      localizedSyncMessage(l, state.syncMessage!),
                      key: const Key('sync-details-message'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: VelaColors.positive),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

