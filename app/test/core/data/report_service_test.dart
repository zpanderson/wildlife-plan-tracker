// ReportService: S06-4 AC5, "Start from last year" (startFromYear; reports
// design 6.6; D1, D5, D50), and S06-5 AC2 and AC9, the year's inputs
// (readInputs; design 6.5; D37, D51).
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart'
    show PracticeFields;
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart' show newId;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/entry_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_inputs.dart';
import 'package:wildlife_plan_tracker/core/domain/report/setup_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/feature_helpers.dart' show FeatureTestApp;
import '../../support/fixture_ecoregions.dart' show diskCountyDirectory;
import '../../support/placement_helpers.dart' show outline;
import '../../support/report_rows.dart';
import '../../support/test_app.dart'
    show diskCatalog, diskReferences, diskSpeciesCatalog;
import '../../support/test_dates.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart';
import 'photo_test_helpers.dart';

final form = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

// Keys that carry (Part III, Part IV's details and Additional Information,
// the package's choices, an item choice) and keys that don't (Part I and
// II, an item's own box, an amount, dates).
const member = 'pwd888.part3.member';
const association = 'pwd888.part3.association_name';
// S10-3 (2026-12-22, O89, Q293): a line a job fills no longer carries, so a
// box and a blank about the year's setup stand for those that do, and the
// grubber's box for those that don't.
const grazing = 'pwd888.habitat.grazing_management.hilf';
const grazingOther = 'pwd888.habitat.grazing_management.other.describe';
const additional = 'pwd888.habitat.brush_management.additional';
const grubber = 'pwd888.habitat.brush_management.mechanical.grubber';
const document = 'package.document.3f2b9c1e-7a4d-4e8f-9b0a-1c2d3e4f5a6b';
const itemFor =
    'pwd888.item_for.riparian_wetland_management.habitat.wetland_enhancement';
const itemForNo =
    'pwd888.item_for.riparian_wetland_management.habitat.riparian_management';
const itemForGone =
    'pwd888.item_for.riparian_wetland_management.habitat.no_such_item';
const ownerName = 'pwd888.part1.owner_name';
const part2 = 'pwd888.part2.habitat_control';
const ownBox = 'pwd888.habitat.brush_management.checked';
const acres = 'pwd888.habitat.brush_management.acres';
const burnDate = 'pwd888.habitat.prescribed_burning.burn_date';
const unknown = 'pwd999.part9.from_a_newer_form';

/// A database with a property, its answers repository and the service.
final class Fixture {
  Fixture([ChangeSink? sink]) : data = TestData() {
    answers = ReportAnswerRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    );
    service = ReportService(db: data.db, answers: answers);
  }

  final TestData data;
  late final ReportAnswerRepository answers;
  late final ReportService service;
  late final Property property;

  Future<void> setUp() async => property = await data.property('Home Ranch');

  /// A raw answer row of [year] with the derived id.
  Future<void> answer(
    int year,
    String key,
    String? value, {
    int? copiedFromYear,
    String? deletedAt,
    String? id,
  }) => insertAnswerRow(
    data.db,
    id: id ?? reportAnswerId(property.id, year, key),
    propertyId: property.id,
    year: year,
    fieldKey: key,
    value: value,
    copiedFromYear: copiedFromYear,
    deletedAt: deletedAt,
  );

  /// [year]'s live answers as (key, value, copied from).
  Future<List<(String, String?, int?)>> year(int year) async => [
    for (final row in await answers.getYear(property.id, year))
      (row.fieldKey, row.value, row.copiedFromYear),
  ];

  /// "Start from last year" into [year], while the app fills [appFilled].
  Future<CopiedAnswers?> start(
    int year, {
    AppFilledKeys appFilled = nothingFilled,
  }) => service.startFromYear(form, property.id, year, appFilled: appFilled);
}

/// A year the app has nothing for.
Set<String> nothingFilled(Map<String, String> placing) => const {};

