import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';
import 'common.dart';
import 'responsive.dart';

/// Top-level navigation chrome: a floating bottom bar on phones and a side
/// rail on tablets / wide windows (window width >= [VelaLayout.railBreakpoint]).
///
/// Hardware keyboards / TV remotes can jump straight to a tab with **1–4**
/// (top row or numpad). Shortcuts are ignored while typing in a text field,
/// while a dialog/sheet/route is on top, and when a modifier key is held.
class VelaNavScaffold extends StatefulWidget {
  const VelaNavScaffold({
    super.key,
    required this.index,
    required this.onChanged,
    required this.body,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final Widget body;

  @override
  State<VelaNavScaffold> createState() => _VelaNavScaffoldState();
}

class _VelaNavScaffoldState extends State<VelaNavScaffold> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    super.dispose();
  }

  static bool _isTypingText() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) return false;
    if (context.widget is EditableText) return true;
    return context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  static int? _tabForKey(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) return 0;
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2) return 1;
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3) return 2;
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4) return 3;
    return null;
  }

  bool _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isControlPressed || keyboard.isAltPressed || keyboard.isMetaPressed || keyboard.isShiftPressed) return false;
    final tab = _tabForKey(event.logicalKey);
    if (tab == null) return false;
    if (_isTypingText()) return false;
    if (tab != widget.index) widget.onChanged(tab);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final wide = VelaLayout.useNavRail(MediaQuery.sizeOf(context).width);
    // Keep the body in the same Row/Expanded slot in both modes so pages (and
    // their scroll positions) survive switching between bottom bar and rail —
    // e.g. while the player rotates to landscape and back.
    return Scaffold(
      extendBody: !wide,
      body: Row(
        children: [
          if (wide) _SideRail(index: widget.index, onChanged: widget.onChanged) else const SizedBox.shrink(),
          Expanded(child: MinWindowWidth(child: widget.body)),
        ],
      ),
      bottomNavigationBar: wide ? null : _BottomNav(index: widget.index, onChanged: widget.onChanged),
    );
  }
}

class VelaNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const VelaNavItem({required this.icon, required this.activeIcon, required this.label});
}

const kVelaNavItems = <VelaNavItem>[
  VelaNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
  VelaNavItem(icon: Icons.live_tv_outlined, activeIcon: Icons.live_tv_rounded, label: 'Live TV'),
  VelaNavItem(icon: Icons.video_library_outlined, activeIcon: Icons.video_library_rounded, label: 'Library'),
  VelaNavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
];

Color get _chromeColor => VelaColors.isLight ? const Color(0xF2FFFFFF) : const Color(0xE613141C);

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final labels = [l.navHome, l.navLiveTv, l.navLibrary, l.navSettings];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          height: 66,
          decoration: BoxDecoration(
            color: _chromeColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: VelaColors.tint(0.08)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 40, offset: const Offset(0, 14))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (var i = 0; i < kVelaNavItems.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: labels[i],
                    child: InkWell(
                      key: ValueKey('nav-item-$i'),
                      onTap: () => onChanged(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            i == index ? kVelaNavItems[i].activeIcon : kVelaNavItems[i].icon,
                            size: 22,
                            color: i == index ? VelaColors.accent : VelaColors.faint,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            labels[i],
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
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppL10n.of(context);
    final labels = [l.navHome, l.navLiveTv, l.navLibrary, l.navSettings];
    return SafeArea(
      right: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
        child: Container(
          key: const Key('nav-rail'),
          width: 96,
          decoration: BoxDecoration(
            color: _chromeColor,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: VelaColors.tint(0.08)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 34, offset: const Offset(0, 12))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const SizedBox(height: 18),
              const VelaLogo(size: 42),
              const SizedBox(height: 20),
              // Scrollable so short heights (landscape phones, split screen)
              // never overflow the rail.
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      for (var i = 0; i < kVelaNavItems.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RailItem(
                            item: kVelaNavItems[i],
                            label: labels[i],
                            index: i,
                            selected: i == index,
                            onTap: () => onChanged(i),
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

class _RailItem extends StatelessWidget {
  const _RailItem({required this.item, required this.label, required this.index, required this.selected, required this.onTap});

  final VelaNavItem item;
  final String label;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: Material(
          color: selected ? VelaColors.accent.withValues(alpha: 0.14) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: selected ? VelaColors.accent.withValues(alpha: 0.5) : Colors.transparent),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('nav-rail-item-$index'),
            onTap: onTap,
            child: SizedBox(
              width: 68,
              height: 68,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.icon, size: 24, color: selected ? VelaColors.accent : VelaColors.muted),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? VelaColors.accent : VelaColors.muted,
                    ),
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
