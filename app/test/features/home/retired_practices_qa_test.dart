// QA round 9, S02-16 AC7 and AC8 on the screens: the day a mid-year
// version takes effect in UTC and in Central time, a retired practice's
// entry moved within its year in "Edit entry" (S02-14 AC7), and Home's
// "Retired practices" with a long name at 320 dp and text at 2x.
import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

/// "Home Ranch" with v1 (from Jan 1, 2026) holding burning (200 acres),
/// brush and spotlight counts, 40 acres of burning logged on Mar 10, and
/// v2 from [effectiveFrom] without burning. Today is [now].
Future<(TestApp, Property, PlannedPractice, LogEntry)> droppedBurning({
  required DateTime now,
  DateTime? effectiveFrom,
  String burningName = 'Prescribed burning',
}) async {
  final app = TestApp(now: now);
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
  await app.setLastProperty(property.id);
  final (_, [burning, _, _]) = await app.addPlan(
    property.id,
    practices: [
      practiceFields(burningName, Activity.habitatControl, target: 200),
      practiceFields('Brush management', Activity.habitatControl, target: 60),
      practiceFields(
        'Spotlight counts',
        Activity.census,
        unit: PracticeUnit.each,
      ),
    ],
  );
  final entry = await app.logWork(
    propertyId: property.id,
    practice: burning,
    date: DateTime.utc(2026, 3, 10),
    amount: 40,
  );
  final draft = await app.plans.startEdit(property.id);
  final copy = (await app.plans.getPractices(draft.id))
      .singleWhere((p) => p.practiceKey == burning.practiceKey);
  await app.plans.deletePractice(copy.id);
  final saved = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: effectiveFrom ?? DateTime.utc(2026, 7, 1),
    changeNote: 'Dropped burning',
  );
  expect(saved.inPlace, isFalse);
  return (app, property, burning, entry);
}

Finder retiredSection() => find.byKey(const ValueKey('retired-practices'));

Finder retiredRow(PlannedPractice practice) =>
    find.byKey(ValueKey('retired-${practice.practiceKey}'));

Future<void> openEntry(WidgetTester tester, String entryId) async {
  final router = ProviderScope.containerOf(
    tester.element(find.byType(WildlifePlanTrackerApp)),
  ).read(routerProvider);
  unawaited(router.push(AppRoutes.entry(entryId)));
  await tester.pumpAndSettle();
}

Finder entryChips() => find.byKey(const ValueKey('entry-chips'));

Finder dateField(String label) => find.byKey(ValueKey('date-$label'));

