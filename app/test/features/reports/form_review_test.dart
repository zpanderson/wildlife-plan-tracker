// S06-8 AC2 to AC5, AC8 and S06-9 AC4 ("Keep"), AC7 and AC9: "The form"
// on the report screen (features/reports/form_review.dart; reports design
// 6.1, 6.6, 7).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/core/widgets/status_pill.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/report_review_helpers.dart';
import '../../support/test_app.dart';

const _riparian = 'pwd888.item_for.riparian_wetland_management';

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  Future<void> open(WidgetTester tester, {int year = 2026}) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, year));
    expect(find.byType(ReportScreen), findsOneWidget);
  }

  Finder item(String key) => find.byKey(ValueKey('report-item-$key'));
  Finder itemView(String key) => find.byKey(ValueKey('report-item-view-$key'));
  Finder partView(String key) => find.byKey(ValueKey('report-part-view-$key'));
  Finder source(String key) => find.byKey(ValueKey('report-source-$key'));
  Finder value(String key) => find.byKey(ValueKey('report-value-$key'));

  String textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder).data!;

  group('S06-8 AC2: the form by part', () {
    testWidgets("S06-8 AC2 (S08-11 A3): Part I's lines, with one \"Edit in "
        'Property details" for the part, which opens Property details', (
      tester,
    ) async {
      await w.seedRanch();
      await open(tester);
      await showInReview(tester, partView('part1'));
      expect(
        find.byKey(const ValueKey('report-field-pwd888.part1.year')),
        findsOneWidget,
      );
      expect(textOf(tester, value('pwd888.part1.year')), '2026');
      // S08-11 A3 (2026-12-21): one "Edit in Property details" for the
      // part, not one under each of its eight lines.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'report-edit-details-',
              ),
        ),
        findsNothing,
      );
      final link = find.byKey(const ValueKey('report-edit-details'));
      expect(
        find.descendant(of: partView('part1'), matching: link),
        findsOneWidget,
      );
      expect(textOf(tester, value('pwd888.part1.owner_name')), 'Pat Smith');
      expect(textOf(tester, value('pwd888.part1.tract_name')), 'Home Ranch');
      expect(textOf(tester, value('pwd888.part1.account_number')), 'R-0001');
      await tapInReview(tester, link);
      expect(find.byType(ReportScreen), findsNothing);
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
    });

    testWidgets("S06-8 AC2: Part II's seven boxes in the form's order, each "
        "with the app's reading beside it, and the unplanned work hint", (
      tester,
    ) async {
      await w.seedRanch();
      await open(tester);
      await showInReview(tester, partView('part2'));
      final boxes = tester
          .widgetList<Padding>(
            find.descendant(
              of: partView('part2'),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget.key is ValueKey<String> &&
                    (widget.key! as ValueKey<String>).value.startsWith(
                      'report-field-pwd888.part2.',
                    ),
              ),
            ),
          )
          .map((p) => (p.key! as ValueKey<String>).value.split('.').last)
          .toList();
      expect(boxes, [
        'habitat_control',
        'erosion_control',
        'predator_control',
        'census',
        'supplemental_water',
        'supplemental_food',
        'supplemental_shelter',
      ]);
      String reading(String activity) =>
          textOf(tester, find.byKey(ValueKey('report-reading-$activity')));
      expect(reading('habitatControl'), 'In progress: 12.5 of 60 acres');
      expect(reading('erosionControl'), 'Not in plan');
      expect(reading('predatorControl'), 'Met');
      expect(reading('census'), 'Not in plan');
      expect(reading('supplementalShelter'), 'Not started');
      // Checked boxes follow Part IV (S06-6 AC4).
      expect(
        find.byKey(
          const ValueKey('report-box-pwd888.part2.habitat_control-checked'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('report-box-pwd888.part2.census-unchecked')),
        findsOneWidget,
      );
      // Unplanned census work alone: the hint, under census only.
      expect(
        find.descendant(
          of: reviewField('pwd888.part2.census'),
          matching: find.text(unplannedWorkHint),
        ),
        findsOneWidget,
      );
      expect(find.text(unplannedWorkHint), findsOneWidget);
    });

    testWidgets('S06-8 AC2: Part IV by activity: items with work or an '
        'answer first and open, the rest under "Not done this year (n)", '
        'closed; each opens', (tester) async {
      await w.seedRanch();
      // An answer opens an item with no work.
      await w.answer(2026, {'pwd888.erosion.dike_levee.reshaping': answerYes});
      await open(tester);
      await showInReview(tester, partView('part4.habitat'));
      final habitat = partView('part4.habitat');
      // Brush management (work) and the two candidates of riparian and
      // wetland management are open, with their fields.
      expect(
        find.descendant(
          of: habitat,
          matching: itemView('habitat.brush_management'),
        ),
        findsOneWidget,
      );
      expect(itemView('habitat.riparian_management'), findsOneWidget);
      expect(itemView('habitat.wetland_enhancement'), findsOneWidget);
      expect(itemView('habitat.grazing_management'), findsNothing);
      expect(
        textOf(tester, value('pwd888.habitat.brush_management.acres')),
        '12.5',
      );
      // The other seven of ten are closed under "Not done this year (7)".
      final closed = find.byKey(
        const ValueKey('report-not-done-part4.habitat'),
      );
      await showInReview(tester, closed);
      expect(
        find.descendant(
          of: closed,
          matching: find.text('Not done this year (7)'),
        ),
        findsOneWidget,
      );
      expect(item('habitat.grazing_management'), findsNothing);
      await tester.tap(
        find.descendant(
          of: closed,
          matching: find.text('Not done this year (7)'),
        ),
      );
      await tester.pumpAndSettle();
      await showInReview(tester, item('habitat.grazing_management'));
      expect(item('habitat.grazing_management'), findsOneWidget);
      // Each opens: its editor.
      await tapInReview(tester, item('habitat.grazing_management'));
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(appBarText('Grazing management.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      // Erosion control: the item with an answer is open; the rest closed.
      await showInReview(tester, partView('part4.erosion'));
      expect(itemView('erosion.dike_levee'), findsOneWidget);
      expect(find.text('Not done this year (5)'), findsOneWidget);
    });

    testWidgets("S06-8 AC2: Part V's attachments, and in the "
        "certification's place \"The signature and date are left blank, for "
        'you to sign in ink."; its fields are not listed', (tester) async {
      await w.seedRanch();
      await open(tester);
      await showInReview(tester, partView('part5'));
      expect(reviewField('pwd888.part5.attachments'), findsOneWidget);
      expect(
        textOf(tester, value('pwd888.part5.attachments')),
        'Work by activity, 3 entries',
      );
      expect(
        find.descendant(
          of: partView('part5'),
          matching: find.text(signInInkText),
        ),
        findsOneWidget,
      );
      expect(reviewField('pwd888.certification.date'), findsNothing);
      expect(item('certification'), findsNothing);
    });
  });

  group('S06-8 AC3: each value shows its source', () {
    testWidgets('S06-8 AC3: "From your log", "From the map", "From property '
        'details", "You wrote this" and "Copied from 2025"', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.association_name': 'Llano Co-op'});
      await w.service.startFromYear(
        w.form,
        w.ranch.id,
        2026,
        appFilled: (_) => const {},
      );
      await w.answer(2026, {'pwd888.part3.member': 'yes'});
      await open(tester);
      await showInReview(tester, reviewField('pwd888.part1.owner_name'));
      expect(
        textOf(tester, source('pwd888.part1.owner_name')),
        'From property details',
      );
      await showInReview(tester, reviewField('pwd888.part3.member'));
      expect(textOf(tester, value('pwd888.part3.member')), 'Yes');
      expect(textOf(tester, source('pwd888.part3.member')), 'You wrote this');
      expect(
        textOf(tester, value('pwd888.part3.association_name')),
        'Llano Co-op',
      );
      expect(
        textOf(tester, source('pwd888.part3.association_name')),
        'Copied from 2025',
      );
      await showInReview(
        tester,
        reviewField('pwd888.habitat.brush_management.acres'),
      );
      expect(
        textOf(tester, source('pwd888.habitat.brush_management.acres')),
        'From your log',
      );
      await showInReview(
        tester,
        reviewField('pwd888.food.feeders_minerals.feeders'),
      );
      expect(
        textOf(tester, value('pwd888.food.feeders_minerals.feeders')),
        '1',
      );
      expect(
        textOf(tester, source('pwd888.food.feeders_minerals.feeders')),
        'From the map',
      );
    });
  });

  group('S06-8 AC4: practices on a line of their own, and candidates', () {
    testWidgets('S06-8 AC4: a practice the form has no item for, and one in '
        'the plan\'s own words, show "Not on TPWD\'s list for this '
        'activity"; each candidate of a practice with several shows "Your '
        'plan\'s "…" may belong here."', (tester) async {
      await w.seedRanch();
      await open(tester);
      final forest = find.byKey(
        ValueKey('report-own-line-${w.practices[2].practiceKey}'),
      );
      await showInReview(tester, forest);
      expect(
        find.descendant(of: forest, matching: find.text(notOnTpwdListLabel)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: forest, matching: find.text('Forest management')),
        findsOneWidget,
      );
      final rocks = find.byKey(
        ValueKey('report-own-line-${w.practices[4].practiceKey}'),
      );
      await showInReview(tester, rocks);
      expect(
        find.descendant(of: rocks, matching: find.text(notOnTpwdListLabel)),
        findsOneWidget,
      );
      // The practice with two candidates: on its own line until put in one,
      // without "Not on TPWD's list", and "may belong here" on each.
      final riparianLine = find.byKey(
        ValueKey('report-own-line-${w.practices[1].practiceKey}'),
      );
      expect(riparianLine, findsOneWidget);
      expect(
        find.descendant(
          of: riparianLine,
          matching: find.text(notOnTpwdListLabel),
        ),
        findsNothing,
      );
      const mayBelong =
          'Your plan\'s "Riparian and wetland management" may belong here.';
      for (final key in [
        'habitat.riparian_management',
        'habitat.wetland_enhancement',
      ]) {
        expect(
          find.descendant(of: itemView(key), matching: find.text(mayBelong)),
          findsOneWidget,
          reason: key,
        );
        expect(
          find.descendant(
            of: itemView(key),
            matching: find.text(putItHereLabel),
          ),
          findsOneWidget,
          reason: key,
        );
      }
      // Brush management has one item: it is filled, never a candidate.
      expect(
        find.descendant(
          of: itemView('habitat.brush_management'),
          matching: find.text(putItHereLabel),
        ),
        findsNothing,
      );
    });
  });

  group('S06-8 AC5: a past year', () {
    testWidgets('S06-8 AC5: a past year says "Owner and property details are '
        "today's. Change a line here if it was different in 2025.\"; the "
        'current year does not', (tester) async {
      await w.seedRanch();
      await open(tester, year: 2025);
      const line =
          "Owner and property details are today's. Change a line here if it "
          'was different in 2025.';
      await showInReview(
        tester,
        find.byKey(const ValueKey('report-past-year')),
      );
      expect(
        find.descendant(of: partView('part1'), matching: find.text(line)),
        findsOneWidget,
      );
      w.container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
      await showInReview(tester, partView('part2'));
      expect(find.byKey(const ValueKey('report-past-year')), findsNothing);
      expect(find.textContaining('was different in'), findsNothing);
    });
  });

  group('S06-8 AC8: the page to sign, and the form\'s length', () {
    testWidgets('S06-8 AC8: Part V names the page that draws the '
        'certification\'s date, "Sign and date: page 9"', (tester) async {
      await w.seedRanch();
      await open(tester);
      final page = find.byKey(const ValueKey('report-sign-page'));
      await showInReview(tester, page);
      expect(textOf(tester, page), 'Sign and date: page 9');
      expect(find.textContaining('The form will have'), findsNothing);
    });

    testWidgets("S06-8 AC8: answers that leave only TPWD's notice on the "
        "form's last page: the page to sign is the one before it, the "
        'advice says how many pages and how many answers are longer than '
        'their blanks', (tester) async {
      await w.seedRanch();
      // Twenty lines in Part V's box push TPWD's notice to a tenth page;
      // the signature and date stay on page 9 (S06-10 AC13).
      await w.answer(2026, {
        'pwd888.part5.attachments': List.filled(20, 'line').join('\n'),
      });
      await open(tester);
      final page = find.byKey(const ValueKey('report-sign-page'));
      await showInReview(tester, page);
      expect(textOf(tester, page), 'Sign and date: page 9');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('report-advice')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          // S08-8 A5 (2026-12-21): was "One answer is longer than its blank.".
          "One answer doesn't fit its box, so it continues on an extra page. "
          'The form will have 10 pages, not 9.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S06-8 AC8: three answers longer than their blanks, the '
        'date pushed with them to page 11; and the characters that won\'t '
        'print are listed', (tester) async {
      await w.seedRanch();
      final long = List.filled(8, 'line').join('\n');
      await w.answer(2026, {
        'pwd888.habitat.brush_management.additional': '$long ☐',
        'pwd888.census.miscellaneous.additional': long,
        'pwd888.part5.attachments': List.filled(30, 'line').join('\n'),
      });
      await open(tester);
      final page = find.byKey(const ValueKey('report-sign-page'));
      await showInReview(tester, page);
      expect(textOf(tester, page), 'Sign and date: page 11');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('report-advice')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining(
          // S08-8 A5 (2026-12-21): was "… are longer than their blanks.".
          "Three answers don't fit their boxes, so they continue on",
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Some characters can\'t be printed and will show as "?": "☐" in '
          'Brush Management, Additional Information.',
        ),
        findsOneWidget,
      );
    });
  });

  group('S06-9 AC4: "Keep" on a copied answer', () {
    testWidgets('S06-9 AC4: "Keep" clears "Copied from 2025" and the advice '
        'counts those left', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {
        'pwd888.part3.association_name': 'Llano Co-op',
        'pwd888.part3.member': 'yes',
      });
      await w.service.startFromYear(
        w.form,
        w.ranch.id,
        2026,
        appFilled: (_) => const {},
      );
      await open(tester);
      expect(
        find.text("2 answers copied from 2025 haven't been looked at."),
        findsOneWidget,
      );
      final keep = find.byKey(
        const ValueKey('report-keep-pwd888.part3.member'),
      );
      await tapInReview(tester, keep);
      expect(keep, findsNothing);
      expect(textOf(tester, source('pwd888.part3.member')), 'You wrote this');
      expect((await w.storedAnswers(2026))['pwd888.part3.member'], (
        'yes',
        null,
      ));
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('report-advice')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text("1 answer copied from 2025 hasn't been looked at."),
        findsOneWidget,
      );
    });
  });

  group('S06-9 AC4: the year "Start from" names (observation 15)', () {
    testWidgets('S06-9 AC4: with 2025\'s only answer one that doesn\'t copy '
        "(Part I's phone), neither the offer nor the menu shows; with 2024's "
        'answer that copies, both name 2024, and the copy takes it from '
        '2024', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part1.phone': '512-555-0100'});
      await open(tester);
      final offer = find.byKey(const ValueKey('report-start-from'));
      final menu = find.byKey(const ValueKey('report-menu'));
      expect(offer, findsNothing);
      expect(menu, findsNothing);
      await w.answer(2024, {'pwd888.part3.member': 'yes'});
      await tester.pumpAndSettle();
      await showInReview(tester, offer);
      expect(
        find.descendant(
          of: offer,
          matching: find.text("Start from 2024's answers"),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(menu);
      await tester.pumpAndSettle();
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text('Copy answers from 2024'), findsOneWidget);
      expect(find.text('Copy answers from 2025'), findsNothing);
      await tester.tap(find.text('Copy answers from 2024'));
      await tester.pumpAndSettle();
      expect(find.text('Copied 1 answer from 2024.'), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', 2024),
      });
    });
  });

  group('S06-9 AC7: "Put it here" and "Take it out"', () {
    testWidgets('S06-9 AC7: "Put it here" writes yes to that item\'s '
        'item_for answer and the item shows the practice\'s work; "Take it '
        'out" writes no and it is a candidate again; a second candidate '
        'leaves it in the first', (tester) async {
      await w.seedRanch();
      // Work for riparian and wetland management in 2026.
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: w.practices[1],
        date: DateTime.utc(2026, 5, 2),
        amount: 3,
      );
      await open(tester);
      const riparianKey = '$_riparian.habitat.riparian_management';
      const wetlandKey = '$_riparian.habitat.wetland_enhancement';
      Finder inItem(String item, String text) =>
          find.descendant(of: itemView(item), matching: find.text(text));
      final box = find.byKey(
        const ValueKey(
          'report-box-pwd888.habitat.riparian_management.checked-checked',
        ),
      );
      expect(box, findsNothing);

      await tapInReview(
        tester,
        inItem('habitat.riparian_management', putItHereLabel),
      );
      expect((await w.storedAnswers(2026))[riparianKey], ('yes', null));
      await showInReview(tester, itemView('habitat.riparian_management'));
      expect(box, findsOneWidget);
      expect(
        inItem('habitat.riparian_management', takeItOutLabel),
        findsOneWidget,
      );
      // It left its own line.
      expect(
        find.byKey(ValueKey('report-own-line-${w.practices[1].practiceKey}')),
        findsNothing,
      );

      // A second candidate leaves it in the first.
      await tapInReview(
        tester,
        inItem('habitat.wetland_enhancement', putItHereLabel),
      );
      final stored = await w.storedAnswers(2026);
      expect(stored[riparianKey], ('yes', null));
      expect(stored[wetlandKey], ('yes', null));
      await showInReview(tester, itemView('habitat.riparian_management'));
      expect(box, findsOneWidget);

      // "Take it out": no, and a candidate again.
      await tapInReview(
        tester,
        inItem('habitat.riparian_management', takeItOutLabel),
      );
      expect((await w.storedAnswers(2026))[riparianKey], ('no', null));
      await showInReview(tester, itemView('habitat.riparian_management'));
      expect(box, findsNothing);
      expect(
        inItem(
          'habitat.riparian_management',
          'Your plan\'s "Riparian and wetland management" may belong here.',
        ),
        findsOneWidget,
      );
      expect(
        inItem('habitat.riparian_management', putItHereLabel),
        findsOneWidget,
      );
    });

    testWidgets('S06-9 AC7 (Q233): no "Put it here" for a practice the form '
        'lists in one item, whatever its item_for answer says', (tester) async {
      await w.seedRanch();
      await w.answer(2026, {
        'pwd888.item_for.brush_management.habitat.brush_management': 'no',
      });
      await open(tester);
      await showInReview(tester, itemView('habitat.brush_management'));
      for (final text in [putItHereLabel, takeItOutLabel]) {
        expect(
          find.descendant(
            of: itemView('habitat.brush_management'),
            matching: find.text(text),
          ),
          findsNothing,
        );
      }
      expect(
        find.byKey(
          const ValueKey(
            'report-box-pwd888.habitat.brush_management.checked-checked',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S06-9 AC5, AC6: a refused "Put it here" shows "The answers '
        'couldn\'t be saved."; one that answers after the screen was left '
        'shows nothing', (tester) async {
      await w.seedRanch();
      await open(tester);
      final put = find.descendant(
        of: itemView('habitat.riparian_management'),
        matching: find.text(putItHereLabel),
      );
      w.answers.refuse = true;
      await tapInReview(tester, put);
      expect(find.text(answersSaveFailedMessage), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      w.answers.hold = Completer<void>();
      await tester.tap(put);
      await tester.pump();
      w.container(tester).read(routerProvider).pop();
      await tester.pumpAndSettle();
      w.answers.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(await w.storedAnswers(2026), isEmpty);
    });
  });

  group('S06-9 AC9: the certification', () {
    testWidgets('S06-9 AC9: no editor offers the certification: the review '
        'lists no tile for it, and its route is not found', (tester) async {
      await w.seedRanch();
      await open(tester);
      await showInReview(tester, partView('part5'));
      expect(item('certification'), findsNothing);
      expect(find.text('Date signed'), findsNothing);
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'certification'),
      );
      expect(find.byType(NotFoundScreen), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });
  });

  group('S08-11: the form review', () {
    Finder status(String key) =>
        find.byKey(ValueKey('report-part-status-$key'));
    Finder tile(String key) => find.byKey(ValueKey('report-part-$key'));

    testWidgets('S08-11 A4: each part is a closed row with its status, '
        'opened on tap; an open part stays open when it scrolls away and '
        'back', (tester) async {
      await w.seedRanch();
      await open(tester);
      await tester.scrollUntilVisible(
        tile('part1'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      for (final key in ['part1', 'part2', 'part3', 'part4', 'part5']) {
        expect(partView(key), findsNothing, reason: key);
      }
      expect(
        textOf(tester, status('part1')),
        matches(RegExp(r'^\d of 9 filled$')),
      );
      expect(textOf(tester, status('part2')), matches(RegExp(r'^\d activit')));
      // QA round 2 (2026-12-21): Part IV is one row (five rows in all),
      // opening to its seven activities, each with its own status.
      expect(
        textOf(tester, status('part4')),
        matches(RegExp(r'activit(y|ies) with work( yet)?$')),
      );
      expect(status('part4.habitat'), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ExpansionTile &&
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(
                'report-part-tile-',
              ),
        ),
        findsNWidgets(5),
      );
      await tester.ensureVisible(tile('part4'));
      await tester.pumpAndSettle();
      await tester.tap(tile('part4'));
      await tester.pumpAndSettle();
      expect(
        textOf(tester, status('part4.habitat')),
        matches(RegExp(r'^\d+ of 10 filled$')),
      );
      expect(partView('part4.census'), findsOneWidget);

      await tester.ensureVisible(tile('part2'));
      await tester.pumpAndSettle();
      await tester.tap(tile('part2'));
      await tester.pumpAndSettle();
      expect(partView('part2'), findsOneWidget);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      position.jumpTo(0);
      await tester.pumpAndSettle();
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        tile('part2'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(partView('part2'), findsOneWidget);
      expect(partView('part1'), findsNothing);
    });

    testWidgets('S08-11 A3: Part I\'s empty lines say "Missing" in the '
        'advice color; filled ones don\'t', (tester) async {
      await w.seedRanch();
      await open(tester);
      await showInReview(tester, partView('part1'));
      Finder missing(String key) =>
          find.byKey(ValueKey('report-missing-pwd888.part1.$key'));
      expect(missing('phone'), findsOneWidget);
      expect(missing('owner_name'), findsNothing);
      expect(missing('year'), findsNothing);
      final pill = tester.widget<StatusPill>(missing('phone'));
      expect(pill.label, missingLabel);
      expect(pill.tone, PillTone.caution);
      final filled = int.parse(
        RegExp(r'^(\d)').firstMatch(textOf(tester, status('part1')))!.group(1)!,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(
                'report-missing-pwd888.part1.',
              ),
        ),
        findsNWidgets(9 - filled),
      );
    });
  });
}
