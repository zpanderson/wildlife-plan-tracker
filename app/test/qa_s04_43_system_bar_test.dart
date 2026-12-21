// QA round 14 (S04-43): checks of Android's navigation bar beyond the
// guard's own. The guard (system_bar_guard_test.dart) checks that every
// control lies above the bar and that a tap reaches the last one; these
// add that a tap reaches every control, that no text shows under the bar,
// dropdown menus and a snack bar's action near the bottom, the router's
// not-found page, the Map tab's sheets inside the shell, and the keyboard
// over gesture navigation's bar. (QA also made the guard's row "Edit plan:
// a new practice" open the form through "Add custom practice"; pushed
// directly, the screen only said its plan changes were no longer open.)
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_switcher_sheet.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';

import 'support/feature_helpers.dart' show navTab, pushTo;
import 'support/system_bar_checks.dart';
import 'support/system_bar_surfaces.dart';

/// The guard's opener for the row named [name].
SurfaceOpener _opener(String name) =>
    barSurfaces.singleWhere((s) => s.name == name).open!;

/// The screen at [view].
Rect _screen(GuardView view) =>
    Offset.zero & Size(view.width, guardScreenHeight);

/// Whether a tap at the center of [control] reaches it.
bool _reached(WidgetTester tester, ShownControl control) {
  final result = HitTestResult();
  tester.binding.hitTestInView(result, control.rect.center, tester.view.viewId);
  return result.path.any((entry) => entry.target == control.renderObject);
}

bool _inside(Element element, Element ancestor) {
  var found = false;
  element.visitAncestorElements((e) => !(found = e == ancestor));
  return found;
}

/// The texts on the top surface that show below [view]'s limit.
List<String> _textsUnderBar(GuardView view) => [
  for (final element in find.byType(RichText).evaluate())
    if (onTopSurface(element))
      if (shownRect(element, _screen(view)) case final rect?)
        if (rect.bottom > view.limit + 0.01)
          '"${(element.widget as RichText).text.toPlainText()}" ends at '
              '${rect.bottom}',
];

