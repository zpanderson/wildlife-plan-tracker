// S04-43 AC2, AC4: padAboveSystemBar adds the bottom of
// MediaQuery.paddingOf (Android's navigation bar, when the app is drawn
// edge to edge) to a scroll view's own padding: nothing with no inset, so
// no layout moves; and the padding, not the view padding, so nothing is
// added while the keyboard covers the bar.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/widgets/system_bar.dart';

/// What [padAboveSystemBar] gives for [padding] under [data].
Future<EdgeInsets> _padded(
  WidgetTester tester,
  MediaQueryData data,
  EdgeInsets padding,
) async {
  late EdgeInsets result;
  await tester.pumpWidget(
    MediaQuery(
      data: data,
      child: Builder(
        builder: (context) {
          result = padAboveSystemBar(context, padding);
          return const SizedBox();
        },
      ),
    ),
  );
  return result;
}

void main() {
  const own = EdgeInsets.fromLTRB(16, 8, 16, 32);

  testWidgets('S04-43 AC2: with no inset, the padding is unchanged', (
    tester,
  ) async {
    expect(await _padded(tester, const MediaQueryData(), own), own);
    expect(
      await _padded(tester, const MediaQueryData(), EdgeInsets.zero),
      EdgeInsets.zero,
    );
  });

  testWidgets("S04-43 AC1, AC2: 3-button navigation's 48 dp and gesture "
      "navigation's 24 dp are added below, and nothing else changes", (
    tester,
  ) async {
    for (final inset in [48.0, 24.0]) {
      expect(
        await _padded(
          tester,
          MediaQueryData(
            padding: EdgeInsets.only(top: 24, bottom: inset),
            viewPadding: EdgeInsets.only(top: 24, bottom: inset),
          ),
          own,
        ),
        own.copyWith(bottom: 32 + inset),
        reason: '$inset dp',
      );
    }
  });

  testWidgets('S04-43 AC4: with the keyboard up over the bar, the padding '
      "is what the keyboard leaves (none), not the bar's full height", (
    tester,
  ) async {
    expect(
      await _padded(
        tester,
        const MediaQueryData(
          viewPadding: EdgeInsets.only(bottom: 48),
          viewInsets: EdgeInsets.only(bottom: 300),
        ),
        own,
      ),
      own,
    );
  });

  testWidgets('S04-43 AC3: inside a Scaffold with a bottom navigation bar '
      '(the shell), which keeps clear of the system bar itself, nothing is '
      'added', (tester) async {
    final ratio = tester.view.devicePixelRatio;
    tester.view.padding = FakeViewPadding(bottom: 48 * ratio);
    tester.view.viewPadding = FakeViewPadding(bottom: 48 * ratio);
    addTearDown(tester.view.reset);
    late EdgeInsets result;
    late EdgeInsets outside;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            outside = padAboveSystemBar(context, own);
            return Scaffold(
              body: Builder(
                builder: (context) {
                  result = padAboveSystemBar(context, own);
                  return const SizedBox();
                },
              ),
              bottomNavigationBar: NavigationBar(
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home), label: 'A'),
                  NavigationDestination(icon: Icon(Icons.map), label: 'B'),
                ],
              ),
            );
          },
        ),
      ),
    );
    expect(outside, own.copyWith(bottom: 32 + 48));
    expect(result, own);
  });
}
