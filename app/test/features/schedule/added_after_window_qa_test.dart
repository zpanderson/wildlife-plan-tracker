// QA round 10: S02-23 AC9 and AC10 on Home and the Agenda, beyond AC9's
// case: a practice whose window ended after the version took effect (not
// worded), windows that wrap the year end (never overdue during the year),
// and the label at 320 dp with Roboto and 2x text.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;

const _added = ', before it was added to your plan';

/// v1 from 2026-01-01 with year-round "Brush management" (work logged),
/// then v2 from 2026-07-01 adding [newPractices]. The clock is [now].
Future<(TestApp, Property, List<PlannedPractice>)> _v2Adding(
  List<PracticeFields> newPractices, {
  required DateTime now,
}) async {
  final (app, property, [brush]) = await scheduleApp(
    now: now,
    practices: [windowed('Brush management', Activity.habitatControl, 1, 12)],
  );
  await app.logWork(
    propertyId: property.id,
    practice: brush,
    date: DateTime.utc(2026, 3, 10),
  );
  final draft = await app.plans.startEdit(property.id);
  final added = [
    for (final fields in newPractices)
      await app.plans.addPractice(draft.id, fields),
  ];
  final saved = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026, 7, 1),
    changeNote: 'Added practices',
  );
  expect(saved.inPlace, isFalse);
  return (app, property, added);
}

void main() {
  testWidgets(
    'QA S02-23 AC10: on Sep 2, a Jun–Aug practice v2 added on Jul 1 reads "Window ended Aug 31" (not worded) and an Apr–Jun one is worded, on Home and the Agenda',
    (tester) async {
      useTallScreen(tester);
      final (app, property, [junAug, aprJun]) = await _v2Adding([
        windowed('Summer water checks', Activity.supplementalWater, 6, 8),
        windowed('Spring nest boxes', Activity.supplementalShelter, 4, 6),
      ], now: DateTime.utc(2026, 9, 2, 15));
      await app.pump(tester);

      // S08-10 (2026-12-21): Home's one list flags the rows. Its groups
      // keep the activities' order, so S02-17 AC8's oldest-first order
      // across activities is the Agenda's alone.
      for (final (practice, ended) in [
        (junAug, 'Window ended Aug 31'),
        (aprJun, 'Window ended Jun 30$_added'),
      ]) {
        expect(homeFlag(tester, practice), 'Overdue');
        expect(
          find.descendant(of: homeRow(practice), matching: find.text(ended)),
          findsOneWidget,
        );
      }

      await goTo(tester, AppRoutes.agenda(property.id, (year: 2026, month: 9)));
      final section = find.byKey(const ValueKey('agenda-overdue'));
      expect(
        find.descendant(of: section, matching: overdueRow(junAug)),
        findsOneWidget,
      );
      expect(textsIn(tester, overdueRow(junAug)), [
        'Summer water checks',
        'Window ended Aug 31',
        'Overdue',
      ]);
      expect(textsIn(tester, overdueRow(aprJun)), [
        'Spring nest boxes',
        'Window ended Jun 30$_added',
        'Overdue',
      ]);
    },
  );

  for (final now in [
    DateTime.utc(2026, 7, 2, 15),
    DateTime.utc(2026, 12, 10, 15),
  ]) {
    testWidgets(
      'QA S02-23 AC9 AC10: Dec–Feb and Nov–Jan practices v2 added on Jul 1 wrap the year end, so they are not overdue on Home or the Agenda (${now.month}/${now.day})',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [burning, harvest, plots]) = await _v2Adding([
          windowed('Winter burning', Activity.habitatControl, 12, 2),
          windowed('Harvest records', Activity.census, 11, 1),
          windowed('Warm-season food plots', Activity.supplementalFood, 4, 5),
        ], now: now);
        await app.pump(tester);

        // S08-10 (2026-12-21): the flags on Home's one list.
        expect(homeFlag(tester, burning), isNot('Overdue'));
        expect(homeFlag(tester, harvest), isNot('Overdue'));
        expect(homeFlag(tester, plots), 'Overdue');
        expect(
          find.descendant(
            of: homeRow(plots),
            matching: find.text('Window ended May 31$_added'),
          ),
          findsOneWidget,
        );

        await goTo(
          tester,
          AppRoutes.agenda(property.id, (year: 2026, month: now.month)),
        );
        expect(overdueRow(burning), findsNothing);
        expect(overdueRow(harvest), findsNothing);
        expect(overdueRow(plots), findsOneWidget);
        if (now.month == 12) {
          // December is in both windows: listed in the month, not overdue.
          expect(agendaRow(burning, 2026, 12), findsOneWidget);
          expect(agendaRow(harvest, 2026, 12), findsOneWidget);
        }
      },
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-23 AC9: the worded row at 320 dp with Roboto and 2x text wraps in full, with nothing cut off (${brightness.name})',
      (tester) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No Roboto in this Flutter SDK');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = const Size(640, 4800);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);

        final (app, _, [plots]) = await _v2Adding([
          windowed('Warm-season food plots', Activity.supplementalFood, 4, 5),
        ], now: DateTime.utc(2026, 7, 2, 15));
        await app.pump(tester);

        // S08-10 (2026-12-21): the row on Home's one list.
        final label = find.descendant(
          of: homeRow(plots),
          matching: find.text('Window ended May 31$_added'),
        );
        // At 2x, Home's list builds the row only once it scrolls near it.
        await tester.scrollUntilVisible(
          label,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(label, findsOneWidget);
        expect(tester.takeException(), isNull);
        final text = tester.renderObject<RenderParagraph>(label);
        expect(text.didExceedMaxLines, isFalse);
        expect(tester.getTopRight(label).dx, lessThanOrEqualTo(320));
        // Tapping the row still opens "Log work".
        await tapVisible(tester, homeRow(plots));
        expect(appBarText('Log work'), findsOneWidget);
      },
    );
  }
}