void main() {
  group('QA S04-43 AC1: every control, not only the last', () {
    for (final surface in barSurfaces) {
      final open = surface.open;
      if (open == null) continue;
      testWidgets(
        'QA S04-43 AC1: ${surface.name}, scrolled to its end with the 48 dp '
        'bar: a tap at the center of every control that shows reaches it, '
        'and no text shows under the bar',
        (tester) async {
          const view = GuardView.phone;
          await view.apply(tester);
          final world = await GuardWorld.seed();
          await open(tester, world);
          await scrollAllToEnd(tester);
          final controls = shownControls(_screen(view));
          expect(controls, isNotEmpty);
          expect(
            [
              for (final control in controls)
                if (!_reached(tester, control)) '$control',
            ],
            isEmpty,
            reason: '${surface.name}: controls a tap does not reach',
          );
          expect(_textsUnderBar(view), isEmpty, reason: surface.name);
        },
      );
    }
  });

  group('QA S04-43 AC1: a dropdown opened at the end of a form', () {
    for (final (name, open) in <(String, SurfaceOpener)>[
      (
        'Edit property',
        _opener(
          'Edit property with two owner cards and two '
          'accounts',
        ),
      ),
      (
        'Log work: unplanned work (the activity and unit dropdowns)',
        push((_) => AppRoutes.logUnplannedWork(Activity.supplementalFood)),
      ),
      ('A chore', _opener('A chore')),
      ("A map feature's form", _opener("A map feature's form")),
      ('Add custom practice', _opener('Edit plan: a new practice')),
    ]) {
      testWidgets(
        'QA S04-43 AC1: $name with the 48 dp bar, its last dropdown just '
        'above the bar: the menu lies above the bar, and a tap reaches its '
        'last item',
        (tester) async {
          const view = GuardView.phone;
          await view.apply(tester);
          final world = await GuardWorld.seed();
          await open(tester, world);
          await scrollAllToEnd(tester);
          // The form's last dropdown, scrolled so it ends at the bar's top:
          // as low as the user can tap it, or as low as the form scrolls.
          final dropdown = find
              .byWidgetPredicate((w) => w is DropdownButton)
              .last;
          final form = Scrollable.of(tester.element(dropdown)).position;
          // 2026-12-21 (S08-2, L1): a form's Save bar sits on the system
          // bar, so the lowest the user can tap is the Save bar's top.
          final saveBar = find.byKey(const ValueKey('bottom-action-bar'));
          final limit = saveBar.evaluate().isEmpty
              ? view.limit
              : tester.getRect(saveBar).top;
          form.jumpTo(
            (form.pixels + tester.getRect(dropdown).bottom - limit).clamp(
              form.minScrollExtent,
              form.maxScrollExtent,
            ),
          );
          await tester.pumpAndSettle();
          final button = tester.getRect(dropdown);
          expect(button.bottom, lessThanOrEqualTo(limit + 0.01));
          await tester.tapAt(button.center);
          await tester.pumpAndSettle();
          final menuItems = find.byWidgetPredicate(
            (w) => w.runtimeType.toString().startsWith('_DropdownMenuItem'),
          );
          expect(menuItems, findsWidgets, reason: '$name: the menu is open');
          await expectClearOfBar(tester, view, surface: '$name, its menu');
        },
      );
    }
  });

  testWidgets(
    "QA S04-43 AC1: the router's not-found page (its errorBuilder, which "
    "the scan doesn't list) keeps its button above the 48 dp bar, and a "
    'tap reaches it',
    (tester) async {
      const view = GuardView.phone;
      await view.apply(tester);
      final world = await GuardWorld.seed();
      await world.pump(tester);
      await pushTo(tester, '/qa-no-such-page');
      expect(find.byType(NotFoundScreen), findsOneWidget);
      final last = await expectClearOfBar(tester, view, surface: 'Not found');
      expect(last.element.widget, isA<FilledButton>());
    },
  );

  testWidgets(
    "QA S04-43 AC1: About, a link tapped while offline: the snack bar's "
    '"Copy link" lies above the 48 dp bar, and a tap reaches it',
    (tester) async {
      const view = GuardView.phone;
      await view.apply(tester);
      final world = await GuardWorld.seed();
      world.app.network.online = false;
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add(
              (call.arguments as Map<Object?, Object?>)['text']! as String,
            );
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _opener('About')(tester, world);
      await scrollAllToEnd(tester);
      final links = find.byWidgetPredicate(
        (w) =>
            w is TextButton &&
            w.child is Text &&
            ((w.child! as Text).data ?? '').startsWith('http'),
      );
      expect(links, findsWidgets);
      await tester.tap(links.last);
      await tester.pumpAndSettle();
      final action = find.descendant(
        of: find.byType(SnackBar),
        matching: find.widgetWithText(TextButton, 'Copy link'),
      );
      expect(action, findsOneWidget);
      expect(tester.getRect(action).bottom, lessThanOrEqualTo(view.limit));
      final last = await expectClearOfBar(tester, view, surface: 'About');
      expect(last.element.widget, isA<TextButton>());
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('Link copied'), findsOneWidget);
      expect(copied, hasLength(1));
    },
  );

  group("QA S04-43 AC3: the Map tab's sheets open inside the shell", () {
    for (final name in [
      'Filters',
      "A map feature's sheet, pulled up",
      'Add to the map',
      'Property boundary',
      'Property boundary: Save',
    ]) {
      for (final view in [GuardView.phone, GuardView.narrowLargeText]) {
        testWidgets(
          'QA S04-43 AC3: $name at ${view.label}: the sheet ends at the top '
          "of the shell's navigation bar, not over it, and its controls lie "
          'above the bar',
          (tester) async {
            await view.apply(tester);
            final world = await GuardWorld.seed();
            await _opener(name)(tester, world);
            final shellBar = tester.getRect(find.byType(NavigationBar));
            expect(shellBar.bottom, moreOrLessEquals(guardScreenHeight));
            final sheet = tester.getRect(find.byType(BottomSheet).last);
            expect(sheet.bottom, moreOrLessEquals(shellBar.top), reason: name);
            await scrollAllToEnd(tester);
            final shellBarElement = find
                .byType(NavigationBar)
                .evaluate()
                .single;
            final inSheet = [
              for (final control in shownControls(_screen(view)))
                if (!_inside(control.element, shellBarElement)) control,
            ];
            expect(inSheet, isNotEmpty, reason: name);
            for (final control in inSheet) {
              expect(
                control.rect.bottom,
                lessThanOrEqualTo(shellBar.top + 0.01),
                reason: '$name: $control',
              );
            }
          },
        );
      }
    }

    testWidgets(
      'QA S04-43 AC1: Switch property opened from the Map tab (the root '
      "navigator, over the shell's bar): its controls lie above the 48 dp "
      'system bar, and a tap reaches the last',
      (tester) async {
        const view = GuardView.phone;
        await view.apply(tester);
        final world = await GuardWorld.seed();
        await world.pump(tester);
        await tester.tap(navTab('Map'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PropertyTitle).first);
        await tester.pumpAndSettle();
        expect(find.byType(PropertySwitcherSheet), findsOneWidget);
        // Over the shell's bar, down to the screen's bottom edge.
        expect(
          tester.getRect(find.byType(BottomSheet)).bottom,
          moreOrLessEquals(guardScreenHeight),
        );
        await expectClearOfBar(tester, view, surface: 'Switch property');
      },
    );
  });

  group('QA S04-43 AC4: the keyboard over gesture navigation\'s 24 dp bar', () {
    const withBar = GuardView(
      '360 x 640, 24 dp gesture bar, 300 dp keyboard',
      inset: 24,
      keyboard: 300,
    );
    const noBar = GuardView(
      '360 x 640, no bar, 300 dp keyboard',
      inset: 0,
      keyboard: 300,
    );

    for (final (name, location) in <(String, String Function(GuardWorld))>[
      ('Add property', (_) => AppRoutes.newProperty),
      (
        'Log work: the entry form',
        (w) => AppRoutes.logPractice(w.practices.first.practiceKey),
      ),
    ]) {
      testWidgets(
        'QA S04-43 AC4: $name scrolled to its end with a 300 dp keyboard '
        'over the 24 dp bar ends where it ends with no bar, at most the '
        "keyboard's top",
        (tester) async {
          final ends = <Rect>[];
          for (final view in [withBar, noBar]) {
            await view.apply(tester);
            expect(
              MediaQueryData.fromView(tester.view).padding.bottom,
              0,
              reason: 'the keyboard covers the bar',
            );
            expect(
              MediaQueryData.fromView(tester.view).viewPadding.bottom,
              view.inset,
            );
            final world = await GuardWorld.seed();
            await world.pump(tester);
            await pushTo(tester, location(world));
            await scrollAllToEnd(tester);
            final controls = shownControls(_screen(view));
            ends.add(controls.last.rect);
            expect(
              controls.last.rect.bottom,
              lessThanOrEqualTo(guardScreenHeight - view.keyboard + 0.01),
              reason: view.label,
            );
            await tester.pumpWidget(const SizedBox());
          }
          expect(ends.first, ends.last);
        },
      );
    }
  });
}