void main() {
  late Fixture f;

  setUp(() async {
    f = Fixture();
    await f.setUp();
  });
  tearDown(() => f.data.close());

  group("S11-1 AC4: one item's answers of an earlier year", () {
    const size = 'pwd888.food.food_plots.size';
    const fenced = 'pwd888.food.food_plots.fenced';
    const crops = 'pwd888.food.food_plots.warm_season.crops';

    Future<EarlierAnswers?> offered([
      int year = 2026,
      AppFilledKeys appFilled = nothingFilled,
    ]) => f.service.earlierAnswersTo(
      form,
      f.property.id,
      year,
      itemFieldKeys(form, 'food.food_plots'),
      appFilled: appFilled,
    );

    test('S11-1 AC4: the latest earlier year with an answer of the item that '
        "carries gives the item's alone, and nothing is written", () async {
      await f.answer(2023, size, '9');
      await f.answer(2024, size, '2');
      await f.answer(2024, fenced, 'no');
      await f.answer(2024, crops, 'Milo');
      // A later year, of another item only.
      await f.answer(2025, association, 'Hill Country WMA');
      await f.answer(2025, crops, 'Oats');
      final earlier = (await offered())!;
      expect(earlier.fromYear, 2024);
      expect(earlier.answers, {size: '2', fenced: 'no'});
      expect(await f.year(2026), isEmpty);
    });

    test('S11-1 AC4: none once the year has an answer of the item; another '
        "item's, and one put back to the app's value, are none", () async {
      await f.answer(2025, size, '2');
      await f.answer(2026, association, 'Hill Country WMA');
      await f.answer(2026, fenced, null);
      expect(await offered(), isNotNull);
      await f.answer(2026, crops, 'Wheat');
      expect(await offered(), isNull);
    });

    test('S11-1 AC4: none with no earlier answer', () async {
      await f.answer(2027, size, '2');
      expect(await offered(), isNull);
    });

    test('S13-2: a line the app fills this year is left to it, and with only '
        'such lines there is no offer; the items another copy would choose '
        "don't count, since this one doesn't copy them", () async {
      await f.answer(2025, size, '7');
      await f.answer(2025, itemFor, 'yes');
      final asked = <Map<String, String>>[];
      Set<String> filled(Map<String, String> placing) {
        asked.add(placing);
        return {size};
      }

      expect(await offered(2026, filled), isNull);
      await f.answer(2025, fenced, 'no');
      expect((await offered(2026, filled))!.answers, {fenced: 'no'});
      expect(asked, everyElement(isEmpty));
      expect((await offered())!.answers, {size: '7', fenced: 'no'});
    });
  });

  group('S13-2: Start from last year leaves the app its lines', () {
    const boxes = 'pwd888.shelter.nest_boxes.cavity.number';

    test("S13-2: a line the app fills isn't copied; the others are, and one "
        'copied before stays as it is', () async {
      await f.answer(2025, boxes, '10');
      await f.answer(2025, association, 'Llano Co-op');
      await f.answer(2025, additional, 'Grubbed mesquite.');
      await f.answer(2026, additional, 'Copied before', copiedFromYear: 2025);
      expect(await f.start(2026, appFilled: (_) => {boxes, additional}), (
        fromYear: 2025,
        copied: 1,
      ));
      expect(await f.year(2026), [
        (additional, 'Copied before', 2025),
        (association, 'Llano Co-op', 2025),
      ]);
    });

    test("S13-2: a year with only lines the app fills isn't offered", () async {
      await f.answer(2025, boxes, '10');
      Future<int?> offered(Set<String> filled) => f.service.yearToStartFrom(
        form,
        f.property.id,
        2026,
        appFilled: (_) => filled,
      );
      expect(await offered({boxes}), isNull);
      expect(await offered(const {}), 2025);
    });

    test('S13-2: the items chosen for practices count as copied first: a line '
        "the app then fills isn't copied either", () async {
      await f.answer(2025, itemFor, 'yes');
      await f.answer(2025, itemForNo, 'no');
      await f.answer(2025, additional, 'Last year');
      expect(
        await f.start(
          2026,
          appFilled: (placing) => {
            if (placing[itemFor] == 'yes' && placing[itemForNo] == 'no')
              additional,
          },
        ),
        (fromYear: 2025, copied: 2),
      );
      expect(
        [for (final (key, _, _) in await f.year(2026)) key],
        [itemForNo, itemFor],
      );
    });
  });

  group('S06-4 AC5: Start from last year', () {
    test('S06-4 AC5: it copies the latest earlier year\'s answers that carry '
        '(item_for answers, yes and no, for pairs the form has), '
        'marked with that year, and nothing of Part I, Part II, an item\'s '
        'own box, amounts or dates', () async {
      for (final (key, value) in [
        (member, 'yes'),
        (association, 'Hill Country WMA'),
        (grazing, 'yes'),
        (additional, 'Grubbed mesquite along the creek.'),
        (document, 'yes'),
        (itemFor, 'yes'),
        (itemForNo, 'no'),
        (itemForGone, 'yes'),
        (ownerName, 'Pat Example'),
        (part2, 'yes'),
        (ownBox, 'yes'),
        (acres, '40'),
        (burnDate, 'Feb 3, 2025'),
        (grubber, 'yes'),
      ]) {
        await f.answer(2025, key, value);
      }
      final result = await f.start(2026);
      expect(result, (fromYear: 2025, copied: 7));
      expect(await f.year(2026), [
        (document, 'yes', 2025),
        (additional, 'Grubbed mesquite along the creek.', 2025),
        (grazing, 'yes', 2025),
        (itemForNo, 'no', 2025),
        (itemFor, 'yes', 2025),
        (association, 'Hill Country WMA', 2025),
        (member, 'yes', 2025),
      ]);
      final rows = await f.answers.getYear(f.property.id, 2026);
      for (final row in rows) {
        expect(row.id, reportAnswerId(f.property.id, 2026, row.fieldKey));
        expect(row.createdBy, 'user-1');
      }
    });

    test('S06-4 AC5: it takes the latest earlier year with any live, '
        'non-null answer, skipping years with only deleted, null or unknown '
        'rows; later years are never read', () async {
      await f.answer(2023, member, 'no');
      await f.answer(2024, association, 'From 2024');
      await f.answer(2025, member, null);
      await f.answer(2025, association, 'Deleted', deletedAt: reportRowTime);
      await f.answer(2025, unknown, 'kept as it is');
      await f.answer(2025, grazing, 'perhaps');
      await f.answer(2026, additional, 'This year');
      expect(
        await f.service.latestEarlierYear(form, f.property.id, 2026),
        2024,
      );
      expect(await f.start(2025), (fromYear: 2024, copied: 1));
      expect(await f.year(2025), [
        (grazing, 'perhaps', null),
        (association, 'From 2024', 2024),
        (member, null, null),
        (unknown, 'kept as it is', null),
      ]);
    });

    test('S06-4 AC5: a latest year with nothing that carries is passed over '
        'for the year before it with an answer that copies (observation '
        '15)', () async {
      await f.answer(2024, association, 'From 2024');
      await f.answer(2025, ownerName, 'Pat Example');
      expect(
        await f.service.latestEarlierYear(form, f.property.id, 2026),
        2024,
      );
      expect(await f.start(2026), (fromYear: 2024, copied: 1));
      expect(await f.year(2026), [(association, 'From 2024', 2024)]);
    });

    test(
      'S06-4 AC5: with earlier answers but none that carries, there is no '
      'earlier year: it writes nothing and gives null (observation 15)',
      () async {
        await f.answer(2024, ownerName, 'Pat Example');
        await f.answer(2025, ownerName, 'Pat Example');
        expect(
          await f.service.latestEarlierYear(form, f.property.id, 2026),
          isNull,
        );
        expect(await f.start(2026), isNull);
        expect(await f.year(2026), isEmpty);
      },
    );

    test('S06-4 AC5: with no earlier answer it writes nothing and gives '
        'null', () async {
      await f.answer(2026, member, 'yes');
      await f.answer(2027, association, 'Later');
      expect(await f.start(2026), isNull);
      expect(
        await f.service.latestEarlierYear(form, f.property.id, 2026),
        isNull,
      );
      expect(await f.year(2026), [(member, 'yes', null)]);
    });

    test('S06-4 AC5: it copies into fields with no row or a null value; an '
        'answer there, the empty one included, is kept', () async {
      for (final key in [
        member,
        association,
        grazing,
        additional,
        grazingOther,
      ]) {
        await f.answer(2025, key, _valueFor(key));
      }
      await f.answer(2026, member, 'no');
      await f.answer(2026, association, '');
      await f.answer(2026, grazing, null);
      await f.answer(2026, additional, 'Deleted', deletedAt: reportRowTime);
      expect(await f.start(2026), (fromYear: 2025, copied: 3));
      expect(await f.year(2026), [
        (additional, _valueFor(additional), 2025),
        (grazing, _valueFor(grazing), 2025),
        (grazingOther, _valueFor(grazingOther), 2025),
        (association, '', null),
        (member, 'no', null),
      ]);
    });

    test('S06-4 AC5: a copied empty answer stays blank on purpose, and an '
        'empty choice stays "neither box" (Q228 (a))', () async {
      await f.answer(2025, additional, '');
      await f.answer(2025, member, '');
      expect(await f.start(2026), (fromYear: 2025, copied: 2));
      expect(await f.year(2026), [(additional, '', 2025), (member, '', 2025)]);
    });

    test('S10-6: the year to start from is the latest with answers, while '
        'a copy would fill a field, whatever the year already has', () async {
      Future<int?> offered() => f.service.yearToStartFrom(
        form,
        f.property.id,
        2026,
        appFilled: nothingFilled,
      );
      expect(await offered(), isNull);
      // A line that a job fills, and a key this build doesn't know, don't
      // copy.
      await f.answer(2025, grubber, 'yes');
      await f.answer(2025, unknown, 'yes');
      expect(await offered(), isNull);
      await f.answer(2024, association, 'Co-op');
      expect(await offered(), 2024);
      await f.answer(2025, member, 'yes');
      await f.answer(2025, additional, '');
      expect(await offered(), 2025);
      // This year's other answers, and "Use the app's value", don't end it.
      await f.answer(2026, association, 'Llano Co-op');
      await f.answer(2026, member, null);
      expect(await offered(), 2025);

      expect(await f.start(2026), (fromYear: 2025, copied: 2));
      expect(await offered(), isNull);
      expect(await f.start(2026), (fromYear: 2025, copied: 0));
    });

    test('S06-4 AC5: an answer with a key this build doesn\'t know is neither '
        'copied nor changed', () async {
      await f.answer(2025, unknown, 'from a newer form');
      await f.answer(2025, member, 'yes');
      await f.answer(2026, 'pwd999.part9.other', null);
      final before = await storedRows(
        f.data.db,
        'report_answers',
        reportAnswerColumns,
      );
      expect(await f.start(2026), (fromYear: 2025, copied: 1));
      final after = await storedRows(
        f.data.db,
        'report_answers',
        reportAnswerColumns,
      );
      expect(after, hasLength(before.length + 1));
      for (final row in before) {
        expect(after, contains(equals(row)));
      }
      expect(await f.year(2026), [
        (member, 'yes', 2025),
        ('pwd999.part9.other', null, null),
      ]);
    });

    test('S06-4 AC5: a value its field can\'t hold isn\'t copied', () async {
      await f.answer(2025, grazing, 'perhaps');
      await f.answer(2025, association, 'a' * 201);
      await f.answer(2025, member, 'yes');
      expect(await f.start(2026), (fromYear: 2025, copied: 1));
      expect(await f.year(2026), [(member, 'yes', 2025)]);
    });

    test('S06-4 AC5: run twice, it gives the same rows', () async {
      await f.answer(2025, member, 'yes');
      await f.answer(2025, association, 'Hill Country WMA');
      expect(await f.start(2026), (fromYear: 2025, copied: 2));
      final once = await storedRows(
        f.data.db,
        'report_answers',
        reportAnswerColumns,
      );
      final changes = await f.data.rawCount('changes');
      f.data.stamps.advance(const Duration(hours: 1));
      expect(await f.start(2026), (fromYear: 2025, copied: 0));
      expect(
        await storedRows(f.data.db, 'report_answers', reportAnswerColumns),
        once,
      );
      expect(await f.data.rawCount('changes'), changes);
    });

    test('S06-4 AC5: on two databases from the same rows it gives the same '
        'rows', () async {
      final other = Fixture();
      addTearDown(other.data.close);
      // The same property id on both, as a restore or sync gives it.
      await other.data.db.customStatement(
        'INSERT INTO properties (id, created_at, created_by, updated_at, '
        'updated_by, name) VALUES (?, ?, ?, ?, ?, ?)',
        [
          f.property.id,
          reportRowTime,
          reportRowUser,
          reportRowTime,
          reportRowUser,
          'Home Ranch',
        ],
      );
      other.property = f.property;
      for (final fixture in [f, other]) {
        await fixture.answer(2025, member, 'yes');
        await fixture.answer(2025, grazing, 'yes');
        await fixture.answer(2025, ownerName, 'Pat Example');
        await fixture.answer(2026, association, '');
      }
      other.data.stamps
        ..user = 'user-2'
        ..advance(const Duration(days: 3));
      await f.start(2026);
      await other.start(2026);
      Future<List<(String, String, String?, int?)>> rowsOf(Fixture x) async => [
        for (final row in await x.data.db.select(x.data.db.reportAnswers).get())
          (row.id, row.fieldKey, row.value, row.copiedFromYear),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      expect(await rowsOf(other), await rowsOf(f));
      expect((await rowsOf(f)).where((r) => r.$4 == 2025), hasLength(2));
    });

    test('S06-4 AC5: it runs in one transaction: a failed write leaves '
        'nothing copied', () async {
      final failing = Fixture(_FailingSink(after: 2));
      addTearDown(failing.data.close);
      await failing.setUp();
      for (final key in [member, association, grazing, additional]) {
        await failing.answer(2025, key, _valueFor(key));
      }
      await expectLater(failing.start(2026), throwsA(isA<StateError>()));
      expect(await failing.year(2026), isEmpty);
    });

    test('S06-4 AC5: a year after today\'s is refused as invalid and a '
        'deleted property as gone, writing nothing', () async {
      await f.answer(2025, member, 'yes');
      await f.answer(2026, member, 'no');
      await expectLater(
        f.start(2027),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await f.data.writer.softDelete(
        f.data.db.properties,
        f.property.id,
        f.data.stamps.stamp,
      );
      await expectLater(f.start(2026), throwsRefused(WriteRefusalReason.gone));
      expect(await f.year(2026), [(member, 'no', null)]);
      expect(await f.year(2027), isEmpty);
    });

    test('S06-4 AC4, AC5: a copy is a person\'s answer to edit: editing it '
        'clears the mark', () async {
      await f.answer(2025, association, 'Hill Country WMA');
      await f.start(2026);
      await f.answers.writeAnswer(
        form,
        propertyId: f.property.id,
        year: 2026,
        fieldKey: association,
        value: 'Llano Basin WMA',
      );
      expect(await f.year(2026), [(association, 'Llano Basin WMA', null)]);
    });
  });

  group('QA S06-4 AC5 (round 2)', () {
    /// A value each known field of the bundled form can hold.
    String valueOf(FormFieldDef field) => switch (field.kind) {
      FormFieldKind.check => 'yes',
      FormFieldKind.choice => field.options.first.key,
      _ => 'A ${field.key}',
    };

    test('QA S06-4 AC5 (round 2): with every field of the bundled form '
        'answered last year, "Start from last year" copies exactly the '
        'fields marked carry, never pwd888.certification.date', () async {
      final fields = [
        for (final field in form.allFields)
          if (field.kind != FormFieldKind.unknown) field,
      ];
      expect(fields, hasLength(439));
      for (final field in fields) {
        await f.answer(2025, field.fullKey, valueOf(field));
      }
      final carried = {
        for (final field in fields)
          if (field.carry) field.fullKey,
      };
      expect(carried, isNot(contains('pwd888.certification.date')));
      expect(await f.start(2026), (fromYear: 2025, copied: carried.length));
      final copied = await f.year(2026);
      expect({for (final (key, _, _) in copied) key}, carried);
      for (final (key, value, from) in copied) {
        expect(from, 2025, reason: key);
        expect(
          value,
          valueOf(fields.firstWhere((x) => x.fullKey == key)),
          reason: key,
        );
      }
    });

    test('QA S06-4 AC5 (round 2, observation 10): an item_for '
        'answer for a practice the form lists in one item only is copied, as '
        'every pair the form has is', () async {
      const single =
          'pwd888.item_for.brush_management.habitat.brush_management';
      await f.answer(2025, single, 'no');
      expect(await f.start(2026), (fromYear: 2025, copied: 1));
      expect(await f.year(2026), [(single, 'no', 2025)]);
    });
  });

  group('QA S06-4 AC5 (round 5): the year it takes is a year the copy '
      'takes from (observation 15)', () {
    const certificationDate = 'pwd888.certification.date';

    test('QA S06-4 AC5 (round 5): 2025 holding only one answer of a kind '
        'the copy takes (a carry field, an empty answer, a package choice, '
        'an item_for pair yes or no) is the year, and the copy takes that '
        'one answer from it', () async {
      for (final (key, value) in [
        (association, 'Hill Country WMA'),
        (association, ''),
        (additional, 'Grubbed mesquite.'),
        (grazingOther, 'Native grasses'),
        (document, 'no'),
        (itemFor, 'yes'),
        (itemForNo, 'no'),
      ]) {
        final g = Fixture();
        await g.setUp();
        await g.answer(2024, member, 'yes');
        await g.answer(2025, key, value);
        expect(
          await g.service.latestEarlierYear(form, g.property.id, 2026),
          2025,
          reason: '$key $value',
        );
        expect(await g.start(2026), (
          fromYear: 2025,
          copied: 1,
        ), reason: '$key $value');
        expect(await g.year(2026), [(key, value, 2025)], reason: key);
        await g.data.close();
      }
    });

    test('QA S06-4 AC5 (round 5): 2025 holding only answers the copy never '
        'takes (Part I, Part II, an own box, amounts, dates, the '
        "certification's date, an item_for pair the form doesn't have, a "
        "key this build doesn't know, a value its field can't hold, a text "
        'over its 200 characters from another phone, null, deleted) is '
        'passed over for 2024; with nothing in 2024 either, there is no '
        'year', () async {
      Future<void> seed2025(Fixture g) async {
        for (final (key, value) in [
          (ownerName, 'Pat Example'),
          ('pwd888.part1.phone', '512-555-0100'),
          (part2, 'yes'),
          (ownBox, 'yes'),
          (acres, '40'),
          (burnDate, 'Feb 3, 2025'),
          (certificationDate, 'Dec 1, 2025'),
          (itemForGone, 'yes'),
          (unknown, 'kept as it is'),
          (grazing, 'perhaps'),
          (association, 'x' * 201),
          (member, null),
        ]) {
          await g.answer(2025, key, value);
        }
        await g.answer(2025, additional, 'Deleted', deletedAt: reportRowTime);
      }

      final g = Fixture();
      await g.setUp();
      await seed2025(g);
      expect(
        await g.service.latestEarlierYear(form, g.property.id, 2026),
        isNull,
      );
      expect(await g.start(2026), isNull);
      expect(await g.year(2026), isEmpty);
      await g.answer(2024, member, 'no');
      expect(
        await g.service.latestEarlierYear(form, g.property.id, 2026),
        2024,
      );
      expect(await g.start(2026), (fromYear: 2024, copied: 1));
      expect(await g.year(2026), [(member, 'no', 2024)]);
      await g.data.close();
    });

    test('QA S06-4 AC5 (round 5): which rows this year already has does not '
        'change the year: with 2026 holding the one answer 2025 would '
        'copy, it is still 2025, which copies nothing; another property\'s '
        'answers, and a later year\'s, never count', () async {
      await f.answer(2024, member, 'yes');
      await f.answer(2025, association, 'From 2025');
      await f.answer(2026, association, 'Typed in 2026');
      await f.answer(2027, additional, 'A later year');
      final other = await f.data.property('Other Ranch');
      await insertAnswerRow(
        f.data.db,
        id: reportAnswerId(other.id, 2025, member),
        propertyId: other.id,
        year: 2025,
        fieldKey: member,
        value: 'yes',
      );
      expect(
        await f.service.latestEarlierYear(form, f.property.id, 2026),
        2025,
      );
      expect(await f.start(2026), (fromYear: 2025, copied: 0));
      expect(await f.year(2026), [(association, 'Typed in 2026', null)]);
      // The other property's answer counts for that property alone.
      expect(await f.service.latestEarlierYear(form, other.id, 2026), 2025);
      expect(await f.service.latestEarlierYear(form, other.id, 2025), isNull);
    });
  });

  group('QA S06-5 AC2 (round 2)', () {
    test("QA S06-5 AC2 (round 2): readInputs reads the tables the report's "
        'provider watches (reportTables), no more and no fewer', () async {
      final probe = _Reads();
      final p = PhotoData(
        AppDatabase(NativeDatabase.memory().interceptWith(probe)),
      );
      addTearDown(p.close);
      p.data.stamps.now = DateTime.utc(2026, 12, 31, 12);
      final propertyId = await p.property();
      final entryId = await p.entry(propertyId);
      await p.photos.addAll([prepared(propertyId)], entryId: entryId);
      final service = ReportService(
        db: p.db,
        answers: ReportAnswerRepository(
          p.db,
          clock: p.data.stamps.clock,
          currentUserId: p.data.stamps.currentUserId,
        ),
      );
      probe.statements.clear();
      final inputs = await service.readInputs(propertyId, 2026, form: form);
      expect(inputs!.entries, hasLength(1));
      expect(inputs.photos, hasLength(1));
      final from = RegExp(r'\b(?:FROM|JOIN)\s+"?(\w+)"?', caseSensitive: false);
      final read = {
        for (final statement in probe.statements)
          for (final match in from.allMatches(statement)) match[1]!,
      };
      expect(read, {for (final table in reportTables(p.db)) table.entityName});
    });
  });

  test('S15-11: readInputs has what the live places are used for', () async {
    final map = FeatureTestApp();
    addTearDown(map.db.close);
    final property = await map.property('Home Ranch');
    final (_, [plots]) = await map.app.addPlan(
      property.id,
      startYear: 2025,
      practices: [
        PracticeFields(
          activity: Activity.supplementalFood,
          description: 'Food plots',
          unit: PracticeUnit.acres,
        ),
      ],
    );
    final place = await map.feeder(
      property.id,
      'Feeder 1',
      practiceKey: plots.practiceKey,
    );
    final inputs = await ReportService(
      db: map.db,
      answers: ReportAnswerRepository(
        map.db,
        clock: map.app.clock,
        currentUserId: () async => 'local:test-user',
      ),
    ).readInputs(property.id, 2026, form: form);
    expect(inputs!.placeUses.practicesOf(place.id), {plots.practiceKey});
  });

  group('QA S06-7 AC9 (round 3): "Logged on site" from the rows', () {
    test('QA S06-7 AC9 (round 3): an entry logged with a position on a '
        'property with no boundary, and on one whose stored boundary this '
        'build can\'t read, has a blank "Logged on site" cell in the CSV '
        'written from the rows', () async {
      final p = PhotoData();
      addTearDown(p.close);
      p.data.stamps.now = DateTime.utc(2026, 9, 15, 12);
      final service = ReportService(
        db: p.db,
        answers: ReportAnswerRepository(
          p.db,
          clock: p.data.stamps.clock,
          currentUserId: p.data.stamps.currentUserId,
        ),
      );
      final column = entryColumns.singleWhere(
        (c) => c.header == 'Logged on site',
      );
      Future<(LoggedSiteStatus, String)> cellFor(String name) async {
        final property = await p.data.propertyService.save(
          fields: PropertyFields(name: name, totalAcres: 100),
          owners: const [],
          accounts: const [],
        );
        if (name == 'Unreadable') {
          await p.db.customStatement(
            'UPDATE properties SET boundary = ? WHERE id = ?',
            ['{"type": "Polygon", "coordinates": "not a shape"}', property.id],
          );
        }
        await p.data.entries.addLogged(
          EntryFields(
            propertyId: property.id,
            activity: Activity.habitatControl,
            startDate: DateTime.utc(2026, 3, 3),
            endDate: DateTime.utc(2026, 3, 3),
            description: 'Cleared a trail',
          ),
          LoggedFix.tryCreate(30.015, -97.995, 10),
        );
        final inputs = await service.readInputs(property.id, 2026, form: form);
        final report = buildYearReport(
          inputs!,
          year: 2026,
          today: DateTime.utc(2026, 9, 15),
        );
        final work = report.workEntries.single;
        expect(work.exported.loggedOnSite, isNull, reason: name);
        // The cell as the file writes it: the row's cell under the header.
        final lines = csvText(
          entryColumns,
          report.exportedEntries,
        ).substring(1).split('\r\n');
        final header = lines.first.split(',');
        final at = header.indexOf('Logged on site');
        expect(at, isNonNegative);
        expect(csvCell(column, work.exported.loggedOnSite), '');
        return (work.loggedSite, lines[1].split(',')[at]);
      }

      expect(await cellFor('No boundary'), (LoggedSiteStatus.noBoundary, ''));
      expect(await cellFor('Unreadable'), (
        LoggedSiteStatus.unreadableBoundary,
        '',
      ));
    });
  });

  readInputsTests();
  censusInputsTests();
}

/// S07-13 AC1: `readInputs` adds the year's and the year before's census
/// records, written through the census write path.
void censusInputsTests() {
  group('S07-13 AC1: ReportService.readInputs adds the census', () {
    late CensusData c;
    late ReportService service;
    late String ranch;

    setUp(() async {
      c = CensusData();
      // Jan 5, 2027: a count of Dec 31, 2026 is in the past.
      c.stamps.now = DateTime.utc(2027, 1, 5, 12);
      ranch = await c.property();
      service = ReportService(
        db: c.db,
        answers: ReportAnswerRepository(
          c.db,
          clock: c.stamps.clock,
          currentUserId: c.stamps.currentUserId,
        ),
      );
    });
    tearDown(() => c.close());

    test("S07-15 AC4: a survey's lines' latest change is read, deleted lines "
        'included: an undone tap moves it', () async {
      final record = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 8, 12)),
        spotlight,
        counts: {bucks: 3},
      );
      Future<DateTime?> read() async => (await service.readInputs(
        ranch,
        2026,
        form: form,
      ))!.surveys.single.linesChangedAt;
      Future<DateTime> latestStored() async =>
          [for (final line in await c.allLines(record.detailId)) line.updatedAt]
              .reduce((a, b) => b.isAfter(a) ? b : a);
      expect(await read(), await latestStored());
      c.stamps.advance(const Duration(minutes: 5));
      final tap = await c.census.addTap(record.detailId, does);
      c.stamps.advance(const Duration(minutes: 5));
      await c.census.undoTap(tap);
      final undone = (await c.allLines(record.detailId))
          .singleWhere((line) => line.id == tap);
      expect(undone.deletedAt, isNotNull);
      expect(await read(), undone.updatedAt);
      expect(await read(), await latestStored());
      // The totals still add the live lines alone.
      final inputs = (await service.readInputs(ranch, 2026, form: form))!;
      expect(
        inputs.surveys.single.totals.count('white_tailed_deer', 'adultFemale'),
        0,
      );
      expect(
        inputs.surveys.single.totals.count('white_tailed_deer', 'adultMale'),
        3,
      );
    });

    test("S07-13 AC1: the year's and the year before's live surveys, each "
        "with its entry's date, its live links and the sums of "
        'its live lines; live harvest records with their dates; the '
        "routes' live measurements; the property's own species; the species "
        'file and the references as given. Nothing of two years before, '
        'of a deleted entry, survey or line, or of another property', () async {
      final route = await c.route(ranch);
      final feeder = await c.feeder(ranch);
      final visibility = RouteVisibilityRepository(
        c.db,
        clock: c.stamps.clock,
        currentUserId: c.stamps.currentUserId,
      );
      final measured = await visibility.add(
        propertyId: ranch,
        featureId: route,
        fields: const MeasurementFields(visibleAcres: 420, routeMiles: 7.7),
      );
      final dropped = await visibility.add(
        propertyId: ranch,
        featureId: route,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 9, 1),
          visibleAcres: 380,
        ),
      );
      await visibility.softDelete(dropped.id);
      Future<CensusRecord> count(DateTime date, {String? notes}) =>
          c.census.add(
            c.countEntry(ranch, date: date, notes: notes),
            spotlight,
            featureIds: [route, feeder],
            counts: {bucks: 3, does: 5, hogs: 2},
          );
      // A count that crossed midnight: it stays on the night it started.
      final night = await count(DateTime.utc(2026, 12, 31));
      final lastYear = await count(DateTime.utc(2025, 8, 20));
      await count(DateTime.utc(2024, 8, 20));
      final gone = await count(DateTime.utc(2026, 8, 12));
      await c.entryService.softDelete(gone.entry.id);
      // A line taken back: it adds nothing.
      final undone = await c.census.addTap(night.detailId, fawns);
      await c.census.undoTap(undone);
      final harvest = await c.census.add(
        c.countEntry(ranch, date: DateTime.utc(2026, 1, 3)),
        buck,
      );
      final own = await c.species.addCustom(
        ranch,
        name: 'Red stag',
        group: 'hoofed',
      );
      // Another property's count.
      final other = await c.property('Other Ranch');
      await c.census.add(c.countEntry(other), spotlight, counts: {bucks: 9});

      final species = diskSpeciesCatalog();
      final references = diskReferences();
      final inputs = (await service.readInputs(
        ranch,
        2026,
        form: form,
        species: species,
        references: references,
      ))!;
      final byEntry = {for (final s in inputs.surveys) s.entryId: s};
      expect(byEntry.keys.toSet(), {night.entry.id, lastYear.entry.id});
      final read = byEntry[night.entry.id]!;
      expect(read.survey.id, night.detailId);
      expect(read.date, DateTime.utc(2026, 12, 31));
      expect(read.featureIds, unorderedEquals([route, feeder]));
      expect(read.totals.count('white_tailed_deer', 'adultMale'), 3);
      expect(read.totals.count('white_tailed_deer', 'adultFemale'), 5);
      expect(read.totals.count('white_tailed_deer', 'young'), 0);
      expect(read.totals.count('feral_hog', 'unidentified'), 2);
      expect(byEntry[lastYear.entry.id]!.date, DateTime.utc(2025, 8, 20));
      expect(inputs.harvests.single.harvest.id, harvest.detailId);
      expect(inputs.harvests.single.date, DateTime.utc(2026, 1, 3));
      expect(inputs.harvests.single.harvest.ageYears, 3.5);
      expect(inputs.measurements.keys, [route]);
      expect(
        [for (final m in inputs.measurements[route]!) m.id],
        [measured.id],
      );
      expect(inputs.measurements[route]!.single.visibleAcres, 420);
      expect(inputs.measurements[route]!.single.routeMiles, 7.7);
      expect(
        [for (final row in inputs.propertySpecies) (row.key, row.name)],
        [(own.speciesKey, 'Red stag')],
      );
      expect(inputs.species, same(species));
      expect(inputs.references.keys, [
        for (final r in references.references) r.id,
      ]);
      expect(
        inputs.references[ReferenceIds.tpwdGuidelinesEpxtAppendixM]?.title,
        startsWith('Appendix M: Herd Composition'),
      );

      // The model reads them: the night's count on its route, 420 acres.
      final report = buildYearReport(
        inputs,
        year: 2026,
        today: DateTime.utc(2027, 1, 5),
      );
      final run = report.census!.runs.single;
      expect(run.record.entryId, night.entry.id);
      expect(run.acres.visibleAcres, 420);
      expect(run.acres.miles, 7.7);
      expect(
        report.census!.lastYearRuns.single.record.entryId,
        lastYear.entry.id,
      );
      expect(report.census!.harvests.single.harvest.entryId, harvest.entry.id);
      // 2027's report has 2026's counts as last year's.
      final next = (await service.readInputs(ranch, 2027, form: form))!;
      expect([for (final s in next.surveys) s.entryId], [night.entry.id]);
      expect(next.harvests.single.entryId, harvest.entry.id);
      expect(next.species, isNull);
      expect(next.references, isEmpty);
    });
  });
}

