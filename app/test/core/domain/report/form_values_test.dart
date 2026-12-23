// S06-6 AC1 to AC7, AC9, AC10: the form worked out (core/domain/report/
// form_values.dart; reports design 6.6, 7; D16, D50, D52): Part I from the
// rows, each fill rule on counted, retired, unplanned and outside work,
// answers over the app's values, Part II from Part IV, practices on a line
// of their own, a practice with several candidate items, two practices in
// one item, and the certification's date left for ink.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/dashboard.dart';
import 'package:wildlife_plan_tracker/core/domain/map/counted_once.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/answer_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/three_of_seven.dart';

import '../../../support/report_fixtures.dart';

DateTime _d(int month, int day, [int year = 2026]) =>
    DateTime.utc(year, month, day);

String _k(String key) => 'pwd888.$key';

final brush = planPractice(
  'brush',
  Activity.habitatControl,
  catalogKey: 'brush_management',
  description: 'Brush management on the north pasture',
  target: 60,
);
final burn = planPractice(
  'burn',
  Activity.habitatControl,
  catalogKey: 'prescribed_burning',
  order: 1,
);
final fence = planPractice(
  'fence',
  Activity.supplementalShelter,
  catalogKey: 'fence_line_management',
  unit: PracticeUnit.miles,
  order: 2,
);
final spotlight = planPractice(
  'spot',
  Activity.census,
  catalogKey: 'spotlight_counts',
  order: 3,
);

