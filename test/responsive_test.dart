import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vela/l10n/l10n.dart';
import 'package:vela/theme.dart';
import 'package:vela/widgets/nav_chrome.dart';
import 'package:vela/widgets/responsive.dart';

void main() {
  test('layout breakpoints and poster columns adapt to width', () {
    expect(VelaLayout.useNavRail(390), isFalse);
    expect(VelaLayout.useNavRail(839), isFalse);
    expect(VelaLayout.useNavRail(840), isTrue);
    expect(VelaLayout.useNavRail(1180), isTrue);
    expect(VelaLayout.isTablet(const Size(800, 1200)), isTrue);
    expect(VelaLayout.isTablet(const Size(390, 844)), isFalse);
    expect(VelaLayout.posterColumns(0), 3);
    expect(VelaLayout.posterColumns(367), 3); // phone grid
    expect(VelaLayout.posterColumns(700), 5); // small tablet
    expect(VelaLayout.posterColumns(1156), 8); // wide window, capped
    expect(VelaLayout.posterColumns(5000), 8);
  });

  test('clampVelaTextScaler keeps 90%-150% scaling', () {
    final big = clampVelaTextScaler(const TextScaler.linear(2.0));
    expect(big.scale(10), closeTo(15, 0.001));
    final small = clampVelaTextScaler(const TextScaler.linear(0.5));
    expect(small.scale(10), closeTo(9, 0.001));
    final normal = clampVelaTextScaler(const TextScaler.linear(1.2));
    expect(normal.scale(10), closeTo(12, 0.001));
  });

  testWidgets('ReadableWidth caps content width on wide windows and fills phones', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: ReadableWidth(
          maxWidth: 500,
          child: SizedBox(key: Key('content'), width: double.infinity, height: 100),
        ),
      ),
    ));
    expect(tester.getSize(find.byKey(const Key('content'))).width, 500);
    expect(tester.getTopLeft(find.byKey(const Key('content'))).dx, 350);

    tester.view.physicalSize = const Size(360, 800);
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('content'))).width, 360);
  });

  testWidgets('MinWindowWidth clips instead of squeezing pages into a tiny width', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(100, 400);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: MinWindowWidth(
          child: Row(
            key: Key('row'),
            children: [
              SizedBox(key: Key('fixed-a'), width: 150, height: 20),
              SizedBox(key: Key('fixed-b'), width: 150, height: 20),
            ],
          ),
        ),
      ),
    ));
    // Content is laid out at the 320 px minimum (no horizontal overflow) and
    // clipped to the 100 px window. Without MinWindowWidth the 300 px row
    // would be squeezed into 100 px and overflow by 200.
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const Key('row'))).width, 320);
    expect(tester.getSize(find.byKey(const Key('fixed-b'))).width, 150);
    expect(tester.getTopLeft(find.byKey(const Key('fixed-b'))).dx, 150);
  });

  testWidgets('VelaNavScaffold shows bottom nav on phones and a side rail on wide windows', (tester) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3); // 390 logical
    var index = 0;
    Widget build() => MaterialApp(
          theme: buildVelaTheme(),
          localizationsDelegates: velaLocalizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) => VelaNavScaffold(
              index: index,
              onChanged: (i) => setState(() => index = i),
              body: Center(child: Text('tab $index')),
            ),
          ),
        );

    await tester.pumpWidget(build());
    expect(find.byKey(const Key('nav-rail')), findsNothing);
    expect(find.byKey(const ValueKey('nav-item-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-item-3')), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-item-2')));
    await tester.pump();
    expect(find.text('tab 2'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    // Wide window (1024 logical px) -> side rail instead of the bottom bar.
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(1024 * 2, 768 * 2);
    await tester.pumpWidget(build());
    await tester.pump();
    expect(find.byKey(const Key('nav-rail')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-item-0')), findsNothing);
    expect(find.byKey(const ValueKey('nav-rail-item-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-rail-item-3')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('nav-rail-item-1')));
    await tester.pump();
    expect(find.text('tab 1'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