/// Records every SELECT sent to the database.
final class _Reads extends QueryInterceptor {
  final statements = <String>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    statements.add(statement);
    return super.runSelect(executor, statement, args);
  }
}

/// A stored value each carried key can hold.
String _valueFor(String key) => switch (key) {
  member || grazing => 'yes',
  association => 'Hill Country WMA',
  additional => 'Grubbed mesquite.',
  grazingOther => 'Native mix',
  _ => 'x',
};

/// Passes [after] changes, then throws: a write that fails partway.
final class _FailingSink implements ChangeSink {
  _FailingSink({required this.after});

  final int after;
  var _seen = 0;

  @override
  Future<void> rowChanged(RowChange change) async {
    if (change.table.name != 'report_answers') return;
    if (++_seen > after) throw StateError('The disk is full');
  }
}

/// S06-5 AC2 and AC9: `ReportService.readInputs`, on rows written through
/// the repositories.
void readInputsTests() {
  late PhotoData p;
  late ReportService service;
  late Property property;
  late String practiceKey;
  late Map<String, String> ids;

  Future<LogEntry> addEntry(
    DateTime start, {
    String? key,
    LoggedFix? fix,
    String? notes,
  }) => p.data.entries.addLogged(
    EntryFields(
      propertyId: property.id,
      activity: Activity.habitatControl,
      startDate: start,
      endDate: start,
      practiceKey: key,
      amount: key == null ? null : 12.5,
      unit: key == null ? null : PracticeUnit.acres,
      description: key == null ? 'Cleared a trail' : null,
      hours: 3,
      costCents: 12345,
      performedBy: 'Pat',
      notes: notes,
    ),
    fix,
  );

  Future<void> fileState(String fileId, String kind, {bool has = true}) =>
      p.db.customStatement(
        'INSERT INTO file_states (id, created_at, created_by, updated_at, '
        'updated_by, file_id, kind, has_original) VALUES (?, ?, ?, ?, ?, ?, '
        '?, ?)',
        [
          newId(),
          reportRowTime,
          reportRowUser,
          reportRowTime,
          reportRowUser,
          fileId,
          kind,
          has ? 1 : 0,
        ],
      );

  Future<String> entryDocument(String entryId, String name) async {
    final row = await p.data.writer.insert(
      p.db.documents,
      DocumentsCompanion(
        propertyId: Value(property.id),
        logEntryId: Value(entryId),
        kind: const Value(DocumentKind.receipt),
        fileName: Value(name),
        localPath: Value('documents/$name'),
      ),
      p.data.stamps.stamp,
    );
    return row.id;
  }

  setUp(() async {
    p = PhotoData();
    p.data.stamps.now = localMoment(2026, 9, 15);
    service = ReportService(
      db: p.db,
      answers: ReportAnswerRepository(
        p.db,
        clock: p.data.stamps.clock,
        currentUserId: p.data.stamps.currentUserId,
      ),
    );
    property = await p.data.propertyService.save(
      fields: const PropertyFields(
        name: 'Home Ranch',
        county: 'Llano County',
        countyFips: '48299',
        additionalCounties: ['48053', '48999'],
        totalAcres: 640.5,
      ),
      owners: const [
        OwnerFields(
          name: 'Pat Smith',
          mailingStreet: '1 Main St',
          mailingCity: 'Llano',
          mailingState: 'TX',
          mailingZip: '78643',
          phone: '325-555-0100',
        ),
        OwnerFields(name: 'Lee Smith'),
      ],
      accounts: const [
        AccountFields(number: 'R-0001', countyFips: '48299'),
        AccountFields(number: 'R-0002'),
      ],
    );
    await p.data.activePlan(property.id, startYear: 2025);
    practiceKey = (await p.data.plans.getSavedPractices(property.id))
        .single
        .practiceKey;
    // Today's boundary is outline 5, from Jun 1, 2026; until then it was
    // outline 1 (D37), as the boundary's rows keep it.
    await p.data.writer.update(
      p.db.properties,
      property.id,
      PropertiesCompanion(boundary: Value(toGeoJson(outline(5)))),
      p.data.stamps.stamp,
    );
    for (final (id, from, shape) in [
      ('boundary-1', null, outline(1)),
      ('boundary-2', '2026-06-01', outline(5)),
    ]) {
      await p.db.customStatement(
        'INSERT INTO property_boundaries (id, created_at, created_by, '
        'updated_at, updated_by, property_id, effective_from, boundary) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          id,
          reportRowTime,
          reportRowUser,
          reportRowTime,
          reportRowUser,
          property.id,
          from,
          toGeoJson(shape),
        ],
      );
    }

    final e1 = await addEntry(
      DateTime.utc(2026, 3, 3),
      key: practiceKey,
      fix: LoggedFix.tryCreate(30.015, -97.995, 10),
      notes: 'Grubbed mesquite',
    );
    final e2 = await addEntry(DateTime.utc(2026, 8, 2));
    final lastYear = await addEntry(DateTime.utc(2025, 6, 1), key: practiceKey);
    final deleted = await addEntry(DateTime.utc(2026, 4, 1));
    await p.data.entries.softDelete(deleted.id);
    // Saved just after midnight on Jan 1, 2027, local time: late. In
    // Sydney that moment is still Dec 31, 2026 in UTC (observation 85).
    p.data.stamps.now = localMoment(2027, 1, 1, 0, 30);
    final late = await addEntry(DateTime.utc(2026, 12, 30));
    p.data.stamps.now = localMoment(2026, 9, 15);

    final f1 = await p.feature(property.id);
    final f2 = await p.feature(property.id, 'Old feeder');
    await p.features.softDelete(f2);
    await EntryFeatureRepository(
      p.db,
      clock: p.data.stamps.clock,
      currentUserId: p.data.stamps.currentUserId,
    ).setFeatures(e1.id, [f1, f2]);

    final entryPhotos = await p.photos.addAll([
      prepared(property.id, takenAt: DateTime.utc(2026, 3, 3, 14)),
      prepared(property.id),
    ], entryId: e1.id);
    const featurePhotoId = 'b0b0b0b0-0000-4000-8000-000000000001';
    final featurePhoto = (await p.photos.addAll(
      [
        // Taken just after midnight: its local date is read here (D2).
        prepared(
          property.id,
          id: featurePhotoId,
          origin: PhotoOrigin.gallery,
          takenAt: localMoment(2026, 5, 6, 0, 30),
          takenAtSource: PhotoValueSource.exif,
        ),
      ],
      featureId: f1,
      includeInReport: {featurePhotoId: true},
    )).single;
    final lastYearPhoto = (await p.photos.addAll([
      prepared(property.id),
    ], entryId: lastYear.id)).single;
    final deletedPhoto = (await p.photos.addAll([
      prepared(property.id),
    ], entryId: e2.id)).single;
    await p.photos.softDelete([deletedPhoto.id]);
    // The second entry photo isn't on this phone.
    await p.db.customStatement('DELETE FROM file_states WHERE file_id = ?', [
      entryPhotos[1].id,
    ]);

    final receipt = await entryDocument(e1.id, 'receipt.jpg');
    await fileState(receipt, 'document');
    final notOnPhone = await entryDocument(e2.id, 'invoice.pdf');
    await fileState(notOnPhone, 'document', has: false);
    await entryDocument(lastYear.id, 'old.pdf');
    final own = await p.data.documents.add(
      propertyId: property.id,
      kind: DocumentKind.letter,
      fileName: 'letter.pdf',
      localPath: 'documents/letter.pdf',
    );
    await p.data.documents.add(
      propertyId: property.id,
      kind: DocumentKind.planSource,
      fileName: 'plan.pdf',
      localPath: 'plans/plan.pdf',
    );
    final gone = await p.data.documents.add(
      propertyId: property.id,
      kind: DocumentKind.other,
      fileName: 'gone.pdf',
      localPath: 'documents/gone.pdf',
    );
    await p.data.documents.softDelete(gone.id);

    await p.data.completions.markDone(property.id, practiceKey, 2026);
    final other = await p.data.property('Other Ranch');
    for (final (propertyId, year, key, value) in [
      (property.id, 2026, 'pwd888.part3.member', 'yes'),
      (property.id, 2026, 'package.document.${own.id}', 'yes'),
      (property.id, 2025, 'pwd888.part3.member', 'no'),
      (other.id, 2026, 'pwd888.part3.member', 'no'),
    ]) {
      await insertAnswerRow(
        p.db,
        id: reportAnswerId(propertyId, year, key),
        propertyId: propertyId,
        year: year,
        fieldKey: key,
        value: value,
      );
    }
    ids = {
      'e1': e1.id,
      'e2': e2.id,
      'late': late.id,
      'lastYear': lastYear.id,
      'f1': f1,
      'f2': f2,
      'photo1': entryPhotos[0].id,
      'photo2': entryPhotos[1].id,
      'featurePhoto': featurePhoto.id,
      'lastYearPhoto': lastYearPhoto.id,
      'receipt': receipt,
      'notOnPhone': notOnPhone,
      'own': own.id,
    };
  });
  tearDown(() => p.close());

  Future<ReportInputs> read([int year = 2026]) async =>
      (await service.readInputs(
        property.id,
        year,
        form: form,
        catalog: diskCatalog(),
        counties: diskCountyDirectory(),
      ))!;

  group('S06-5 AC2: ReportService.readInputs', () {
    test('S06-5 AC2: it reads the property, its live owners and accounts and '
        "its counties' names", () async {
      final inputs = await read();
      expect(inputs.year, 2026);
      expect(inputs.property.id, property.id);
      expect(inputs.property.name, 'Home Ranch');
      expect(inputs.property.county, 'Llano County');
      expect(inputs.property.additionalCounties, [
        'Burnet County',
        'County 48999',
      ]);
      expect(inputs.property.totalAcres, 640.5);
      expect(
        [
          for (final o in inputs.owners)
            [o.name, o.street, o.city, o.state, o.zip, o.phone],
        ],
        [
          ['Pat Smith', '1 Main St', 'Llano', 'TX', '78643', '325-555-0100'],
          ['Lee Smith', null, null, null, null, null],
        ],
      );
      expect(
        [
          for (final a in inputs.accounts) [a.number, a.countyName],
        ],
        [
          ['R-0001', 'Llano County'],
          ['R-0002', null],
        ],
      );
    });

    test(
      'S06-5 AC2: it reads the saved plan versions and practices, the '
      "year's live entries with their features, and the done marks",
      () async {
        final inputs = await read();
        expect(inputs.plans.versions, hasLength(1));
        expect(
          inputs.plans
              .practicesOf(inputs.plans.versions.single.id)
              .single
              .practiceKey,
          practiceKey,
        );
        final entries = {for (final e in inputs.entries) e.id: e};
        expect(entries.keys.toSet(), {ids['e1'], ids['e2'], ids['late']});
        final e1 = entries[ids['e1']]!;
        expect(e1.featureIds, unorderedEquals([ids['f1'], ids['f2']]));
        expect(e1.info.practiceKey, practiceKey);
        expect(e1.info.amount, 12.5);
        expect(
          [e1.hours, e1.costCents, e1.performedBy, e1.notes],
          [3, 12345, 'Pat', 'Grubbed mesquite'],
        );
        expect(
          [e1.loggedLatitude, e1.loggedLongitude, e1.loggedAccuracyM],
          [30.015, -97.995, 10],
        );
        expect(e1.loggedOn, localDate(e1.createdAt));
        expect(
          [
            for (final c in inputs.completions) [c.practiceKey, c.year],
          ],
          [
            [practiceKey, 2026],
          ],
        );
      },
    );

    test("S06-5 AC2: an entry's date logged is read in the phone's zone, so "
        'one saved just after midnight on Jan 1 is late', () async {
      final inputs = await read();
      final late = inputs.entries.singleWhere((e) => e.id == ids['late']);
      expect(late.loggedOn, DateTime.utc(2027));
      final report = buildYearReport(
        inputs,
        year: 2026,
        today: DateTime.utc(2027, 1, 2),
      );
      final work = report.workEntries.singleWhere(
        (e) => e.entry.id == ids['late'],
      );
      expect(work.isLate, isTrue);
      expect(work.exported.isLate, isTrue);
    });

    test("S06-5 AC2: it reads the year's features and boundary (D37): every "
        'feature with its placements, deleted ones marked, the stored '
        'boundary and its rows', () async {
      final inputs = await read();
      expect(
        {for (final f in inputs.features) f.info.id: f.deleted},
        {ids['f1']: false, ids['f2']: true},
      );
      expect(inputs.features.first.info.geometry, isNotNull);
      expect(inputs.boundary.area, outline(5));
      expect(
        [for (final row in inputs.boundaryRows) row.geometry],
        [outline(1), outline(5)],
      );
      final report = buildYearReport(
        inputs,
        year: 2026,
        today: DateTime.utc(2026, 9, 15),
      );
      final e1 = report.workEntries.singleWhere((e) => e.entry.id == ids['e1']);
      expect(e1.loggedSite, LoggedSiteStatus.onSite);
      expect(e1.featureNames, unorderedEquals(['Feeder 4', 'Old feeder']));
      expect([for (final f in report.mapFeatures) f.id], [ids['f1']]);
    });

    test("S06-5 AC2: it reads the year's entries' and the features' live "
        "photos, with this phone's file state as a flag", () async {
      final inputs = await read();
      final photos = {for (final x in inputs.photos) x.id: x};
      expect(photos.keys.toSet(), {
        ids['photo1'],
        ids['photo2'],
        ids['featurePhoto'],
      });
      expect(photos[ids['photo1']]!.isOnPhone, isTrue);
      expect(photos[ids['photo2']]!.isOnPhone, isFalse);
      expect(photos[ids['photo1']]!.entryId, ids['e1']);
      expect(photos[ids['photo1']]!.origin, PhotoOrigin.camera);
      final featurePhoto = photos[ids['featurePhoto']]!;
      expect(featurePhoto.featureId, ids['f1']);
      expect(featurePhoto.origin, PhotoOrigin.gallery);
      expect(featurePhoto.takenOn, DateTime.utc(2026, 5, 6));
      expect(featurePhoto.takenOn, localDate(featurePhoto.takenAt!));
      expect(featurePhoto.includeInReport, isTrue);
    });

    test("S06-5 AC2: it reads the year's entries' live documents and the "
        "property's own, leaving out plan files", () async {
      final inputs = await read();
      expect(
        {
          for (final d in inputs.documents) d.id: [d.entryId, d.isOnPhone],
        },
        {
          ids['receipt']: [ids['e1'], true],
          ids['notOnPhone']: [ids['e2'], false],
          ids['own']: [null, false],
        },
      );
    });

    test('S12-4: it says whether the property has plan files; a deleted one '
        "doesn't count", () async {
      expect((await read()).hasPlanFiles, isTrue);
      final file = (await p.db.select(p.db.documents).get()).singleWhere(
        (d) => d.kind == DocumentKind.planSource,
      );
      await (p.db.update(p.db.documents)..where((d) => d.id.equals(file.id)))
          .write(DocumentsCompanion(deletedAt: Value(DateTime.utc(2026, 3))));
      expect((await read()).hasPlanFiles, isFalse);
    });

    test("S06-5 AC2: it reads the year's live answers, the form and the "
        'catalog', () async {
      final inputs = await read();
      expect(
        {for (final a in inputs.answers) a.fieldKey: a.value},
        {'pwd888.part3.member': 'yes', 'package.document.${ids['own']}': 'yes'},
      );
      expect(identical(inputs.form, form), isTrue);
      expect(inputs.catalogNames['brush_management'], isNotNull);
      final report = buildYearReport(
        inputs,
        year: 2026,
        today: DateTime.utc(2026, 9, 15),
      );
      expect(
        [for (final d in report.documents) d.document.id],
        [ids['receipt'], ids['notOnPhone'], ids['own']],
      );
    });

    test('S06-5 AC2: with no such property, or a deleted one, it gives '
        'null', () async {
      expect(
        await service.readInputs('no-such-property', 2026, form: form),
        isNull,
      );
      await p.data.writer.softDelete(
        p.db.properties,
        property.id,
        p.data.stamps.stamp,
      );
      expect(await service.readInputs(property.id, 2026, form: form), isNull);
    });

    test('S06-5 AC2: it reads in one transaction: writes that land while it '
        'reads are seen all or not at all', () async {
      final reading = service.readInputs(property.id, 2026, form: form);
      final writing = () async {
        // The first table it reads, then the last.
        await p.data.writer.update(
          p.db.properties,
          property.id,
          const PropertiesCompanion(name: Value('Renamed Ranch')),
          p.data.stamps.stamp,
        );
        await insertAnswerRow(
          p.db,
          id: 'late-answer',
          propertyId: property.id,
          fieldKey: 'pwd888.part3.association_name',
          value: 'Written meanwhile',
        );
      }();
      final inputs = (await reading)!;
      await writing;
      final renamed = inputs.property.name == 'Renamed Ranch';
      final answered = inputs.answers.any(
        (a) => a.value == 'Written meanwhile',
      );
      expect(renamed, answered);
    });

    test('S06-5 AC2: without a county directory, a county reads by its code, '
        'and without a catalog there are no names', () async {
      final inputs = (await service.readInputs(property.id, 2026, form: form))!;
      expect(inputs.property.additionalCounties, [
        'County 48053',
        'County 48999',
      ]);
      expect(inputs.accounts.first.countyName, 'County 48299');
      expect(inputs.catalogNames, isEmpty);
    });
  });

  group('S06-5 AC9: a past year', () {
    test("S06-5 AC9: a past year's inputs are that year's entries and "
        "answers, with today's owner and tract details", () async {
      final inputs = await read(2025);
      expect([for (final e in inputs.entries) e.id], [ids['lastYear']]);
      expect(
        {for (final a in inputs.answers) a.fieldKey: a.value},
        {'pwd888.part3.member': 'no'},
      );
      expect(
        [for (final o in inputs.owners) o.name],
        ['Pat Smith', 'Lee Smith'],
      );
      expect(inputs.property.name, 'Home Ranch');
      expect(
        {for (final x in inputs.photos) x.id},
        {ids['lastYearPhoto'], ids['featurePhoto']},
      );
      final report = buildYearReport(
        inputs,
        year: 2025,
        today: DateTime.utc(2026, 9, 15),
      );
      expect(report.cover.owners, ['Pat Smith', 'Lee Smith']);
      expect(report.plan, isNotNull);
      expect(report.cover.planVersion, inputs.plans.versions.single);
      // The feature photo was taken in 2026: not in 2025's appendix.
      expect([for (final x in report.photos) x.id], [ids['lastYearPhoto']]);
    });
  });

  group('S06-25 AC3: a document\'s stored size, read tolerantly', () {
    Future<void> storeSize(String id, Object? stored) => p.db.customStatement(
      'UPDATE documents SET size_bytes = ? WHERE id = ?',
      [stored, id],
    );

    test('S06-25 AC3: readInputs passes on a whole number of bytes of zero or '
        'more as stored', () async {
      await storeSize(ids['notOnPhone']!, 14000000);
      await storeSize(ids['own']!, 0);
      final inputs = await read();
      expect(
        {for (final d in inputs.documents) d.id: d.sizeBytes},
        {ids['receipt']: null, ids['notOnPhone']: 14000000, ids['own']: 0},
      );
    });

    test('S06-25 AC3: a stored size that isn\'t a whole number of bytes of '
        'zero or more reads as null, and the read goes on', () async {
      for (final stored in <Object?>[
        null,
        -1,
        1.5,
        -2.0,
        'abc',
        '',
        Uint8List.fromList([1, 2]),
      ]) {
        await storeSize(ids['notOnPhone']!, stored);
        final inputs = await read();
        expect(
          {for (final d in inputs.documents) d.id: d.sizeBytes},
          {ids['receipt']: null, ids['notOnPhone']: null, ids['own']: null},
          reason: 'stored $stored',
        );
        // The rest of the document is read as before.
        final document = inputs.documents.firstWhere(
          (d) => d.id == ids['notOnPhone'],
        );
        expect(document.fileName, 'invoice.pdf');
        expect(document.entryId, ids['e2']);
        expect(document.kind, DocumentKind.receipt);
        expect(document.isOnPhone, isFalse);
      }
    });

    test('S06-25 AC3: text or a fraction SQLite stores as a whole number '
        '(INTEGER affinity) reads as that number', () async {
      for (final stored in <Object>['8000000', 8000000.0]) {
        await storeSize(ids['notOnPhone']!, stored);
        final inputs = await read();
        expect(
          inputs.documents
              .firstWhere((d) => d.id == ids['notOnPhone'])
              .sizeBytes,
          8000000,
          reason: 'stored $stored',
        );
      }
    });
  });

  // QA Sprint 6 round 11 (2026-12-11): what SQLite really holds when text,
  // fractions, signs, exponents and out-of-range numbers are written to
  // documents.size_bytes (INTEGER affinity converts what it can), and that
  // every other field of every document reads as with no size at all.
  group('QA S06-25 AC3 (round 11): stored sizes as SQLite keeps them', () {
    List<Object?> fields(ReportDocument d) => [
      d.id,
      d.entryId,
      d.kind,
      d.fileName,
      d.mimeType,
      d.addedOn,
      d.isOnPhone,
    ];

    test('QA S06-25 AC3 (round 11): text SQLite turns into a whole number '
        'reads as it; text it keeps, a fraction, a negative, NaN, infinity '
        'and a number past 2^63 read as null; the documents, their order '
        'and their other fields are as with no size', () async {
      final baseline = (await read()).documents;
      expect(baseline.map((d) => d.sizeBytes), everyElement(isNull));
      final cases = <(Object?, int?)>[
        (' 8000000 ', 8000000),
        ('+8000000', 8000000),
        ('8e6', 8000000),
        ('8000000.0', 8000000),
        (-0.0, 0),
        (1e16, 10000000000000000),
        (9007199254740993, 9007199254740993),
        ('-8000000', null),
        ('8000000.5', null),
        ('1e20', null),
        (9.3e18, null),
        ('0x10', null),
        ('12abc', null),
        (' ', null),
        ('８０００', null),
        ('x' * 10000, null),
        (double.nan, null),
        (double.infinity, null),
        (double.negativeInfinity, null),
      ];
      for (final (stored, expected) in cases) {
        // Every document of the year at once, so no row escapes the read.
        await p.db.customStatement('UPDATE documents SET size_bytes = ?', [
          stored,
        ]);
        final documents = (await read()).documents;
        expect(
          [for (final d in documents) d.sizeBytes],
          [for (final _ in baseline) expected],
          reason: 'stored $stored',
        );
        expect(
          [for (final d in documents) fields(d)],
          [for (final d in baseline) fields(d)],
          reason: 'stored $stored',
        );
      }
    });
  });
}
