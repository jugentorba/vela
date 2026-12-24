import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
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
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: _BottomNav(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.live_tv_outlined, activeIcon: Icons.live_tv_rounded, label: 'Live TV'),
    (icon: Icons.video_library_outlined, activeIcon: Icons.video_library_rounded, label: 'Library'),
    (icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: VelaColors.isLight ? const Color(0xF2FFFFFF) : const Color(0xE613141C),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: VelaColors.tint(0.08)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 40, offset: const Offset(0, 14))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          i == index ? _items[i].activeIcon : _items[i].icon,
                          size: 22,
                          color: i == index ? VelaColors.accent : VelaColors.faint,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _items[i].label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: i == index ? VelaColors.accent : VelaColors.faint,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == index ? VelaColors.accent : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