void main() {
  group('S06-6 AC1: Part I from the rows', () {
    test("S06-6 AC1: owners joined as joinWithAnd does; the first owner's "
        'street, "City, TX ZIP" and phone; the tract, the majority county, '
        'no additional county, the year; accounts in one county joined '
        'with ", "', () {
      final form = reportOf(
        owners: const [
          ReportOwner(
            name: 'Pat Smith',
            street: '1 Main St',
            city: 'Anytown',
            state: 'TX',
            zip: '12345',
            phone: '555-0100',
          ),
          ReportOwner(name: 'Lee Smith', street: '9 Elm St'),
        ],
        accounts: const [
          ReportAccount(number: 'R-0001', countyName: 'Llano County'),
          ReportAccount(number: 'R-0002', countyName: 'Llano County'),
        ],
      ).filledForm;
      String value(String key) => form[_k('part1.$key')]!.value;
      expect(value('year'), '2026');
      expect(value('account_number'), 'R-0001, R-0002');
      expect(value('owner_name'), 'Pat Smith and Lee Smith');
      expect(value('mailing_address'), '1 Main St');
      expect(value('city_state_zip'), 'Anytown, TX 12345');
      expect(value('phone'), '555-0100');
      expect(value('tract_name'), 'Home Ranch');
      expect(value('majority_county'), 'Llano County');
      expect(value('additional_counties'), '');
      expect(
        form[_k('part1.owner_name')]!.source,
        FormValueSource.propertyDetails,
      );
      expect(form[_k('part1.year')]!.source, FormValueSource.report);
      expect(
        form[_k('part1.additional_counties')]!.source,
        FormValueSource.none,
      );
    });

    test('S06-6 AC1: across two counties each account has its county; the '
        "additional counties' names are joined with \", \"", () {
      final form = reportOf(
        additionalCounties: const ['Burnet County', 'County 48999'],
        accounts: const [
          ReportAccount(number: 'R-0001', countyName: 'Llano County'),
          ReportAccount(number: 'R-0002', countyName: 'Burnet County'),
        ],
      ).filledForm;
      expect(
        form[_k('part1.account_number')]!.value,
        'R-0001 (Llano County), R-0002 (Burnet County)',
      );
      expect(
        form[_k('part1.additional_counties')]!.value,
        'Burnet County, County 48999',
      );
    });

    test("S06-6 AC1: with no owner, the owner's lines are blank", () {
      final form = reportOf(owners: const []).filledForm;
      for (final key in [
        'owner_name',
        'mailing_address',
        'city_state_zip',
        'phone',
      ]) {
        expect(form[_k('part1.$key')]!.value, '', reason: key);
        expect(form[_k('part1.$key')]!.source, FormValueSource.none);
      }
      expect(form[_k('part1.tract_name')]!.value, 'Home Ranch');
    });
  });

  group('S06-6 AC2: each fill rule', () {
    // Version 1 (2025 to May 31, 2026) has a pond, retired by version 2
    // (from Jun 1, 2026), which adds burning for 2027 only.
    final pond = planPractice(
      'pond',
      Activity.erosionControl,
      catalogKey: 'pond_construction',
      order: 5,
    );
    final burnLater = planPractice(
      'burn-2027',
      Activity.habitatControl,
      catalogKey: 'prescribed_burning',
      years: const [2027],
      order: 6,
    );
    final plans = PropertyPlans(
      versions: [
        PlanVersionInfo(
          id: 'v1',
          versionNumber: 1,
          status: PlanVersionStatus.superseded,
          effectiveFrom: DateTime.utc(2025),
          effectiveTo: DateTime.utc(2026, 5, 31),
          startYear: 2025,
        ),
        PlanVersionInfo(
          id: 'v2',
          versionNumber: 2,
          status: PlanVersionStatus.active,
          effectiveFrom: DateTime.utc(2026, 6),
          startYear: 2025,
        ),
      ],
      practicesByVersion: {
        'v1': [brush, burn, fence, spotlight, pond],
        'v2': [brush, burn, fence, spotlight, burnLater],
      },
    );
    final entries = [
      workEntry('b1', _d(3, 12), practice: brush, amount: 22.5),
      workEntry('b2', _d(2, 3), practice: brush, amount: 20),
      workEntry('r1', _d(3, 1), end: _d(3, 4), practice: burn),
      workEntry('r2', _d(2, 3), practice: burn),
      workEntry('r3', _d(3, 1), end: _d(3, 4), practice: burn),
      workEntry('p1', _d(2, 1), practice: pond),
      workEntry('o1', _d(7, 7), practice: burnLater, amount: 99),
      workEntry('u1', _d(8, 8), activity: Activity.supplementalWater),
      for (final (i, day) in [9, 2, 30, 16].indexed)
        workEntry('s$i', _d(4, day), practice: spotlight),
    ];
    final report = reportOf(
      plans: plans,
      entries: entries,
      completions: const [CompletionInfo(practiceKey: 'fence', year: 2026)],
      features: [
        mapFeature('f1', MapFeatureType.feeder, 1),
        mapFeature('f2', MapFeatureType.feeder, 2),
        mapFeature('f3', MapFeatureType.waterSource, 3),
      ],
    );
    final form = report.filledForm;
    String value(String key) => form[_k(key)]!.value;

    test('S06-6 AC2: workLogged is checked by counted work, retired work or '
        'a done mark; not by unplanned work or work outside the plan\'s '
        'years', () {
      expect(value('habitat.brush_management.checked'), answerYes);
      expect(value('habitat.prescribed_burning.checked'), answerYes);
      // Retired in 2026: its work was done under the plan then in effect.
      expect(value('erosion.pond_construction.checked'), answerYes);
      // A done mark, no entries.
      expect(value('shelter.fence_line.checked'), answerYes);
      // Unplanned water work, and nothing for an item with no practice.
      expect(value('water.watering_facilities.checked'), '');
      expect(value('habitat.grazing_management.checked'), '');
      expect(
        form[_k('habitat.brush_management.checked')]!.source,
        FormValueSource.log,
      );
      expect(
        form[_k('habitat.grazing_management.checked')]!.source,
        FormValueSource.none,
      );
    });

    test('S06-6 AC2: work outside the plan\'s years doesn\'t count, even for '
        'an item that has another practice\'s work', () {
      final outsideOnly = reportOf(
        plans: plans,
        entries: [workEntry('o1', _d(7, 7), practice: burnLater, amount: 9)],
      ).filledForm;
      expect(outsideOnly[_k('habitat.prescribed_burning.checked')]!.value, '');
      expect(
        outsideOnly[_k('habitat.prescribed_burning.burn_date')]!.value,
        '',
      );
      // In the full year, burn's own dates only: not Jul 7.
      expect(
        value('habitat.prescribed_burning.burn_date'),
        isNot(contains('Jul 7')),
      );
    });

    test("S06-6 AC2: loggedAmount is the year's total in the unit, as Home "
        'shows it; blank with none', () {
      expect(value('habitat.brush_management.acres'), '42.5');
      expect(
        report.summary!.progressOf('brush')!.loggedTotal,
        42.5,
        reason: "Home's total",
      );
      expect(value('habitat.prescribed_burning.acres'), '');
      expect(value('shelter.fence_line.length'), '');
    });

    test('S06-6 AC2: workDates in order, each once, ranges kept', () {
      expect(
        value('habitat.prescribed_burning.burn_date'),
        'Feb 3, 2026; Mar 1 to Mar 4, 2026',
      );
      expect(value('erosion.pond_construction.date'), 'Feb 1, 2026');
    });

    test('S06-6 AC2: workDate is the nth date: the spotlight count\'s A, B '
        'and C', () {
      expect(value('census.spotlight.date_a'), 'Apr 2, 2026');
      expect(value('census.spotlight.date_b'), 'Apr 9, 2026');
      expect(value('census.spotlight.date_c'), 'Apr 16, 2026');
    });

    test('S06-6 AC2: featureCount counts the features of the type on the '
        "year's map", () {
      expect(value('food.feeders_minerals.feeders'), '2');
      expect(
        form[_k('food.feeders_minerals.feeders')]!.source,
        FormValueSource.map,
      );
      expect(
        reportOf().filledForm[_k('food.feeders_minerals.feeders')]!.value,
        '',
      );
    });

    test('S06-6 AC2: workSummary as "Texts and labels" has it; the predator '
        "block's takes the whole activity", () {
      expect(
        value('habitat.brush_management.additional'),
        '2 entries, 42.5 acres, Feb 3 to Mar 12, 2026. See Work by activity.',
      );
      expect(
        value('habitat.prescribed_burning.additional'),
        '3 entries, Feb 3 to Mar 4, 2026. See Work by activity.',
      );
      expect(
        value('erosion.pond_construction.additional'),
        '1 entry, Feb 1, 2026. See Work by activity.',
      );
      // A done mark with no entries has nothing to sum up.
      expect(value('shelter.fence_line.additional'), '');

      final hogs = planPractice(
        'hogs',
        Activity.predatorControl,
        catalogKey: 'feral_hog_control',
      );
      final ants = planPractice(
        'ants',
        Activity.predatorControl,
        catalogKey: 'fire_ant_control',
        order: 1,
      );
      final predators = reportOf(
        practices: [hogs, ants],
        entries: [
          workEntry('h1', _d(5, 5), practice: hogs, amount: 3),
          workEntry('a1', _d(6, 1), practice: ants, amount: 2),
        ],
      ).filledForm;
      expect(
        predators[_k('predator.general.additional')]!.value,
        // S10-3 (2026-12-22, O89): one sentence a practice, never added.
        'Practice hogs: 1 entry, 3 acres, May 5, 2026. '
        'Practice ants: 1 entry, 2 acres, Jun 1, 2026. '
        'See Work by activity.',
      );
    });

    test("S06-6 AC2: Part V's attachments count the package's sections", () {
      // Every entry of the year is in Work by activity: 12.
      expect(entries, hasLength(12));
      expect(value('part5.attachments'), 'Work by activity, 12 entries');
      expect(form[_k('part5.attachments')]!.source, FormValueSource.report);
    });
  });

  group('S06-6 AC3: answers', () {
    final withWork = [
      workEntry('b1', _d(3, 12), practice: brush, amount: 22.5),
    ];

    test("S06-6 AC3: an answer wins over the app's value, which the field "
        'still carries, with the year it was copied from', () {
      final form = reportOf(
        practices: [brush],
        entries: withWork,
        answers: {
          _k('habitat.brush_management.acres'): '30',
          _k('habitat.brush_management.checked'): answerNo,
          _k('part1.tract_name'): 'North Tract',
          _k('habitat.brush_management.additional'): 'Cedar cleared.',
        },
        copiedFrom: {_k('habitat.brush_management.additional'): 2025},
      ).filledForm;
      final acres = form[_k('habitat.brush_management.acres')]!;
      expect(acres.value, '30');
      expect(acres.source, FormValueSource.answer);
      expect(acres.appValue, '22.5');
      expect(acres.copiedFromYear, isNull);
      final box = form[_k('habitat.brush_management.checked')]!;
      expect(box.value, answerNo);
      expect(box.isChecked, isFalse);
      expect(box.appValue, answerYes);
      expect(form[_k('part1.tract_name')]!.appValue, 'Home Ranch');
      final copied = form[_k('habitat.brush_management.additional')]!;
      expect(copied.copiedFromYear, 2025);
      expect(copied.value, 'Cedar cleared.');
    });

    test("S06-6 AC3: a null answer doesn't win; the field shows the app's "
        'value and carries no app value of its own', () {
      final form = reportOf(
        practices: [brush],
        entries: withWork,
        answers: {_k('habitat.brush_management.acres'): null},
      ).filledForm;
      final acres = form[_k('habitat.brush_management.acres')]!;
      expect(acres.value, '22.5');
      expect(acres.source, FormValueSource.log);
      expect(acres.appValue, isNull);
    });

    test('S06-6 AC3: an empty answer prints blank and is the user\'s', () {
      final form = reportOf(
        practices: [brush],
        entries: withWork,
        answers: {_k('habitat.brush_management.acres'): ''},
      ).filledForm;
      final acres = form[_k('habitat.brush_management.acres')]!;
      expect(acres.value, '');
      expect(acres.source, FormValueSource.answer);
      expect(form.printedValues, isNot(contains(acres.key)));
    });

    test('S06-6 AC3: an empty choice prints neither box and shows as the '
        "user's; an option's key prints that box", () {
      final neither = reportOf(answers: {_k('part3.member'): ''}).filledForm;
      final member = neither[_k('part3.member')]!;
      expect(member.value, '');
      expect(member.source, FormValueSource.answer);
      expect(neither.printedValues, isNot(contains(_k('part3.member'))));
      final yes = reportOf(answers: {_k('part3.member'): 'yes'}).filledForm;
      expect(yes.printedValues[_k('part3.member')], 'yes');
      final none = reportOf().filledForm[_k('part3.member')]!;
      expect(none.source, FormValueSource.none);
    });

    test("S06-6 AC3: a key the form doesn't know, or a value its field can't "
        'hold, is read as no answer (D16)', () {
      final report = reportOf(
        practices: [brush],
        entries: withWork,
        answers: {
          _k('habitat.brush_management.checked'): 'maybe',
          _k('part3.member'): 'perhaps',
          _k('habitat.brush_management.acres'): 'x' * 201,
          _k('habitat.no_such_item.checked'): answerYes,
        },
      );
      final form = report.filledForm;
      expect(form[_k('habitat.brush_management.checked')]!.value, answerYes);
      expect(
        form[_k('habitat.brush_management.checked')]!.source,
        FormValueSource.log,
      );
      expect(form[_k('part3.member')]!.value, '');
      expect(form[_k('habitat.brush_management.acres')]!.value, '22.5');
      expect(form[_k('habitat.no_such_item.checked')], isNull);
      // Kept as stored.
      expect(
        report.answers[_k('habitat.brush_management.checked')]!.value,
        'maybe',
      );
    });

    test('S06-6 AC3: every field of the form is in the model', () {
      final form = reportOf().filledForm;
      expect(
        [for (final field in form.fields) field.key],
        [for (final field in pwd888.allFields) field.fullKey],
      );
    });
  });

  group('S06-6 AC4: Part II follows Part IV', () {
    PartTwoBox box(FilledForm form, Activity activity) =>
        form.partTwo.singleWhere((b) => b.activity == activity);

    test('S06-6 AC4: a box is checked when an item under its activity is '
        'checked by the app; its reading is Met or In progress alike (O64, '
        'Q223)', () {
      final report = reportOf(
        practices: [brush, fence, spotlight],
        entries: [workEntry('b1', _d(3, 12), practice: brush, amount: 22.5)],
        completions: const [CompletionInfo(practiceKey: 'fence', year: 2026)],
      );
      final form = report.filledForm;
      final habitat = box(form, Activity.habitatControl);
      expect(habitat.isChecked, isTrue);
      expect(habitat.state, ActivityState.inProgress);
      expect(habitat.reading, 'In progress: 22.5 of 60 acres');
      final shelter = box(form, Activity.supplementalShelter);
      expect(shelter.isChecked, isTrue);
      expect(shelter.state, ActivityState.met);
      expect(shelter.reading, 'Met');
      final census = box(form, Activity.census);
      expect(census.isChecked, isFalse);
      expect(census.reading, 'Not started');
      expect(box(form, Activity.erosionControl).reading, 'Not in plan');
      expect(form[_k('part2.habitat_control')]!.isChecked, isTrue);
      expect(
        [for (final b in form.partTwo) b.activity],
        [
          Activity.habitatControl,
          Activity.erosionControl,
          Activity.predatorControl,
          Activity.census,
          Activity.supplementalWater,
          Activity.supplementalFood,
          Activity.supplementalShelter,
        ],
        reason: "the form's order, census fourth",
      );
    });

    test('S06-6 AC4: "In progress" alone when two practices are in progress '
        'or the one has no target', () {
      final form = reportOf(
        practices: [brush, burn],
        entries: [
          workEntry('b1', _d(3, 12), practice: brush, amount: 5),
          workEntry('r1', _d(3, 1), practice: burn),
        ],
      ).filledForm;
      expect(box(form, Activity.habitatControl).reading, 'In progress');
    });

    test('S06-6 AC4: an item the user checked by hand checks its box; an '
        'answer on the box itself wins', () {
      final byHand = reportOf(
        practices: [brush],
        answers: {_k('erosion.gully_shaping.checked'): answerYes},
      ).filledForm;
      expect(box(byHand, Activity.erosionControl).isChecked, isTrue);
      expect(
        box(byHand, Activity.erosionControl).field.source,
        FormValueSource.log,
      );

      final overridden = reportOf(
        practices: [brush],
        entries: [workEntry('b1', _d(3, 12), practice: brush)],
        answers: {
          _k('part2.habitat_control'): answerNo,
          _k('part2.census'): answerYes,
        },
      ).filledForm;
      final habitat = box(overridden, Activity.habitatControl);
      expect(habitat.isChecked, isFalse);
      expect(habitat.field.source, FormValueSource.answer);
      expect(habitat.field.appValue, answerYes);
      expect(box(overridden, Activity.census).isChecked, isTrue);
    });

    test('S06-6 AC4: a detail box checked or copied forward doesn\'t check '
        'Part II: only an item\'s own box does', () {
      final form = reportOf(
        answers: {_k('habitat.brush_management.mechanical.grubber'): answerYes},
        copiedFrom: {_k('habitat.brush_management.mechanical.grubber'): 2025},
      ).filledForm;
      expect(box(form, Activity.habitatControl).isChecked, isFalse);
    });

    test('S06-6 AC4: unplanned work alone, and work outside the plan\'s '
        'years, check nothing and give the hint', () {
      final later = planPractice(
        'later',
        Activity.census,
        catalogKey: 'spotlight_counts',
        years: const [2027],
      );
      final form = reportOf(
        practices: [brush, later],
        entries: [
          workEntry('u1', _d(8, 8), activity: Activity.supplementalWater),
          workEntry('o1', _d(8, 9), practice: later),
          workEntry('b1', _d(3, 12), practice: brush),
          workEntry('u2', _d(3, 13), activity: Activity.habitatControl),
        ],
      ).filledForm;
      final water = box(form, Activity.supplementalWater);
      expect(water.isChecked, isFalse);
      expect(water.unplannedOnly, isTrue);
      final census = box(form, Activity.census);
      expect(census.isChecked, isFalse);
      expect(census.unplannedOnly, isTrue);
      // Planned work under habitat as well: no hint.
      expect(box(form, Activity.habitatControl).unplannedOnly, isFalse);
      expect(box(form, Activity.erosionControl).unplannedOnly, isFalse);
      expect(
        unplannedWorkHint,
        'Unplanned work logged; it may not count until the plan is amended.',
      );
    });

    test(
      'S06-6 AC4: with no plan in effect, every box reads "Not in plan"',
      () {
        final form = reportOf(
          withPlan: false,
          entries: [workEntry('u1', _d(8, 8), activity: Activity.census)],
        ).filledForm;
        expect(
          form.partTwo.every((b) => b.state == ActivityState.notInPlan),
          isTrue,
        );
        expect(form.partTwo.every((b) => !b.isChecked), isTrue);
        expect(box(form, Activity.census).unplannedOnly, isTrue);
      },
    );
  });

  group('S06-6 AC5: a practice on a line of its own', () {
    test('S06-6 AC5: forest_management, pond_tank_improvements and a '
        "practice in the plan's own words are on lines of their own under "
        "their activities, after the form's items, with box, description, "
        'amount and dates; they count toward Part II', () {
      final forest = planPractice(
        'forest',
        Activity.habitatControl,
        catalogKey: 'forest_management',
        description: 'Forest stand improvement',
      );
      final tank = planPractice(
        'tank',
        Activity.supplementalWater,
        catalogKey: 'pond_tank_improvements',
        description: 'Desilt the stock tank',
        order: 1,
      );
      final own = planPractice(
        'own',
        Activity.census,
        description: 'Quail call counts',
        order: 2,
      );
      final form = reportOf(
        practices: [forest, tank, own],
        entries: [
          workEntry('f1', _d(2, 3), practice: forest, amount: 12),
          workEntry('f2', _d(3, 1), end: _d(3, 4), practice: forest, amount: 3),
          workEntry('o1', _d(5, 5), practice: own),
        ],
      ).filledForm;
      FilledPart part(Activity activity) =>
          form.parts.singleWhere((p) => p.part.activity == activity);

      final forestLine = part(Activity.habitatControl).ownLines.single;
      expect(forestLine.practice.description, 'Forest stand improvement');
      expect(forestLine.reason, OwnLineReason.notOnForm);
      expect(forestLine.checked, isTrue);
      expect(forestLine.amount, '15 acres');
      expect(forestLine.dates, 'Feb 3, 2026; Mar 1 to Mar 4, 2026');

      final tankLine = part(Activity.supplementalWater).ownLines.single;
      expect(tankLine.reason, OwnLineReason.notOnForm);
      expect(tankLine.checked, isFalse);
      expect(tankLine.amount, '');
      expect(tankLine.dates, '');

      final ownLine = part(Activity.census).ownLines.single;
      expect(ownLine.reason, OwnLineReason.ownWords);
      expect(ownLine.practice.description, 'Quail call counts');
      expect(ownLine.checked, isTrue);

      // They count toward Part II; no form item got them.
      bool checked(Activity a) =>
          form.partTwo.singleWhere((b) => b.activity == a).isChecked;
      expect(checked(Activity.habitatControl), isTrue);
      expect(checked(Activity.census), isTrue);
      expect(checked(Activity.supplementalWater), isFalse);
      expect(form.items.where((i) => i.practices.isNotEmpty), isEmpty);
      expect(notOnTpwdListLabel, "Not on TPWD's list for this activity");
    });
  });

  group('S06-6 AC6: a practice with several candidate items', () {
    final riparian = planPractice(
      'riparian',
      Activity.habitatControl,
      catalogKey: 'riparian_wetland_management',
      description: 'Riparian and wetland management',
    );
    final work = [workEntry('r1', _d(4, 4), practice: riparian, amount: 5)];
    String forKey(String item) =>
        itemForKey(pwd888, 'riparian_wetland_management', item);
    const ripItem = 'habitat.riparian_management';
    const wetItem = 'habitat.wetland_enhancement';

    test('S06-6 AC6: with no answer of yes, it checks no candidate, is on a '
        'line of its own, and each candidate is marked with it', () {
      final form = reportOf(practices: [riparian], entries: work).filledForm;
      for (final item in [ripItem, wetItem]) {
        final filled = form.items.singleWhere((i) => i.item.key == item);
        expect(filled.box!.isChecked, isFalse, reason: item);
        expect(filled.practices, isEmpty);
        expect(filled.candidates.single.practice, riparian);
        expect(filled.candidates.single.placed, isFalse);
      }
      final line = form.ownLines.single;
      expect(line.reason, OwnLineReason.severalCandidates);
      expect([for (final i in line.candidates) i.key], [ripItem, wetItem]);
      expect(line.checked, isTrue);
      expect(
        form.partTwo
            .singleWhere((b) => b.activity == Activity.habitatControl)
            .isChecked,
        isTrue,
      );
    });

    test('S06-6 AC6: yes for one candidate fills that item from the '
        "practice's work (box and summary); its line goes; the other stays "
        'marked; no reads as no answer', () {
      final form = reportOf(
        practices: [riparian],
        entries: work,
        answers: {forKey(ripItem): answerYes, forKey(wetItem): answerNo},
      ).filledForm;
      final rip = form.items.singleWhere((i) => i.item.key == ripItem);
      expect(rip.box!.isChecked, isTrue);
      expect(rip.practices, [riparian]);
      expect(rip.candidates.single.placed, isTrue);
      expect(
        form[_k('$ripItem.additional')]!.value,
        '1 entry, 5 acres, Apr 4, 2026. See Work by activity.',
      );
      final wet = form.items.singleWhere((i) => i.item.key == wetItem);
      expect(wet.box!.isChecked, isFalse);
      expect(wet.candidates.single.placed, isFalse);
      expect(form[_k('$wetItem.additional')]!.value, '');
      expect(form.ownLines, isEmpty);
    });

    test('S06-6 AC6: yes for both fills both, and Part II\'s box is checked '
        'once', () {
      final form = reportOf(
        practices: [riparian],
        entries: work,
        answers: {forKey(ripItem): answerYes, forKey(wetItem): answerYes},
      ).filledForm;
      for (final item in [ripItem, wetItem]) {
        expect(form[_k('$item.checked')]!.isChecked, isTrue, reason: item);
      }
      expect(form.ownLines, isEmpty);
      expect(form[_k('part2.habitat_control')]!.value, answerYes);
    });

    test('S06-6 AC6: only no answers read as none: the line stays', () {
      final form = reportOf(
        practices: [riparian],
        entries: work,
        answers: {forKey(ripItem): answerNo, forKey(wetItem): answerNo},
      ).filledForm;
      expect(form.ownLines.single.reason, OwnLineReason.severalCandidates);
      expect(form[_k('$ripItem.checked')]!.isChecked, isFalse);
    });

    test('S06-6 AC6: the predator practices span the seven species; yes '
        'for two puts it in both and checks Part II once', () {
      final coyotes = planPractice(
        'pred',
        Activity.predatorControl,
        catalogKey: 'predator_management',
      );
      final form = reportOf(
        practices: [coyotes],
        entries: [workEntry('c1', _d(1, 9), practice: coyotes)],
        answers: {
          itemForKey(pwd888, 'predator_management', 'predator.coyotes'):
              answerYes,
          itemForKey(pwd888, 'predator_management', 'predator.feral_cats_dogs'):
              answerYes,
        },
      ).filledForm;
      final marked = [
        for (final item in form.items)
          if (item.candidates.isNotEmpty) item.item.key,
      ];
      expect(marked, hasLength(7));
      expect(form[_k('predator.coyotes.checked')]!.isChecked, isTrue);
      expect(form[_k('predator.feral_cats_dogs.checked')]!.isChecked, isTrue);
      expect(form[_k('predator.bobcat.checked')]!.isChecked, isFalse);
      expect(form[_k('part2.predator_control')]!.isChecked, isTrue);
    });
  });

  group('S06-6 AC7: two practices in one item', () {
    // S10-3 (2026-12-22, O89): the sum of the two seasons' acres is
    // withdrawn; "Size:" is the larger season's.
    test(
      'S06-6 AC7: the food plots: the item is checked by either; the '
      'larger season\'s acres; each practice checks its own season\'s box',
      () {
        final warm = planPractice(
          'warm',
          Activity.supplementalFood,
          catalogKey: 'food_plots_warm_season',
        );
        final cool = planPractice(
          'cool',
          Activity.supplementalFood,
          catalogKey: 'food_plots_cool_season',
          order: 1,
        );
        final warmOnly = reportOf(
          practices: [warm, cool],
          entries: [workEntry('w1', _d(5, 1), practice: warm, amount: 4)],
        ).filledForm;
        String value(FilledForm f, String key) =>
            f[_k('food.food_plots.$key')]!.value;
        expect(value(warmOnly, 'checked'), answerYes);
        expect(value(warmOnly, 'warm_season'), answerYes);
        expect(value(warmOnly, 'cool_season'), '');
        expect(value(warmOnly, 'size'), '4');

        final both = reportOf(
          practices: [warm, cool],
          entries: [
            workEntry('w1', _d(5, 1), practice: warm, amount: 4),
            workEntry('c1', _d(10, 1), practice: cool, amount: 2.5),
          ],
        ).filledForm;
        expect(value(both, 'warm_season'), answerYes);
        expect(value(both, 'cool_season'), answerYes);
        expect(value(both, 'size'), '4');
      },
    );

    // S10-3 (2026-12-22, O89): amounts are never added across practices.
    test('S06-6 AC7: the watering practices: one sentence for each, with its '
        'own amount', () {
      final troughs = planPractice(
        'troughs',
        Activity.supplementalWater,
        catalogKey: 'troughs_and_drinkers',
        unit: PracticeUnit.each,
      );
      final windmill = planPractice(
        'windmill',
        Activity.supplementalWater,
        catalogKey: 'well_windmill_overflow',
        unit: PracticeUnit.each,
        order: 1,
      );
      final checks = planPractice(
        'checks',
        Activity.supplementalWater,
        catalogKey: 'water_source_checks',
        unit: PracticeUnit.hours,
        order: 2,
      );
      final form = reportOf(
        practices: [troughs, windmill, checks],
        entries: [
          workEntry('t1', _d(5, 1), practice: troughs, amount: 2),
          workEntry('w1', _d(5, 2), practice: windmill, amount: 1),
          workEntry('k1', _d(5, 3), practice: checks, amount: 6),
        ],
      ).filledForm;
      expect(form[_k('water.watering_facilities.checked')]!.isChecked, isTrue);
      expect(
        form[_k('water.watering_facilities.additional')]!.value,
        // S08-9 (2026-12-21, Q283): `each` with no word reads "done".
        'Practice troughs: 1 entry, 2 done, May 1, 2026. '
        'Practice windmill: 1 entry, 1 done, May 2, 2026. '
        'Practice checks: 1 entry, 6 hours, May 3, 2026. '
        'See Work by activity.',
      );
      final item = form.items.singleWhere(
        (i) => i.item.key == 'water.watering_facilities',
      );
      expect(item.practices, [troughs, windmill, checks]);
    });
  });

  group('S06-6 AC9: the bundled form and catalog', () {
    test('S06-6 AC9: every catalog practice lands in an item, a candidate '
        'list or a line of its own', () {
      final catalog = parseCatalog(
        File('assets/catalog/practices.json').readAsStringSync(),
      );
      expect(catalog.practices, isNotEmpty);
      final practices = [
        for (final (i, p) in catalog.practices.indexed)
          planPractice(
            'p$i',
            p.activity,
            catalogKey: p.key,
            description: p.name,
            order: i,
          ),
      ];
      final form = reportOf(practices: practices).filledForm;
      final landed = <String, List<String>>{};
      for (final item in form.items) {
        for (final practice in item.practices) {
          landed.putIfAbsent(practice.catalogKey!, () => []).add('item');
        }
        for (final candidate in item.candidates) {
          landed
              .putIfAbsent(candidate.practice.catalogKey!, () => [])
              .add('candidate');
        }
      }
      for (final line in form.ownLines) {
        landed.putIfAbsent(line.practice.catalogKey!, () => []).add('line');
      }
      final missing = [
        for (final p in catalog.practices)
          if (!landed.containsKey(p.key)) p.key,
      ];
      expect(missing, isEmpty);
      expect([
        for (final line in form.ownLines)
          if (line.reason == OwnLineReason.notOnForm) line.practice.catalogKey,
      ], unorderedEquals(pwd888.catalogNotOnForm));
      // Each own-line practice is under its own activity's part.
      for (final part in form.parts) {
        for (final line in part.ownLines) {
          expect(line.practice.activity, part.part.activity);
        }
      }
    });
  });

  group('S06-6 AC10: the certification\'s date', () {
    test('S06-6 AC10: an answer stored under pwd888.certification.date is '
        'kept and never printed: the model leaves the date blank', () {
      final key = certificationDateKey(pwd888);
      expect(key, 'pwd888.certification.date');
      final report = reportOf(answers: {key: 'Jan 15, 2027'});
      final date = report.filledForm[key]!;
      expect(date.value, '');
      expect(date.source, FormValueSource.none);
      expect(date.appValue, isNull);
      expect(date.isAnswered, isFalse);
      expect(report.filledForm.printedValues, isNot(contains(key)));
      // Stored as it was (D16).
      expect(report.answers[key]!.value, 'Jan 15, 2027');
    });
  });

  group('S13-2: lines from the map', () {
    final boxes = planPractice(
      'boxes',
      Activity.supplementalShelter,
      catalogKey: 'nest_boxes',
      unit: PracticeUnit.each,
    );
    final warm = planPractice(
      'warm',
      Activity.supplementalFood,
      catalogKey: 'food_plots_warm_season',
      order: 1,
    );
    final cool = planPractice(
      'cool',
      Activity.supplementalFood,
      catalogKey: 'food_plots_cool_season',
      order: 2,
    );
    final stands = planPractice(
      'stands',
      Activity.census,
      catalogKey: 'stand_counts',
      unit: PracticeUnit.each,
      order: 3,
    );
    final practices = [boxes, warm, cool, stands];
    final plots = PracticePlaces(
      types: const [MapFeatureType.foodPlot],
      measure: PlaceMeasure.acres,
    );

    /// A plot drawn as about [acres] acres, which it measures to the
    /// hundredth.
    ReportFeature plot(String id, double acres) {
      const side = 0.0008696;
      final shape = AreaGeometry.ring([
        GeoPoint(30, -98),
        GeoPoint(30, -98 + side),
        GeoPoint(30 + side * acres / 2, -98 + side),
        GeoPoint(30 + side * acres / 2, -98),
      ]);
      expect((areaAcres(shape)! * 100).round() / 100, acres, reason: id);
      return ReportFeature(
        MapFeatureInfo(
          id: id,
          type: MapFeatureType.foodPlot,
          name: id,
          geometry: shape,
        ),
      );
    }

    PickedPlaces picked(List<ReportFeature> places) => PickedPlaces([
      for (final place in places) (info: place.info, deleted: place.deleted),
    ], picks: plots);

    String size(
      List<ReportEntry> entries,
      Map<String, PickedPlaces> pickedPlaces, {
      Map<String, String?> answers = const {},
    }) => reportOf(
      practices: practices,
      entries: entries,
      pickedPlaces: pickedPlaces,
      answers: answers,
    ).filledForm[_k('food.food_plots.size')]!.value;

    test('S13-2: one plot of 2 acres, disked and planted in the warm season '
        'and planted again in the cool season, is "Size: 2"', () {
      final plotA = plot('A', 2);
      final work = [
        workEntry('disk', _d(3, 28), practice: warm, amount: 2),
        workEntry('plant', _d(4, 12), practice: warm, amount: 2),
        workEntry('again', _d(9, 3), practice: cool, amount: 2),
      ];
      final places = {
        for (final entry in work) entry.id: picked([plotA]),
      };
      expect(size(work, places), '2');
      // Typed instead, the warm season's two entries add, as they did.
      expect(size(work, const {}), '4');
    });

    test("S13-2: the seasons' plots are each counted once: two plots are "
        'both, and one planted in both seasons is one', () {
      final (a, b) = (plot('A', 2), plot('B', 3));
      final work = [
        workEntry('w', _d(4, 12), practice: warm, amount: 2),
        workEntry('c', _d(9, 3), practice: cool, amount: 5),
      ];
      expect(
        size(work, {
          'w': picked([a]),
          'c': picked([a, b]),
        }),
        '5',
      );
      final apart = [
        work.first,
        workEntry('c', _d(9, 3), practice: cool, amount: 3),
      ];
      expect(
        size(apart, {
          'w': picked([a]),
          'c': picked([b]),
        }),
        '5',
      );
    });

    test('S13-2: beside a typed amount it is never less than the larger '
        "season's acres", () {
      final a = plot('A', 2);
      final work = [
        workEntry('w', _d(4, 12), practice: warm, amount: 6),
        workEntry('c', _d(9, 3), practice: cool, amount: 2),
      ];
      expect(
        size(work, {
          'c': picked([a]),
        }),
        '6',
      );
      expect(size(work, const {}), '6');
    });

    test('S13-2: the year\'s typed size wins, with what the app has beside '
        'it', () {
      final a = plot('A', 2);
      final field = reportOf(
        practices: practices,
        entries: [workEntry('w', _d(4, 12), practice: warm, amount: 2)],
        pickedPlaces: {
          'w': picked([a]),
        },
        answers: {_k('food.food_plots.size'): '7.5'},
      ).filledForm[_k('food.food_plots.size')]!;
      expect((field.value, field.appValue), ('7.5', '2'));
    });

    test("S13-2: nest boxes, bat houses and raptor poles on the year's map "
        'tick their boxes and give their numbers, each its own type', () {
      final form = reportOf(
        practices: practices,
        features: [
          for (var i = 0; i < 12; i++)
            mapFeature('n$i', MapFeatureType.nestBox, i),
          mapFeature('b1', MapFeatureType.batHouse, 20),
          mapFeature('b2', MapFeatureType.batHouse, 21),
        ],
      ).filledForm;
      String line(String key) =>
          '${form[_k('shelter.nest_boxes.$key')]!.value}|'
          '${form[_k('shelter.nest_boxes.$key.number')]!.value}';
      expect(line('cavity'), 'yes|12');
      expect(line('bat_boxes'), 'yes|2');
      expect(line('raptor_poles'), '|');
      expect(
        form[_k('shelter.nest_boxes.cavity')]!.source,
        FormValueSource.map,
      );
      // The item's own box, and Part II's, still need work.
      expect(form[_k('shelter.nest_boxes.checked')]!.value, '');
      expect(form[_k('part2.supplemental_shelter')]!.value, '');
    });

    test('S13-2: a typed number wins over the map; a box a person unticked '
        'has no number from the map', () {
      String line(Map<String, String?> answers) {
        final form = reportOf(
          practices: practices,
          features: [mapFeature('b', MapFeatureType.batHouse, 1)],
          answers: {
            for (final MapEntry(:key, :value) in answers.entries)
              _k('shelter.nest_boxes.bat_boxes$key'): value,
          },
        ).filledForm;
        final box = form[_k('shelter.nest_boxes.bat_boxes')]!;
        return '${box.isChecked}|'
            '${form[_k('shelter.nest_boxes.bat_boxes.number')]!.value}';
      }

      expect(line(const {}), 'true|1');
      expect(line(const {'.number': '6'}), 'true|6');
      expect(line(const {'': answerNo}), 'false|');
      expect(line(const {'': answerNo, '.number': '6'}), 'false|6');
    });

    test('S13-2: "Number of stands" is the distinct stands the stand counts '
        'name, one deleted since included; other places and other work name '
        'none', () {
      String count(List<ReportEntry> entries, {String? typed}) => reportOf(
        practices: practices,
        entries: entries,
        features: [
          mapFeature('s1', MapFeatureType.blindOrStand, 1),
          ReportFeature(
            mapFeature('s2', MapFeatureType.blindOrStand, 2).info,
            deleted: true,
          ),
          mapFeature('s3', MapFeatureType.blindOrStand, 3),
          mapFeature('gate', MapFeatureType.gate, 4),
        ],
        answers: {_k('census.stand_counts.stands'): ?typed},
      ).filledForm[_k('census.stand_counts.stands')]!.value;
      final counts = [
        workEntry(
          'c1',
          _d(9, 1),
          practice: stands,
          featureIds: const ['s1', 'gate'],
        ),
        workEntry(
          'c2',
          _d(9, 8),
          practice: stands,
          featureIds: const ['s2', 's1'],
        ),
        workEntry('w', _d(4, 1), practice: warm, featureIds: const ['s3']),
      ];
      expect(count(counts), '2');
      expect(count(counts, typed: '5'), '5');
      expect(count([workEntry('c', _d(9, 1), practice: stands)]), '');
    });

    test('S13-2: the app fills the lines it has a value for, answered or not: '
        "a box's number too when a person unticked the box", () {
      Set<String> filled({
        List<ReportFeature> features = const [],
        Map<String, String?> answers = const {},
      }) => appFilledKeys(
        reportOf(
          practices: practices,
          entries: [workEntry('w', _d(4, 12), practice: warm, amount: 2)],
          features: features,
          answers: answers,
        ),
      );
      final bats = [mapFeature('b', MapFeatureType.batHouse, 1)];
      final box = _k('shelter.nest_boxes.bat_boxes');
      final lines = {box, '$box.number'};
      final size = _k('food.food_plots.size');
      expect(filled(), contains(size));
      expect(filled().intersection(lines), isEmpty);
      // The person's own words, which last year still brings.
      expect(filled(), isNot(contains(_k('food.food_plots.additional'))));
      expect(filled(features: bats), containsAll({...lines, size}));
      expect(
        filled(features: bats, answers: {box: answerNo, size: '9'}),
        containsAll({...lines, size}),
      );
    });

    test("D13-1: last year's copied answer gives way to this year's value, and "
        "comes back without one; a kept or typed answer and the person's own "
        'words stay', () {
      final size = _k('food.food_plots.size');
      final words = _k('food.food_plots.additional');
      final bats = _k('shelter.nest_boxes.bat_boxes');
      FilledForm form({bool worked = true, int? from = 2025}) => reportOf(
        practices: practices,
        entries: [
          if (worked) workEntry('w', _d(4, 12), practice: warm, amount: 2),
        ],
        features: [mapFeature('b', MapFeatureType.batHouse, 1)],
        answers: {size: '7', words: 'Milo.', bats: answerNo},
        copiedFrom: {size: ?from, words: ?from, bats: ?from},
      ).filledForm;
      expect(form()[size]!.value, '2');
      expect(form()[size]!.copiedFromYear, isNull);
      expect(form()[words]!.value, 'Milo.');
      // The box gives way, so its number prints.
      expect(form()[bats]!.isChecked, isTrue);
      expect(form()['$bats.number']!.value, '1');
      expect(form(worked: false)[size]!.value, '7');
      expect(form(from: null)[size]!.value, '7');
      expect(form(from: null)['$bats.number']!.value, isEmpty);
    });

    test('S13-2: an item chosen for a practice counts as chosen when it is '
        "about to be copied, but for the year's own answer", () {
      final wetland = planPractice(
        'wet',
        Activity.habitatControl,
        catalogKey: 'riparian_wetland_management',
      );
      const item = 'habitat.riparian_management';
      final box = _k('$item.checked');
      final choice = _k('item_for.riparian_wetland_management.$item');
      Set<String> filled({String? now, String? copied}) => appFilledKeys(
        reportOf(
          practices: [wetland],
          entries: [workEntry('w', _d(4, 12), practice: wetland, amount: 2)],
          answers: {choice: ?now},
        ),
        placing: {choice: ?copied},
      );
      expect(filled(), isNot(contains(box)));
      expect(filled(copied: answerYes), contains(box));
      expect(filled(now: answerNo, copied: answerYes), isNot(contains(box)));
    });

    test('S13-2: with nothing picked and no such places on the map, every '
        'line prints what the form before this version printed', () {
      final before = _formBefore();
      final entries = [
        workEntry('w1', _d(3, 28), practice: warm, amount: 2),
        workEntry('w2', _d(4, 12), practice: warm, amount: 2),
        workEntry('c1', _d(9, 3), practice: cool, amount: 3),
        workEntry('n1', _d(1, 14), practice: boxes, amount: 12),
        workEntry('n2', _d(8, 9), practice: boxes, amount: 12),
        workEntry('s1', _d(9, 1), practice: stands, amount: 1),
      ];
      for (final answers in [
        const <String, String?>{},
        {
          _k('food.food_plots.size'): '9',
          _k('shelter.nest_boxes.cavity'): answerYes,
          _k('shelter.nest_boxes.cavity.number'): '14',
          _k('shelter.nest_boxes.bat_boxes'): answerNo,
          _k('shelter.nest_boxes.bat_boxes.number'): '2',
          _k('census.stand_counts.stands'): '3',
        },
      ]) {
        Map<String, String> printed(FormDefinition form) => reportOf(
          practices: practices,
          entries: entries,
          features: [
            mapFeature('f1', MapFeatureType.feeder, 1),
            mapFeature('f2', MapFeatureType.foodPlot, 2),
            mapFeature('f3', MapFeatureType.blindOrStand, 3),
          ],
          answers: answers,
          form: form,
        ).filledForm.printedValues;
        expect(printed(pwd888), printed(before));
        expect(
          printed(pwd888)[_k('food.food_plots.size')],
          answers.isEmpty ? '4' : '9',
        );
      }
    });
  });
}

/// The bundled form with the rules its version 3 had where S13-2 put the
/// map's.
FormDefinition _formBefore() {
  final file = jsonDecode(
    File('assets/forms/pwd_888.json').readAsStringSync(),
  ) as Map<String, Object?>;
  var changed = 0;
  void walk(Object? node) {
    if (node is List<Object?>) node.forEach(walk);
    if (node is! Map<String, Object?>) return;
    if (node['fill'] case final Map<String, Object?> fill
        when node['carry'] == true) {
      final rule = fill['rule'];
      if (rule == 'placesAmount' && fill['unit'] != null) {
        node['fill'] = {'rule': 'largestAmount', 'unit': fill['unit']};
        changed++;
      } else if (const {
        'placesAmount',
        'featureAny',
        'featureCount',
      }.contains(rule)) {
        node.remove('fill');
        changed++;
      }
    }
    node.values.forEach(walk);
  }

  walk(file['parts']);
  expect(changed, 8);
  return parseFormDefinition(jsonEncode(file));
}
