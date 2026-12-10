// QA's tests of the item editor (features/reports/item_editor_screen.dart;
// S06-9; reports design 6.1; D41, D42, NFR-14, NFR-15), filed by unit
// (T1); helpers only from `test/support/` (T2).
//
// QA Sprint 6 round 4 (2026-12-10): a field the user doesn't touch, whose
// app value is longer than its blank takes (Part I's owners joined, a
// practice's dates of work), must not stop Save of the fields the user
// changed: Save writes only those (S06-4 AC3), and the app's value isn't
// an answer the user typed.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/report_review_helpers.dart';

/// Three owners whose names (each within the owner's 100 characters) join
/// to more than the 200 characters Part I's line takes.
const _owners = [
  'The Margaret Anne and Robert James Fitzgerald Family Revocable Trust',
  'Fitzgerald-Montgomery Hill Country Land and Cattle Company, LLC',
  'The Eleanor Whitfield Montgomery Irrevocable Grandchildren Trust',
];

/// Eleven burns of five days each in 2026, each a range in one month.
final _burns = [
  for (final (month, day) in [
    (1, 5),
    (1, 19),
    (2, 2),
    (2, 16),
    (3, 2),
    (3, 16),
    (9, 14),
    (10, 5),
    (10, 19),
    (11, 2),
    (11, 16),
  ])
    (DateTime.utc(2026, month, day), DateTime.utc(2026, month, day + 4)),
];

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  Finder text(String key) => find.byKey(ValueKey('item-text-$key'));

  String typed(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(of: text(key), matching: find.byType(TextField)),
      )
      .controller!
      .text;

  Future<void> enter(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(text(key));
    await tester.pumpAndSettle();
    await tester.enterText(text(key), value);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('item-editor-save')));
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester, String item) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    await w.push(tester, AppRoutes.reportItem(w.ranch.id, 2026, item));
    expect(find.byType(ReportItemEditorScreen), findsOneWidget);
  }

  group('QA S06-9 AC1, AC2 (round 4): an app value longer than its blank', () {
    testWidgets("QA S06-9 AC2 (round 4, D06-2): Part I's owners joined run "
        'past the line\'s 200 characters; with only the phone typed, Save '
        "writes the phone alone and closes (the owners' line, untouched, "
        "is the app's value, not an answer)", (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Fitzgerald Ranch', county: 'Llano'),
        owners: _owners,
        accountNumbers: ['R-0001'],
      );
      await w.app.setLastProperty(w.ranch.id);
      await openEditor(tester, 'part1');
      const owners = 'pwd888.part1.owner_name';
      const phone = 'pwd888.part1.phone';
      expect(typed(tester, owners).length, greaterThan(200));
      await enter(tester, phone, '512-555-0100');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), {phone: ('512-555-0100', null)});
    }, skip: true); // D06-2: Save is blocked by the owners' line's error.

    testWidgets('QA S06-9 AC2 (round 4, D06-2): a practice burned eleven '
        'times in five-day ranges, whose dates of work run past the line\'s '
        '200 characters; with only the acres typed, Save writes the acres '
        'alone and closes', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Burn Ranch', county: 'Llano'),
      );
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: [
          PracticeFields(
            activity: Activity.habitatControl,
            description: 'Prescribed burning',
            unit: PracticeUnit.acres,
            catalogKey: 'prescribed_burning',
          ),
        ],
      );
      for (final (start, end) in _burns) {
        await w.app.entries.add(
          EntryFields(
            propertyId: w.ranch.id,
            practiceKey: practices.single.practiceKey,
            activity: Activity.habitatControl,
            startDate: start,
            endDate: end,
            amount: 40,
            unit: PracticeUnit.acres,
          ),
        );
      }
      await openEditor(tester, 'habitat.prescribed_burning');
      const dates = 'pwd888.habitat.prescribed_burning.burn_date';
      const acres = 'pwd888.habitat.prescribed_burning.acres';
      expect(typed(tester, dates), endsWith('; and 1 more'));
      expect(typed(tester, dates).length, greaterThan(200));
      await enter(tester, acres, '400');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {acres: ('400', null)});
    }, skip: true); // D06-2: Save is blocked by the dates line's error.

    testWidgets('QA S06-9 AC1 (round 4, D06-2, as built): today Save shows '
        '"Use 200 characters or fewer" under the owners\' line the user '
        'never touched, writes nothing and stays open', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Fitzgerald Ranch', county: 'Llano'),
        owners: _owners,
        accountNumbers: ['R-0001'],
      );
      await w.app.setLastProperty(w.ranch.id);
      await openEditor(tester, 'part1');
      const owners = 'pwd888.part1.owner_name';
      await enter(tester, 'pwd888.part1.phone', '512-555-0100');
      expect(
        find.descendant(
          of: text(owners),
          matching: find.text('Use 200 characters or fewer'),
        ),
        findsNothing,
        reason: 'no error before Save: the line was never touched',
      );
      await save(tester);
      expect(
        find.descendant(
          of: text(owners),
          matching: find.text('Use 200 characters or fewer'),
        ),
        findsOneWidget,
      );
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
    });
  });
}
