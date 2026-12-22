// S04-43 AC2 (with no inset nothing moves), AC3 (the shell's tabs and its
// navigation bar with the system's bar under it) and AC4 (a form with the
// keyboard up over the bar: no gap of the bar's height, and D04-5
// criterion 1 still holds).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';

import 'support/feature_helpers.dart' show navTab, pushTo;
import 'support/property_helpers.dart' show openAdd, textField;
import 'support/system_bar_checks.dart';
import 'support/system_bar_surfaces.dart';
import 'support/test_app.dart';

/// The shell's navigation bar.
Finder get _navigationBar => find.byType(NavigationBar);

/// The controls that show on the top surface outside the shell's bar.
List<ShownControl> _controlsAboveShellBar(WidgetTester tester, double width) {
  final bar = _navigationBar.evaluate().single;
  return [
    for (final control in shownControls(
      Offset.zero & Size(width, guardScreenHeight),
    ))
      if (!_inside(control.element, bar)) control,
  ];
}

bool _inside(Element element, Element ancestor) {
  var found = false;
  element.visitAncestorElements((e) => !(found = e == ancestor));
  return found;
}

/// Expects the shell's bar to end at the screen's bottom, its items above
/// [view]'s inset with no band between, and every other control that shows
/// above the bar.
Future<void> _expectShell(
  WidgetTester tester,
  GuardView view,
  String tab,
) async {
  await scrollAllToEnd(tester);
  final bar = tester.getRect(_navigationBar);
  // Material 3's bar is 80 dp; the system's bar adds its height once.
  expect(bar.bottom, moreOrLessEquals(guardScreenHeight), reason: tab);
  expect(bar.height, moreOrLessEquals(80 + view.inset), reason: tab);
  for (final item
      in find
          .descendant(
            of: _navigationBar,
            matching: find.byType(NavigationDestination),
          )
          .evaluate()) {
    final rect = tester.getRect(find.byElementPredicate((e) => e == item));
    expect(rect.bottom, moreOrLessEquals(view.limit), reason: '$tab: item');
    expect(rect.top, moreOrLessEquals(bar.top), reason: '$tab: item');
  }
  final above = _controlsAboveShellBar(tester, view.width);
  expect(above, isNotEmpty, reason: tab);
  for (final control in above) {
    expect(
      control.rect.bottom,
      lessThanOrEqualTo(bar.top + 0.01),
      reason: '$tab: $control is under the shell\'s bar',
    );
  }
}

