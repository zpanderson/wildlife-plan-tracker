// QA's tests of "The form" on the report screen (features/reports/
// form_review.dart; S06-8, S06-9; reports design 6.1, 6.6, 7), filed by
// unit (T1); helpers only from `test/support/` (T2).
//
// QA Sprint 6 round 4 (2026-12-10): an empty plan (no plan in effect for
// the year: every Part IV item closed, the counts adding up to the form's
// items); the longest names a user can type at 320 dp and 200% text; and
// "Start from …" when the latest earlier year with answers isn't last year,
// and when this year's only row is "Use the app's value" (null).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/report_review_helpers.dart';

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  Finder partView(String key) => find.byKey(ValueKey('report-part-view-$key'));

  Future<void> open(WidgetTester tester, {int year = 2026}) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, year));
    expect(find.byType(ReportScreen), findsOneWidget);
  }

  group('QA S06-8 AC2 (round 4): a year with no plan in effect', () {
    testWidgets('QA S06-8 AC2 (round 4): with no plan, Part II reads "Not in '
        'plan" seven times; every Part IV item is closed under "Not done '
        'this year (n)", the seven counts adding up to the form\'s 58 items; '
        'no practice has a line of its own or a candidate; Part V still '
        'shows the ink line and the page to sign', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Bare Ranch', county: 'Llano'),
        owners: ['Pat Smith'],
      );
      await w.app.setLastProperty(w.ranch.id);
      await open(tester);
      expect(tester.takeException(), isNull);
      await showInReview(tester, partView('part2'));
      for (final activity in Activity.values) {
        expect(
          tester
              .widget<Text>(
                find.byKey(ValueKey('report-reading-${activity.name}')),
              )
              .data,
          'Not in plan',
          reason: activity.name,
        );
      }
      final counts = <String, int>{};
      for (final part in [
        'habitat',
        'erosion',
        'predator',
        'water',
        'food',
        'shelter',
        'census',
      ]) {
        final key = 'part4.$part';
        await showInReview(tester, partView(key));
        final closed = find.byKey(ValueKey('report-not-done-$key'));
        await showInReview(tester, closed);
        final label = tester
            .widgetList<Text>(
              find.descendant(of: closed, matching: find.byType(Text)),
            )
            .map((t) => t.data ?? '')
            .firstWhere((t) => t.startsWith('Not done this year ('));
        counts[part] = int.parse(
          RegExp(r'\((\d+)\)').firstMatch(label)!.group(1)!,
        );
        expect(
          find.descendant(
            of: partView(key),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget.key is ValueKey<String> &&
                  ((widget.key! as ValueKey<String>).value.startsWith(
                        'report-item-view-',
                      ) ||
                      (widget.key! as ValueKey<String>).value.startsWith(
                        'report-own-line-',
                      ) ||
                      (widget.key! as ValueKey<String>).value.startsWith(
                        'report-candidate-',
                      )),
            ),
          ),
          findsNothing,
          reason: '$key: nothing open',
        );
      }
      expect(counts, {
        'habitat': 10,
        'erosion': 6,
        'predator': 14,
        'water': 3,
        'food': 7,
        'shelter': 7,
        'census': 11,
      });
      await showInReview(
        tester,
        find.byKey(const ValueKey('report-sign-in-ink')),
      );
      await showInReview(
        tester,
        find.byKey(const ValueKey('report-sign-page')),
      );
      expect(find.text('Sign and date: page 9'), findsOneWidget);
    });
  });

  group(
    'QA S06-8 AC9 (round 4): the longest names at 320 dp and 200% text',
    () {
      testWidgets('QA S06-8 AC9 (round 4): a 100-character property name, two '
          '100-character owners and a 200-character practice of the plan\'s '
          'own words, at 320 dp and 200% text: from the top to the end, '
          'nothing overflows', (tester) async {
        tester.view.physicalSize = const Size(640, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // One word of 100 letters: nothing to break at.
        final name = 'Wildflowerhillcountryranchandwildlifepreserve' * 3;
        w.ranch = await w.app.seedProperty(
          PropertyFields(name: name.substring(0, 100), county: 'Llano'),
          owners: [
            'O’Brien-Fitzgerald${'x' * 82}',
            'Montgomery-Whitfield${'y' * 80}',
          ],
          accountNumbers: ['R-${'0' * 28}'],
        );
        await w.app.setLastProperty(w.ranch.id);
        final (_, practices) = await w.app.addPlan(
          w.ranch.id,
          startYear: 2025,
          practices: [
            PracticeFields(
              activity: Activity.supplementalShelter,
              description: ('Brushpilesforquailalongthecreekbottom' * 6)
                  .substring(0, 200),
              unit: PracticeUnit.each,
            ),
          ],
        );
        expect(practices.single.description.length, 200);
        await w.app.logWork(
          propertyId: w.ranch.id,
          practice: practices.single,
          date: DateTime.utc(2026, 3, 1),
          amount: 12,
        );
        await open(tester);
        expect(tester.takeException(), isNull);
        final scrollable = find.byType(Scrollable).first;
        var steps = 0;
        for (var i = 0; i < 300; i++) {
          steps++;
          expect(tester.takeException(), isNull, reason: 'step $i');
          final position = tester.state<ScrollableState>(scrollable).position;
          if (position.pixels >= position.maxScrollExtent) break;
          await tester.drag(scrollable, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        expect(find.text(exportCsvLabel), findsOneWidget);
        expect(steps, greaterThan(10));
      });
    },
  );

  group('QA S06-9 AC4 (round 4): which earlier year "Start from" names', () {
    testWidgets('QA S06-9 AC4 (round 4): with answers in 2023 only (none in '
        '2024 or 2025), 2026 offers "Start from 2023\'s answers" and copies '
        'from 2023', (tester) async {
      await w.seedRanch();
      await w.answer(2023, {'pwd888.part3.member': 'yes'});
      await open(tester);
      final offer = find.byKey(const ValueKey('report-start-from'));
      await showInReview(tester, offer);
      expect(
        find.descendant(
          of: offer,
          matching: find.text("Start from 2023's answers"),
        ),
        findsOneWidget,
      );
      await tapInReview(tester, offer);
      expect(find.text('Copied 1 answer from 2023.'), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', 2023),
      });
    });

    testWidgets('QA S06-9 AC4 (round 4): a 2026 row holding "Use the app\'s '
        'value" (null) is no answer: the offer still shows, and the copy '
        'fills that field', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.member': 'yes'});
      await w.answer(2026, {'pwd888.part3.member': 'no'});
      await answerRepository(w.app).writeAnswer(
        w.form,
        propertyId: w.ranch.id,
        year: 2026,
        fieldKey: 'pwd888.part3.member',
        value: null,
      );
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': (null, null),
      });
      await open(tester);
      final offer = find.byKey(const ValueKey('report-start-from'));
      await tapInReview(tester, offer);
      expect(find.text('Copied 1 answer from 2025.'), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', 2025),
      });
      expect(offer, findsNothing);
    });

    testWidgets('QA S06-9 AC4 (round 4, as built, observation 15): when '
        "2025's only answer is one that isn't carried (Part I's phone), 2026 "
        'still offers "Start from 2025\'s answers"; tapping it copies '
        'nothing, says "No answers to copy from 2025." and never looks at '
        "2024's carried answer", (tester) async {
      await w.seedRanch();
      await w.answer(2024, {'pwd888.part3.member': 'yes'});
      await w.answer(2025, {'pwd888.part1.phone': '512-555-0100'});
      await open(tester);
      final offer = find.byKey(const ValueKey('report-start-from'));
      await showInReview(tester, offer);
      expect(
        find.descendant(
          of: offer,
          matching: find.text("Start from 2025's answers"),
        ),
        findsOneWidget,
      );
      await tapInReview(tester, offer);
      expect(find.text('No answers to copy from 2025.'), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
      expect(offer, findsOneWidget, reason: 'still offered');
    });
  });
}
