// S06-9 AC1 to AC6 and AC8: an item's editor (features/reports/
// item_editor_screen.dart; reports design 6.1; D31, D41, D42, D45, D48).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/report_review_helpers.dart';
import '../../support/test_app.dart';

const _brush = 'pwd888.habitat.brush_management';
const _owner = 'pwd888.part1.owner_name';

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  /// Opens the report screen for 2026, then [item]'s editor by tapping its
  /// tile.
  Future<void> openEditor(WidgetTester tester, String item) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    await tapInReview(tester, find.byKey(ValueKey('report-item-$item')));
    expect(find.byType(ReportItemEditorScreen), findsOneWidget);
  }

  Finder text(String key) => find.byKey(ValueKey('item-text-$key'));
  Finder check(String key) => find.byKey(ValueKey('item-check-$key'));
  Finder choice(String key, String option) =>
      find.byKey(ValueKey('item-choice-$key-$option'));
  Finder useApp(String key) => find.byKey(ValueKey('item-use-app-$key'));

  String typed(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(of: text(key), matching: find.byType(TextField)),
      )
      .controller!
      .text;

  bool checked(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(check(key)).value!;

  bool chosen(WidgetTester tester, String key, String option) =>
      tester.widget<ChoiceChip>(choice(key, option)).selected;

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('item-editor-save')));
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(text(key));
    await tester.pumpAndSettle();
    await tester.enterText(text(key), value);
    await tester.pumpAndSettle();
  }

  Finder errorUnder(String key, String message) =>
      find.descendant(of: text(key), matching: find.text(message));

  group("S11-1: the year's setup first", () {
    const plots = 'pwd888.food.food_plots';
    const nest = 'pwd888.shelter.nest_boxes';
    final useEarlier = find.byKey(const ValueKey('item-use-earlier'));
    Finder field(String key) => find.byKey(ValueKey('item-field-$key'));

    /// Opens [item]'s editor for 2026.
    Future<void> openItem(WidgetTester tester, String item) async {
      await w.pump(tester);
      await w.push(tester, AppRoutes.reportItem(w.ranch.id, 2026, item));
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
    }

    void expectOrder(WidgetTester tester, List<Finder> finders) {
      final tops = [for (final finder in finders) tester.getTopLeft(finder).dy];
      expect(tops, [...tops]..sort());
    }

    testWidgets("S11-1 AC2: food plots start with the questions file's lines "
        "in its words, and the rest is under \"All of TPWD's lines\", each "
        'field once', (tester) async {
      await w.seedRanch();
      await openItem(tester, 'food.food_plots');
      expect(find.text('Total acres in food plots'), findsOneWidget);
      expect(find.text('Size'), findsNothing, reason: "the form's own words");
      expectOrder(tester, [
        find.text('Total acres in food plots'),
        text('$plots.size'),
        field('$plots.fenced'),
        field('$plots.irrigated'),
        find.text(allOfTheLinesTitle),
        field('$plots.checked'),
        field('$plots.cool_season'),
        field('$plots.additional'),
      ]);
      for (final key in ['size', 'fenced', 'irrigated', 'checked']) {
        expect(field('$plots.$key'), findsOneWidget);
      }
      // A screen reader hears the words with their blank.
      final semantics = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(RegExp('Total acres in food plots')),
        findsOneWidget,
      );
      semantics.dispose();
      // Both parts save together.
      await enter(tester, '$plots.size', '3');
      await enter(tester, '$plots.additional', 'By the creek');
      await save(tester);
      expect(await w.storedAnswers(2026), {
        '$plots.size': ('3', null),
        '$plots.additional': ('By the creek', null),
      });
    });

    testWidgets('S11-1 AC2: opened from the review, the order is the same', (
      tester,
    ) async {
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, added) = await w.app.addPlan(
        w.ranch.id,
        practices: [
          PracticeFields(
            activity: Activity.supplementalShelter,
            description: 'Nest boxes',
            unit: PracticeUnit.each,
            catalogKey: 'nest_boxes',
          ),
        ],
      );
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: added.single,
        date: DateTime.utc(2026, 3, 1),
      );
      await openEditor(tester, 'shelter.nest_boxes');
      expectOrder(tester, [
        find.text('Which birds are the boxes for?'),
        text('$nest.target_species'),
        find.text('How many cavity boxes, bat boxes and raptor poles?'),
        field('$nest.cavity'),
        field('$nest.cavity.number'),
        field('$nest.raptor_poles.number'),
        find.text(allOfTheLinesTitle),
        field('$nest.checked'),
      ]);
    });

    testWidgets('S11-1 AC2: an item with no such line is as it was', (
      tester,
    ) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      expect(find.text(allOfTheLinesTitle), findsNothing);
    });

    testWidgets("S11-1 AC4: \"Use 2025's answers\" fills this item's lines, "
        'unsaved; Save writes them as copied, but for one changed '
        'since', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {
        '$plots.size': '2',
        '$plots.fenced': 'no',
        '$plots.additional': 'By the creek',
        '$nest.target_species': 'Bluebirds',
      });
      await openItem(tester, 'food.food_plots');
      expect(find.text("Use 2025's answers"), findsOneWidget);
      expect(typed(tester, '$plots.size'), isEmpty);
      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      expect(useEarlier, findsNothing);
      expect(typed(tester, '$plots.size'), '2');
      expect(chosen(tester, '$plots.fenced', 'no'), isTrue);
      expect(find.text(copiedFromText(2025)), findsNWidgets(3));
      expect(await w.storedAnswers(2026), isEmpty);
      await enter(tester, '$plots.size', '4');
      expect(find.text(copiedFromText(2025)), findsNWidgets(2));
      await save(tester);
      expect(await w.storedAnswers(2026), {
        '$plots.size': ('4', null),
        '$plots.fenced': ('no', 2025),
        '$plots.additional': ('By the creek', 2025),
      });
    });

    /// Last year's bat house lines, with [species], and 2026's [bats] on the
    /// map.
    Future<void> lastYearsBoxes(int bats, {String? species}) async {
      await w.seedRanch();
      await w.answer(2025, {
        '$nest.bat_boxes': 'yes',
        '$nest.bat_boxes.number': '5',
        '$nest.target_species': ?species,
      });
      for (var i = 1; i <= bats; i++) {
        await w.map.add(
          w.ranch.id,
          'Bat house $i',
          PointGeometry(GeoPoint(30.75, -98 - i / 1000)),
          type: MapFeatureType.batHouse,
        );
      }
    }

    testWidgets('S13-2: "Use 2025\'s answers" leaves the lines the map fills '
        "this year, and copies those it doesn't", (tester) async {
      await lastYearsBoxes(2, species: 'Bluebirds');
      await openItem(tester, 'shelter.nest_boxes');
      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      expect(typed(tester, '$nest.bat_boxes.number'), '2');
      expect(checked(tester, '$nest.bat_boxes'), isTrue);
      expect(typed(tester, '$nest.target_species'), 'Bluebirds');
      await save(tester);
      expect(await w.storedAnswers(2026), {
        '$nest.target_species': ('Bluebirds', 2025),
      });
    });

    testWidgets('S13-2: with no such places on the map, "Use 2025\'s answers" '
        'copies every line', (tester) async {
      await lastYearsBoxes(0, species: 'Bluebirds');
      await openItem(tester, 'shelter.nest_boxes');
      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      expect(typed(tester, '$nest.bat_boxes.number'), '5');
      await save(tester);
      expect(await w.storedAnswers(2026), {
        '$nest.bat_boxes': ('yes', 2025),
        '$nest.bat_boxes.number': ('5', 2025),
        '$nest.target_species': ('Bluebirds', 2025),
      });
    });

    testWidgets('S13-2: with an answer typed this year there is still no '
        'offer', (tester) async {
      await lastYearsBoxes(2, species: 'Bluebirds');
      await w.answer(2026, {'$nest.bat_boxes.number': '3'});
      await openItem(tester, 'shelter.nest_boxes');
      expect(useEarlier, findsNothing);
      expect(typed(tester, '$nest.bat_boxes.number'), '3');
    });

    testWidgets('S13-2: no offer when the app fills every line last year '
        'answered', (tester) async {
      await lastYearsBoxes(2);
      await openItem(tester, 'shelter.nest_boxes');
      expect(typed(tester, '$nest.bat_boxes.number'), '2');
      expect(useEarlier, findsNothing);
    });

    testWidgets('S11-1 AC4: what it filled in is a change: leaving asks, and '
        'discarding writes nothing', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {'$plots.fenced': 'no'});
      await openItem(tester, 'food.food_plots');
      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      await pageBackDiscarding(tester);
      expect(await w.storedAnswers(2026), isEmpty);
    });

    testWidgets('S11-1 AC4: no offer once the year has an answer for the item, '
        "or when only another item's is there to copy, or once something is "
        'typed', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {
        '$plots.fenced': 'no',
        '$nest.target_species': 'Bluebirds',
      });
      await w.answer(2026, {'$nest.target_species': 'Owls'});
      await openItem(tester, 'shelter.nest_boxes');
      expect(useEarlier, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'habitat.brush_management'),
      );
      expect(useEarlier, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'food.food_plots'),
      );
      expect(useEarlier, findsOneWidget);
      await enter(tester, '$plots.size', '3');
      expect(useEarlier, findsNothing);
    });
  });

  group('S06-9 AC1: the fields by kind, validated as typed', () {
    testWidgets("S06-9 AC1: an item's editor, titled with the item's title, "
        'shows a box, a line and a box of several lines with a counter, each '
        "with the app's value where there is no answer", (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      expect(appBarText('Brush Management.'), findsOneWidget);
      // The app's values: the box from the log, the acres, the summary.
      expect(checked(tester, '$_brush.checked'), isTrue);
      expect(typed(tester, '$_brush.acres'), '12.5');
      expect(
        typed(tester, '$_brush.additional'),
        startsWith('1 entry, 12.5 acres, Mar 1, 2026.'),
      );
      // A box with no app value is unchecked.
      expect(checked(tester, '$_brush.mechanical'), isFalse);
      // The box of several lines has a counter: the characters, then the
      // limit with its comma, as the error writes it.
      final long = typed(tester, '$_brush.additional');
      await tester.ensureVisible(text('$_brush.additional'));
      expect(
        find.descendant(
          of: text('$_brush.additional'),
          matching: find.text('${long.length}/2,000'),
        ),
        findsOneWidget,
      );
      // No answer, so nothing to put back.
      expect(useApp('$_brush.acres'), findsNothing);
    });

    testWidgets('S06-9 AC1: a line and a box of several lines validate as '
        'typed, with the error under the field', (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await enter(tester, '$_brush.acres', 'é' * 201);
      expect(
        errorUnder('$_brush.acres', 'Use 200 characters or fewer'),
        findsOneWidget,
      );
      await enter(tester, '$_brush.acres', 'é' * 200);
      expect(
        errorUnder('$_brush.acres', 'Use 200 characters or fewer'),
        findsNothing,
      );
      // The counter counts user-perceived characters: "é" written as e and
      // a combining accent is one.
      await enter(tester, '$_brush.additional', 'Cafe\u0301 ${'x' * 7}');
      expect(errorUnder('$_brush.additional', '12/2,000'), findsOneWidget);
      await enter(tester, '$_brush.additional', 'x' * 2001);
      expect(
        errorUnder('$_brush.additional', 'Use 2,000 characters or fewer'),
        findsOneWidget,
      );
      expect(errorUnder('$_brush.additional', '2,001/2,000'), findsOneWidget);
      // Typing over the limit is never cut short: the error says it.
      expect(typed(tester, '$_brush.additional'), 'x' * 2001);
      // Save is blocked: nothing written, the editor stays.
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
    });

    testWidgets('S06-9 AC1: a choice is one of its options; tapping the '
        'chosen option again shows neither and Save writes empty, while '
        '"Use the app\'s value" still writes null', (tester) async {
      await w.seedRanch();
      await w.answer(2026, {'pwd888.part3.member': 'yes'});
      await openEditor(tester, 'part3');
      const member = 'pwd888.part3.member';
      expect(chosen(tester, member, 'yes'), isTrue);
      expect(chosen(tester, member, 'no'), isFalse);
      await tester.tap(choice(member, 'no'));
      await tester.pumpAndSettle();
      expect(chosen(tester, member, 'yes'), isFalse);
      expect(chosen(tester, member, 'no'), isTrue);
      await tester.tap(choice(member, 'no'));
      await tester.pumpAndSettle();
      expect(chosen(tester, member, 'yes'), isFalse);
      expect(chosen(tester, member, 'no'), isFalse);
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect((await w.storedAnswers(2026))[member], ('', null));

      // "Use the app's value": null.
      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-item-part3')),
      );
      await tester.tap(useApp(member));
      await tester.pumpAndSettle();
      await save(tester);
      expect((await w.storedAnswers(2026))[member], (null, null));
    });

    testWidgets('S06-9 AC1: a field of a kind this build doesn\'t know shows '
        'as its label only', (tester) async {
      final json = jsonDecode(
        File('assets/forms/pwd_888.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final part3 = (json['parts']! as List<Object?>)
          .cast<Map<String, Object?>>()
          .firstWhere((part) => part['key'] == 'part3');
      final fields =
          ((part3['items']! as List<Object?>).single!
                  as Map<String, Object?>)['fields']!
              as List<Object?>;
      (fields.last! as Map<String, Object?>)['kind'] = 'drawing';
      w = ReviewWorld(givenForm: parseFormDefinition(jsonEncode(json)));
      await w.seedRanch();
      await openEditor(tester, 'part3');
      const key = 'pwd888.part3.association_name';
      expect(find.byKey(const ValueKey('item-unknown-$key')), findsOneWidget);
      expect(text(key), findsNothing);
      expect(useApp(key), findsNothing);
      // The known field beside it still edits.
      await tester.tap(choice('pwd888.part3.member', 'yes'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(await w.storedAnswers(2026), {
        'pwd888.part3.member': ('yes', null),
      });
    });
  });

  group('S06-9 AC2: Save, and leaving with changes', () {
    testWidgets('S06-9 AC2: Save writes only the changed fields and closes '
        'the editor; the review shows them', (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await enter(tester, '$_brush.acres', '13');
      await tester.ensureVisible(check('$_brush.mechanical'));
      await tester.pumpAndSettle();
      await tester.tap(check('$_brush.mechanical'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), {
        '$_brush.acres': ('13', null),
        '$_brush.mechanical': ('yes', null),
      });
      await showInReview(tester, reviewField('$_brush.acres'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('report-source-$_brush.acres')),
            )
            .data,
        youWroteThisText,
      );
    });

    testWidgets('S06-9 AC2: Save with no change writes nothing and closes', (
      tester,
    ) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), isEmpty);
    });

    testWidgets('S06-9 AC2: leaving with changes asks "Discard changes?" '
        'first; "Keep editing" stays, "Discard" leaves and writes nothing', (
      tester,
    ) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      // Leaving with no change asks nothing.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(ReportItemEditorScreen), findsNothing);

      await tapInReview(
        tester,
        find.byKey(const ValueKey('report-item-habitat.brush_management')),
      );
      await enter(tester, '$_brush.acres', '13');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(
        find.text("What you changed here won't be saved."),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(typed(tester, '$_brush.acres'), '13');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
    });

    testWidgets('S06-9 AC2: typing a line back to the app\'s value still asks '
        '(it is an answer now), and a box checked and cleared again does too', (
      tester,
    ) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await tester.ensureVisible(check('$_brush.mechanical'));
      await tester.pumpAndSettle();
      await tester.tap(check('$_brush.mechanical'));
      await tester.pumpAndSettle();
      await tester.tap(check('$_brush.mechanical'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      await save(tester);
      // The box cleared on purpose: `no`.
      expect(await w.storedAnswers(2026), {'$_brush.mechanical': ('no', null)});
    });
  });

  group('S06-9 AC3: "Use the app\'s value"', () {
    testWidgets('S06-9 AC3: on a field with an answer, it shows the app\'s '
        'value, and Save writes null', (tester) async {
      await w.seedRanch();
      await w.answer(2026, {'$_brush.acres': '10', '$_brush.checked': 'no'});
      await openEditor(tester, 'habitat.brush_management');
      expect(typed(tester, '$_brush.acres'), '10');
      expect(checked(tester, '$_brush.checked'), isFalse);
      await tester.tap(useApp('$_brush.acres'));
      await tester.pumpAndSettle();
      expect(typed(tester, '$_brush.acres'), '12.5');
      expect(useApp('$_brush.acres'), findsNothing);
      await tester.tap(useApp('$_brush.checked'));
      await tester.pumpAndSettle();
      expect(checked(tester, '$_brush.checked'), isTrue);
      await save(tester);
      expect(await w.storedAnswers(2026), {
        '$_brush.acres': (null, null),
        '$_brush.checked': (null, null),
      });
      // The review shows the app's values again, from the log.
      await showInReview(tester, reviewField('$_brush.acres'));
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('report-value-$_brush.acres')),
            )
            .data,
        '12.5',
      );
    });

    testWidgets('S06-9 AC3 (D06-2): a line typed past its 200 characters '
        'shows its error; "Use the app\'s value" brings back an app value '
        'longer than 200 characters with no error, and Save writes null and '
        'closes', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Long Ranch', county: 'Llano'),
        owners: [
          for (final n in [1, 2, 3]) 'Owner $n ${'x' * 80}',
        ],
      );
      await w.app.setLastProperty(w.ranch.id);
      await w.answer(2026, {_owner: 'Pat Smith'});
      await openEditor(tester, 'part1');
      await enter(tester, _owner, 'y' * 201);
      expect(errorUnder(_owner, 'Use 200 characters or fewer'), findsOne);
      await tester.ensureVisible(useApp(_owner));
      await tester.pumpAndSettle();
      await tester.tap(useApp(_owner));
      await tester.pumpAndSettle();
      expect(typed(tester, _owner).length, greaterThan(200));
      expect(errorUnder(_owner, 'Use 200 characters or fewer'), findsNothing);
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {_owner: (null, null)});
    });
  });

  group('S06-9 AC4: a copied answer in the editor', () {
    testWidgets('S06-9 AC4: a copied answer shows "Copied from 2025" until it '
        'is edited; Save then clears its mark', (tester) async {
      await w.seedRanch();
      await w.answer(2025, {'pwd888.part3.association_name': 'Llano Co-op'});
      await w.service.startFromYear(
        w.form,
        w.ranch.id,
        2026,
        appFilled: (_) => const {},
      );
      await openEditor(tester, 'part3');
      const key = 'pwd888.part3.association_name';
      final copied = find.byKey(const ValueKey('item-copied-$key'));
      expect(
        find.descendant(
          of: copied,
          matching: find.text('Copied from 2025'),
          matchRoot: true,
        ),
        findsOneWidget,
      );
      await enter(tester, key, 'Llano County Co-op');
      expect(copied, findsNothing);
      await save(tester);
      expect((await w.storedAnswers(2026))[key], ('Llano County Co-op', null));
    });
  });

  group('S06-9 AC5: a refused write', () {
    testWidgets('S06-9 AC5: its message shows and the editor stays open with '
        'what was typed (D45); Save works again', (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await enter(tester, '$_brush.acres', '13');
      w.answers.refuse = true;
      await save(tester);
      expect(find.text("The answers couldn't be saved."), findsOneWidget);
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(typed(tester, '$_brush.acres'), '13');
      expect(await w.storedAnswers(2026), isEmpty);
      w.answers.refuse = false;
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {'$_brush.acres': ('13', null)});
    });
  });

  group('S06-9 AC6: a save that finishes after the editor was left', () {
    testWidgets('S06-9 AC6: while it saves, Back says "Saving…" and the '
        'editor stays; when it ends the editor closes', (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      await enter(tester, '$_brush.acres', '13');
      w.answers.hold = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('item-editor-save')));
      await tester.pump();
      await tester.pageBack();
      await tester.pump();
      expect(find.textContaining('Saving'), findsOneWidget);
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      w.answers.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
    });

    for (final refused in [false, true]) {
      testWidgets('S06-9 AC6: with the app taken elsewhere while it saves, '
          'a save that then ${refused ? 'is refused' : 'ends'} changes '
          'nothing on screen and shows nothing', (tester) async {
        await w.seedRanch();
        await openEditor(tester, 'habitat.brush_management');
        await enter(tester, '$_brush.acres', '13');
        w.answers
          ..hold = Completer<void>()
          ..refuse = refused;
        await tester.tap(find.byKey(const ValueKey('item-editor-save')));
        await tester.pump();
        w.container(tester).read(routerProvider).go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        w.answers.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(
          await w.storedAnswers(2026),
          refused ? isEmpty : {'$_brush.acres': ('13', null)},
        );
      });
    }
  });

  group('S06-9 AC8: 320 dp wide at 200% text', () {
    for (final item in [
      'habitat.brush_management',
      'water.watering_facilities',
      'part3',
    ]) {
      testWidgets('S06-9 AC8: the editor of $item: nothing overflows and '
          'every target is at least 48 dp', (tester) async {
        tester.view.physicalSize = const Size(640, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await w.seedRanch();
        await w.answer(2026, {
          '$_brush.acres': '10',
          'pwd888.part3.member': 'yes',
        });
        await w.pump(tester);
        await w.push(tester, AppRoutes.reportItem(w.ranch.id, 2026, item));
        expect(find.byType(ReportItemEditorScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        final scrollable = find.byType(Scrollable).first;
        var steps = 0;
        for (var i = 0; i < 100; i++) {
          steps++;
          await expectReviewGuidelines(tester, '$item, step $i');
          expect(tester.takeException(), isNull);
          final position = tester.state<ScrollableState>(scrollable).position;
          if (position.pixels >= position.maxScrollExtent) break;
          await tester.drag(scrollable, const Offset(0, -500));
          await tester.pumpAndSettle();
        }
        if (item != 'part3') expect(steps, greaterThan(3));
      });
    }
  });
}
