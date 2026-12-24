import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/nav_chrome.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'live_tv_screen.dart';
import 'profile_lock_screen.dart';
import 'settings_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    LiveTvScreen(),
    LibraryScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final hasAddons = state.addons.any((a) => a.enabled);
    final hasPlaylists = state.playlists.any((p) => p.enabled);
    final hasXtream = state.xtreamAccounts.any((a) => a.enabled);
    // If the user's only sources are M3U playlists or Xtream accounts, open on Live TV.
    if (!hasAddons && (hasPlaylists || hasXtream)) _index = 1;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // A PIN-locked profile asks for its PIN before any tab is shown (also on
    // every app launch/restore until unlocked for this session).
    if (state.isActiveProfileLocked) {
      return ProfileLockScreen(profile: state.activeProfile);
    }
    // Bottom navigation on phones, a side rail on tablets / wide windows.
    return VelaNavScaffold(
      index: _index,
      onChanged: (i) => setState(() => _index = i),
      body: IndexedStack(index: _index, children: _pages),
    );
  }
}
