import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/theme.dart';
import 'package:vela/widgets/focus_ring.dart';
import 'package:vela/widgets/nav_chrome.dart';

Widget _harness(ValueNotifier<int> tab) {
  return MaterialApp(
    theme: buildVelaTheme(),
    localizationsDelegates: velaLocalizationsDelegates,
    supportedLocales: AppL10n.supportedLocales,
    home: StatefulBuilder(
      builder: (context, setState) => VelaNavScaffold(
        index: tab.value,
        onChanged: (i) {
          tab.value = i;
          setState(() {});
        },
        body: Column(
          children: [
            Text('tab-${tab.value}', key: const Key('tab-label')),
            const TextField(key: Key('probe-field')),
            TextButton(
              key: const Key('push-route'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Center(child: Text('pushed-route')))),
              ),
              child: const Text('Push'),
            ),
            TextButton(
              key: const Key('open-dialog'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('probe-dialog')),
              ),
              child: const Text('Dialog'),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('1-4 (top row and numpad) jump between the main tabs', (tester) async {
    final tab = ValueNotifier<int>(0);
    await tester.pumpWidget(_harness(tab));
    expect(find.text('tab-0'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(tab.value, 1);
    expect(find.text('tab-1'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pump();
    expect(tab.value, 2);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(tab.value, 3);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pump();
    expect(tab.value, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.numpad3);
    await tester.pump();
    expect(tab.value, 2);

    // Re-selecting the current tab stays on it without changing anything.
    await tester.sendKeyEvent(LogicalKeyboardKey.numpad3);
    await tester.pump();
    expect(tab.value, 2);
    expect(find.text('tab-2'), findsOneWidget);
  });

  testWidgets('tab shortcuts are ignored while typing, with modifiers, behind a dialog or a pushed route', (tester) async {
    final tab = ValueNotifier<int>(0);
    await tester.pumpWidget(_harness(tab));

    // Typing in a text field: digit keys belong to the field, not the tabs.
    await tester.tap(find.byKey(const Key('probe-field')));
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(tab.value, 0);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    // Modifier held (Shift+2 = @) never switches tabs.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(tab.value, 0);

    // A dialog on top owns the keyboard.
    await tester.tap(find.byKey(const Key('open-dialog')));
    await tester.pumpAndSettle();
    expect(find.text('probe-dialog'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(tab.value, 0);
    Navigator.of(tester.element(find.text('probe-dialog'))).pop();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pump();
    expect(tab.value, 1);

    // A pushed route owns the keyboard too; shortcuts work again after popping.
    await tester.tap(find.byKey(const Key('push-route')));
    await tester.pumpAndSettle();
    expect(find.text('pushed-route'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(tab.value, 1);
    Navigator.of(tester.element(find.text('pushed-route'))).pop();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
    await tester.pump();
    expect(tab.value, 3);
  });

  testWidgets('VelaFocusRing shows an accent ring while its InkWell has keyboard focus and Enter activates it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      theme: buildVelaTheme(),
      home: Scaffold(
        body: Material(
          child: Column(
            children: [
              InkWell(
                key: const Key('ring-target'),
                onTap: () => taps++,
                child: VelaFocusRing(
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(key: Key('ring-child'), width: 140, height: 44, child: Text('Row')),
                ),
              ),
              TextButton(onPressed: () {}, child: const Text('Other')),
            ],
          ),
        ),
      ),
    ));

    BoxBorder? ringBorder() {
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(VelaFocusRing), matching: find.byType(DecoratedBox)).first,
      );
      return (box.decoration as BoxDecoration?)?.border;
    }

    bool isAccent(BoxBorder? border) => border is Border && border.top.color == VelaColors.accent;

    expect(isAccent(ringBorder()), isFalse);
    // The ring is layout-neutral: the wrapper is exactly the child's size.
    expect(tester.getSize(find.byType(VelaFocusRing)), tester.getSize(find.byKey(const Key('ring-child'))));
    expect(tester.getSize(find.byType(VelaFocusRing)).height, 44);
    expect(Focus.of(tester.element(find.byKey(const Key('ring-child')))).hasFocus, isFalse);

    // Tab moves focus to the first control: the ring appears.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 200));
    expect(Focus.of(tester.element(find.byKey(const Key('ring-child')))).hasFocus, isTrue);
    expect(isAccent(ringBorder()), isTrue);

    // Enter activates the focused row.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 50));
    expect(taps, 1);

    // Tab again moves on to the other button: the ring clears.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 200));
    expect(Focus.of(tester.element(find.byKey(const Key('ring-child')))).hasFocus, isFalse);
    expect(isAccent(ringBorder()), isFalse);
  });

  testWidgets('Tab traverses all interactive controls and Shift+Tab reverses', (tester) async {
    final tab = ValueNotifier<int>(0);
    await tester.pumpWidget(_harness(tab));

    final visited = <FocusNode>[];
    for (var i = 0; i < 14; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 30));
      final node = FocusManager.instance.primaryFocus;
      if (node != null && !visited.contains(node)) visited.add(node);
    }
    // 4 nav items + text field + 2 buttons at minimum.
    expect(visited.length, greaterThanOrEqualTo(7));

    final before = FocusManager.instance.primaryFocus;
    expect(before, isNotNull);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump(const Duration(milliseconds: 30));
    expect(FocusManager.instance.primaryFocus, isNot(before));

    // Keyboard activation of a bottom-nav item: focus its InkWell (the label
    // sits inside it), then Enter / Space switch to that tab.
    final liveLabel = find.text('Live TV');
    Focus.of(tester.element(liveLabel)).requestFocus();
    await tester.pump();
    expect(Focus.of(tester.element(liveLabel)).hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tab.value, 1);
    expect(find.text('tab-1'), findsOneWidget);

    final settingsLabel = find.text('Settings');
    Focus.of(tester.element(settingsLabel)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tab.value, 3);
    expect(find.text('tab-3'), findsOneWidget);
  });
}