void main() {
  group("S04-43 AC3: the shell's four tabs with a 48 dp bar", () {
    for (final view in [GuardView.phone, GuardView.narrowLargeText]) {
      for (final tab in ['Home', 'Entries', 'Map', 'Properties']) {
        testWidgets("S04-43 AC3: $tab at ${view.label}: the navigation bar's "
            'items lie above the inset with no extra band of its height, and '
            "the tab's controls lie above the navigation bar", (tester) async {
          await view.apply(tester);
          final world = await GuardWorld.seed();
          await world.pump(tester);
          await tester.tap(navTab(tab));
          await tester.pumpAndSettle();
          await _expectShell(tester, view, tab);
        });
      }

      testWidgets("S04-43 AC3: at ${view.label}, Home's quick add (Log work) "
          'is wholly above the navigation bar, and a tap reaches it (NFR-5)', (
        tester,
      ) async {
        await view.apply(tester);
        final world = await GuardWorld.seed();
        await world.pump(tester);
        final fab = find.widgetWithText(FloatingActionButton, 'Log work');
        expect(fab, findsOneWidget);
        await scrollAllToEnd(tester);
        final rect = tester.getRect(fab);
        expect(
          rect.bottom,
          lessThanOrEqualTo(tester.getRect(_navigationBar).top),
        );
        expect(rect.height, greaterThanOrEqualTo(48));
        await tester.tap(fab);
        await tester.pumpAndSettle();
        expect(find.text('Pick a practice'), findsWidgets);
      });

      testWidgets('S04-43 AC3: at ${view.label}, the Map tab\'s drawing bar '
          "and its buttons stay above the shell's bar", (tester) async {
        await view.apply(tester);
        final world = await GuardWorld.seed();
        await world.pump(tester);
        await tester.tap(navTab('Map'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FloatingActionButton, 'Add'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Line'));
        final drawing = find.byKey(const ValueKey('drawing-bar'));
        expect(drawing, findsOneWidget);
        final barTop = tester.getRect(_navigationBar).top;
        expect(tester.getRect(drawing).bottom, lessThanOrEqualTo(barTop));
        await _expectShell(tester, view, 'Map, drawing');
      });
    }
  });

  group('S04-43 AC2: with no inset, nothing moves', () {
    const none = GuardView('360 x 640, 1.0x text, light, no bar', inset: 0);

    for (final (name, location, padding) in <(String, String, EdgeInsets)>[
      // 2026-12-22 (S09-4): 8 dp at the sides, as the form's cards add
      // their own 8 dp, so the fields keep their 16 dp from the edge.
      (
        'Add property',
        AppRoutes.newProperty,
        const EdgeInsets.fromLTRB(8, 16, 8, 16),
      ),
      ('Backup and restore', AppRoutes.backup, const EdgeInsets.all(16)),
      ('About', AppRoutes.about, const EdgeInsets.fromLTRB(16, 16, 16, 32)),
      (
        'Reminders',
        AppRoutes.reminders,
        const EdgeInsets.symmetric(vertical: 8),
      ),
    ]) {
      testWidgets('S04-43 AC2: $name keeps its own padding with no inset, '
          'and adds 48 dp below it with the bar', (tester) async {
        for (final view in [none, GuardView.phone]) {
          await view.apply(tester);
          final world = await GuardWorld.seed();
          await world.pump(tester);
          await pushTo(tester, location);
          final scroll = find
              .byWidgetPredicate(
                (w) =>
                    (w is SingleChildScrollView && w.padding != null) ||
                    (w is ListView && w.padding != null),
              )
              .first;
          final actual = switch (tester.widget(scroll)) {
            final SingleChildScrollView s => s.padding,
            final ListView l => l.padding,
            _ => null,
          };
          expect(
            actual,
            padding.copyWith(bottom: padding.bottom + view.inset),
            reason: view.label,
          );
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });

  group('S04-43 AC4: a form with the keyboard up over the bar', () {
    const withBar = GuardView(
      '360 x 640, 48 dp bar, 300 dp keyboard',
      keyboard: 300,
    );
    const noBar = GuardView(
      '360 x 640, no bar, 300 dp keyboard',
      inset: 0,
      keyboard: 300,
    );

    for (final (name, location) in <(String, String Function(GuardWorld))>[
      ('Add property', (_) => AppRoutes.newProperty),
      ('Edit property', (w) => AppRoutes.editProperty(w.property.id)),
      (
        'Log work: the entry form',
        (w) => AppRoutes.logPractice(w.practices.first.practiceKey),
      ),
      ('Edit entry', (w) => AppRoutes.editEntry(w.entry.id)),
    ]) {
      testWidgets('S04-43 AC4: $name scrolled to its end ends where it ends '
          "with no bar: no gap of the bar's height above the keyboard", (
        tester,
      ) async {
        final ends = <Rect>[];
        for (final view in [withBar, noBar]) {
          await view.apply(tester);
          final world = await GuardWorld.seed();
          await world.pump(tester);
          await pushTo(tester, location(world));
          await scrollAllToEnd(tester);
          final controls = shownControls(
            Offset.zero & Size(view.width, guardScreenHeight),
          );
          ends.add(controls.last.rect);
          // Less than the bar's height lies between the last control and
          // the keyboard's top: only the form's own room below it.
          expect(
            controls.last.rect.bottom,
            greaterThan(guardScreenHeight - view.keyboard - 48),
            reason: view.label,
          );
          expect(
            controls.last.rect.bottom,
            lessThanOrEqualTo(guardScreenHeight - view.keyboard + 0.01),
            reason: view.label,
          );
          await tester.pumpWidget(const SizedBox());
        }
        expect(ends.first, ends.last);
      });
    }

    for (final start in ['top', 'low']) {
      testWidgets('S04-43 AC4 (D04-5 criterion 1) with the 48 dp bar under a '
          '280 dp keyboard: typing in Street address ($start) shows Street '
          'address, the heading and the whole first suggestion between the '
          "app bar and the keyboard's top", (tester) async {
        const keyboard = 280.0;
        const keyboardTop = guardScreenHeight - keyboard;
        await const GuardView(
          '360 x 640, 48 dp bar, 280 dp keyboard',
          keyboard: keyboard,
        ).apply(tester);
        final app = TestApp()..addressLookup.available = true;
        app.addressLookup.answer('1234 County Road 102, TX', [
          for (final (city, zip) in [
            ('Llano', '78643'),
            ('Buchanan Dam', '78609'),
            ('Kingsland', '78639'),
          ])
            LookupPlace(
              streetNumber: '1234',
              streetName: 'County Road 102',
              city: city,
              state: 'TX',
              postalCode: zip,
              countryCode: 'US',
              latitude: 30.75,
              longitude: -98.67,
            ),
        ]);
        await openAdd(tester, app);
        final street = textField('Street address');
        await tester.ensureVisible(street);
        await tester.pumpAndSettle();
        await tester.showKeyboard(street);
        await tester.pumpAndSettle();
        await tester.enterText(street, '1234 County Road 102');
        await tester.pumpAndSettle();
        // Before the pause ends, place Street address under the app bar or
        // with its bottom at the keyboard's top, as D04-5's tests do.
        final form = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(SingleChildScrollView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        final appBarBottom = tester.getRect(find.byType(AppBar)).bottom;
        final rect = tester.getRect(street);
        form.jumpTo(
          form.pixels +
              (start == 'top'
                  ? rect.top - appBarBottom
                  : rect.bottom - keyboardTop),
        );
        await tester.pump();
        await tester.pump(lookupPause);
        await tester.pumpAndSettle();

        bool inRoom(Rect r) =>
            r.top >= appBarBottom - 0.01 && r.bottom <= keyboardTop + 0.01;
        final heading = tester
            .getRect(find.text('Suggested addresses, from Google'))
            .expandToInclude(
              tester.getRect(
                find.ancestor(
                  of: find.byTooltip('Hide suggestions'),
                  matching: find.byType(IconButton),
                ),
              ),
            );
        final firstRow = tester.getRect(
          find.ancestor(
            of: find.text('1234 County Road 102, Llano, TX 78643'),
            matching: find.byType(ListTile),
          ),
        );
        expect(inRoom(tester.getRect(street)), isTrue, reason: 'the field');
        expect(inRoom(heading), isTrue, reason: 'the heading');
        expect(inRoom(firstRow), isTrue, reason: 'the first row');
      });
    }
  });
}