Finder inPicker(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Picks [day] in the date picker opened from [label], moving [months]
/// months forward first.
Future<void> pickDay(
  WidgetTester tester,
  String label,
  int day, {
  int months = 0,
}) async {
  await tapVisible(tester, dateField(label));
  for (var i = 0; i < months; i++) {
    await tester.tap(inPicker(find.byTooltip('Next month')));
    await tester.pumpAndSettle();
  }
  await tester.tap(inPicker(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inPicker(find.text('OK')));
  await tester.pumpAndSettle();
}

/// Roboto Regular and Medium from the SDK's material fonts (as in
/// `attach_bar_qa_test.dart`); null when the SDK has none.
Directory? materialFonts() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final fonts = Directory('${dir.path}/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
    if (dir.path.endsWith('/artifacts')) break;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
  }
  return null;
}

Future<void> loadRoboto(Directory fonts) async {
  final loader = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('${fonts.path}/$name').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  testWidgets(
    'QA S02-16 AC4 AC7 AC8: at 2026-07-01 03:00 UTC, the day v2 takes effect, burning is retired where the local date is Jul 1 (UTC) and still planned where it is Jun 30 (Central time)',
    (tester) async {
      useTallScreen(tester);
      final now = DateTime.utc(2026, 7, 1, 3);
      final (app, _, burning, entry) = await droppedBurning(now: now);
      await app.pump(tester);
      final localDay = now.toLocal().day;

      if (localDay == 1) {
        // UTC: v2 is in effect today.
        expect(retiredSection(), findsOneWidget);
        expect(textsIn(tester, retiredRow(burning)), [
          'Prescribed burning',
          'Habitat control · Dropped Jul 1, 2026',
          '40 of 200 acres',
          'Retired',
        ]);
        expect(practiceRow(burning), findsNothing);
      } else {
        // Central time: it is still Jun 30, under v1.
        expect(localDay, 30);
        expect(retiredSection(), findsNothing);
        expect(practiceRow(burning), findsOneWidget);
      }

      await openEntry(tester, entry.id);
      expect(
        textsIn(tester, entryChips()),
        localDay == 1 ? ['Retired'] : isEmpty,
      );
    },
  );

  testWidgets(
    'QA S02-16 AC8, S02-14 AC7: a retired practice\'s entry moved within v1\'s months shows no advice and stays "Retired" on Version 1; moved past the drop it shows S02-23 AC7\'s advice ("Retired") and is still "Retired", on Version 2 (QA observation 100)',
    (tester) async {
      useTallScreen(tester);
      final (app, _, _, entry) = await droppedBurning(
        now: DateTime.utc(2026, 11, 28, 15),
      );
      await app.pump(tester);
      await openEntry(tester, entry.id);
      expect(textsIn(tester, entryChips()), ['Retired']);

      // Mar 10 to Apr 10: v1 still has burning.
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
      await pickDay(tester, 'Date', 10, months: 1);
      final advice = find.byKey(const ValueKey('plan-year-advice'));
      expect(advice, findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(appBarText('Entry'), findsOneWidget);
      expect(find.text('Apr 10, 2026'), findsOneWidget);
      expect(textsIn(tester, entryChips()), ['Retired']);
      // S09-6 (2026-12-21; E4): in "Record details" at the foot.
      await tester.scrollUntilVisible(
        find.text('Version 1'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Version 1'), findsOneWidget);

      // Apr 10 to Aug 10: v2 doesn't have burning. S02-23 AC7: the advice
      // says it was dropped on Jul 1 and is marked "Retired" (it said
      // "Outside plan years", S02-19 AC17, before S02-23), and the entry
      // stays "Retired" (S02-16 notes, S02-19 AC18).
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
      await pickDay(tester, 'Date', 10, months: 4);
      expect(advice, findsOneWidget);
      expect(
        find.descendant(
          of: advice,
          matching: find.text(
            'Prescribed burning was dropped from your plan on Jul 1, 2026, '
            "so this entry won't count toward 2026's targets or 3-of-7. "
            'It\'s kept with the practice and marked "Retired". If the work '
            'is part of your plan, update the plan.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: advice,
          matching: find.textContaining('Outside plan years'),
        ),
        findsNothing,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(appBarText('Entry'), findsOneWidget);
      expect(find.text('Aug 10, 2026'), findsOneWidget);
      expect(textsIn(tester, entryChips()), ['Retired']);
      expect(find.text('Outside plan years'), findsNothing);
      expect(find.text('Version 2'), findsOneWidget);

      // Home still lists it once, under "Retired practices".
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(retiredSection(), findsOneWidget);
      expect(find.byKey(const ValueKey('outside-plan-years')), findsNothing);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-16 AC7: at 320 dp with Roboto and text at 2x (${brightness.name}), a 200-character retired practice wraps, its subtitle, progress and chip stay on screen, nothing overflows, and the section meets the guidelines',
      (tester) async {
        final fonts = materialFonts();
        if (fonts == null) {
          fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
        }
        await tester.runAsync(() => loadRoboto(fonts));
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = const Size(640, 4800);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final longName =
            ('Prescribed burning of the north pasture and the '
                        'creek bottom, ' *
                    4)
                .substring(0, 200)
                .trim();
        final (app, _, burning, _) = await droppedBurning(
          now: DateTime.utc(2026, 11, 28, 15),
          burningName: longName,
        );
        await app.pump(tester);
        expect(tester.takeException(), isNull);

        final row = retiredRow(burning);
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final text in [
          longName,
          'Habitat control · Dropped Jul 1, 2026',
          '40 of 200 acres',
          'Retired',
          'Retired practices',
        ]) {
          final finder = find.descendant(
            of: retiredSection(),
            matching: find.text(text),
          );
          expect(finder, findsOneWidget, reason: text);
          final rect = tester.getRect(finder);
          expect(rect.left, greaterThanOrEqualTo(0), reason: text);
          expect(rect.right, lessThanOrEqualTo(320), reason: text);
          final paragraph = tester.renderObject<RenderParagraph>(finder);
          expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        }
        // The long name wraps onto several lines.
        expect(
          tester
              .getSize(find.descendant(of: row, matching: find.text(longName)))
              .height,
          greaterThan(3 * 28),
        );
        for (final guideline in [
          androidTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final handle = tester.ensureSemantics();
          try {
            await expectLater(tester, meetsGuideline(guideline));
          } finally {
            handle.dispose();
          }
        }
      },
    );
  }
}
