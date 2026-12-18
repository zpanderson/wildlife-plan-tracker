// S07-4: saving a census record (AC1 to AC5, AC11): CensusService over
// the entry write, the detail rows, the links, the lines and the photos.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';
import 'data_test_helpers.dart';
import 'photo_test_helpers.dart' show prepared;

void main() {
  late CensusData c;
  late String propertyId;

  setUp(() async {
    c = CensusData();
    propertyId = await c.property();
  });
  tearDown(() => c.close());

  const censusTables = [
    'log_entries',
    'census_surveys',
    'census_counts',
    'harvest_records',
    'entry_features',
    'photos',
    'documents',
  ];

  Future<Map<String, int>> counts() async => {
    for (final table in censusTables) table: await c.rawCount(table),
  };

  Future<void> expectNothingWritten(Map<String, int> before) async =>
      expect(await counts(), before);

  group('S07-4 AC1: add writes everything in one transaction', () {
    test('S07-4 AC1: the entry (census, logged), the survey with its derived id and the entry\'s property, the links, a UUID v4 line per count above zero, the photos and documents', () async {
      final route = await c.route(propertyId);
      final photo = prepared(propertyId);
      final document = receipt(propertyId);
      final fix = LoggedFix.tryCreate(30.5, -98.25, 12);
      final saved = await c.census.add(
        c.countEntry(propertyId),
        spotlight,
        featureIds: [route],
        counts: {bucks: 3, does: 5, hogs: 0},
        photoChanges: PhotoChanges(added: [photo]),
        documentChanges: DocumentChanges(added: [document]),
        loggedPosition: fix,
      );
      final entry = await c.entryRow(saved.entry.id);
      expect(entry.activity, Activity.census);
      expect(entry.loggedLatitude, 30.5);
      expect(entry.loggedLongitude, -98.25);
      expect(entry.loggedAccuracyM, 12);
      expect(entry.createdAt, stampTimeOf(c));
      expect(saved.detailId, censusSurveyId(entry.id));
      final survey = await c.surveyRow(saved.detailId);
      expect(survey.propertyId, entry.propertyId);
      expect(survey.logEntryId, entry.id);
      expect(survey.method, CensusMethods.spotlight);
      expect(survey.startMinute, 21 * 60 + 10);
      expect(survey.temperatureF, 78);
      final lines = await c.allLines(saved.detailId);
      expect(
        [for (final l in lines) (l.speciesKey, l.classKey, l.count)],
        [
          ('white_tailed_deer', 'adultMale', 3),
          ('white_tailed_deer', 'adultFemale', 5),
        ],
      );
      for (final line in lines) {
        expect(line.id, isUuidV4);
        expect(line.propertyId, propertyId);
      }
      expect(await c.links.featureIdsFor(entry.id), [route]);
      expect(await c.rawCount('photos', "log_entry_id = '${entry.id}'"), 1);
      expect(await c.rawCount('documents', "log_entry_id = '${entry.id}'"), 1);
    });

    test('S07-4 AC1: a harvest record is written with the id derived from the entry\'s and its property', () async {
      final saved = await c.census.add(c.countEntry(propertyId), buck);
      expect(saved.detailId, harvestRecordId(saved.entry.id));
      final record = await c.entryService.harvests.getRecord(saved.detailId);
      expect(record!.propertyId, propertyId);
      expect(record.logEntryId, saved.entry.id);
      expect(record.speciesKey, 'white_tailed_deer');
      expect(record.measurements.numbers, {
        HarvestMeasureKeys.pointsLeft: 5,
        HarvestMeasureKeys.insideSpreadIn: 16.25,
      });
    });

    test('S07-4 AC1: a refused value anywhere (a count, the survey, the entry\'s date, its activity) writes nothing, with WriteRefused invalid', () async {
      final before = await counts();
      final route = await c.route(propertyId);
      final beforeAll = await counts();
      expect(beforeAll, before);
      Future<CensusRecord> add({
        EntryFields? entry,
        CensusDetailFields detail = spotlight,
        Map<CountKey, int> lines = const {},
      }) => c.census.add(
        entry ?? c.countEntry(propertyId),
        detail,
        featureIds: [route],
        counts: lines,
        photoChanges: PhotoChanges(added: [prepared(propertyId)]),
      );
      await expectLater(
        add(lines: {bucks: 3, does: 10000}),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        add(detail: const SurveyFields(method: 'spotlight', temperatureF: 141)),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        add(entry: c.countEntry(propertyId, date: DateTime.utc(2026, 9, 2))),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        add(
          entry: c.countEntry(propertyId, activity: Activity.supplementalFood),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectNothingWritten(beforeAll);
    });

    test('S07-4 AC1: a write that throws after the entry is stored (a photo of another property, a feature of another) rolls everything back', () async {
      final other = await c.property('Other Ranch');
      final elsewhere = await c.route(other);
      final before = await counts();
      await expectLater(
        c.census.add(
          c.countEntry(propertyId),
          spotlight,
          counts: {bucks: 2},
          photoChanges: PhotoChanges(added: [prepared(other)]),
        ),
        throwsArgumentError,
      );
      await expectLater(
        c.census.add(
          c.countEntry(propertyId),
          spotlight,
          featureIds: [elsewhere],
          counts: {bucks: 2},
        ),
        throwsArgumentError,
      );
      await expectNothingWritten(before);
    });
  });

  group('S07-4 AC2: adding a detail row to a saved plain entry', () {
    Future<LogEntry> plainEntry({Activity activity = Activity.census}) =>
        c.data.entries.add(c.countEntry(propertyId, activity: activity));

    test('S07-4 AC2: the survey gets the id derived from the entry\'s, its counts are written, and no entry field changes', () async {
      final entry = await plainEntry();
      final historyBefore = await c.history('log_entries', entry.id);
      c.tick();
      final id = await c.census.addDetail(
        entry.id,
        spotlight,
        counts: {bucks: 4},
      );
      expect(id, censusSurveyId(entry.id));
      expect((await c.surveyRow(id)).propertyId, propertyId);
      expect([for (final l in await c.allLines(id)) l.count], [4]);
      final after = await c.entryRow(entry.id);
      expect(after, entry);
      expect(await c.history('log_entries', entry.id), historyBefore);
    });

    test(
      'S07-4 AC2: a harvest record gets the id derived from the entry\'s',
      () async {
        final entry = await plainEntry();
        final id = await c.census.addDetail(entry.id, buck);
        expect(id, harvestRecordId(entry.id));
        expect(await c.entryRow(entry.id), entry);
      },
    );

    test('S07-4 AC2: a second detail row of the other kind, or a survey of another method, is refused (invalid), writing nothing', () async {
      final surveyed = await plainEntry();
      await c.census.addDetail(surveyed.id, spotlight);
      final harvested = await plainEntry();
      await c.census.addDetail(harvested.id, buck);
      final before = await counts();
      await expectLater(
        c.census.addDetail(surveyed.id, buck),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.addDetail(harvested.id, spotlight, counts: {bucks: 1}),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.addDetail(
          surveyed.id,
          const SurveyFields(method: CensusMethods.incidental),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectNothingWritten(before);
    });

    test('S07-4 AC2: an entry whose activity isn\'t census is refused (invalid); a deleted entry is gone', () async {
      final feeding = await plainEntry(activity: Activity.supplementalFood);
      final deleted = await plainEntry();
      await c.entryService.softDelete(deleted.id);
      final before = await counts();
      await expectLater(
        c.census.addDetail(feeding.id, spotlight),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.addDetail(deleted.id, buck),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectNothingWritten(before);
    });

    test('S07-4 AC2: a detail row whose derived id exists (another phone\'s) is read and updated, never doubled, keeping what this add doesn\'t set', () async {
      final entry = await plainEntry();
      final id = censusSurveyId(entry.id);
      await c.data.writer.insert(
        c.db.censusSurveys,
        CensusSurveysCompanion(
          id: Value(id),
          propertyId: Value(propertyId),
          logEntryId: Value(entry.id),
          method: const Value(CensusMethods.spotlight),
          temperatureF: const Value(70),
        ),
        (at: stampTime(c.stamps.now), by: 'phone-2'),
      );
      c.tick();
      final added = await c.census.addDetail(
        entry.id,
        const SurveyFields(method: CensusMethods.spotlight, windMph: 5),
        counts: {does: 2},
      );
      expect(added, id);
      expect(await c.rawCount('census_surveys'), 1);
      final row = await c.surveyRow(id);
      expect(row.temperatureF, 70);
      expect(row.windMph, 5);
      expect([for (final l in await c.allLines(id)) l.count], [2]);

      final harvested = await plainEntry();
      final hid = harvestRecordId(harvested.id);
      await c.data.writer.insert(
        c.db.harvestRecords,
        HarvestRecordsCompanion(
          id: Value(hid),
          propertyId: Value(propertyId),
          logEntryId: Value(harvested.id),
          speciesKey: const Value('white_tailed_deer'),
          weightLb: const Value(150.0),
          measurements: const Value('{"points_right":4,"beard_in":9.5}'),
        ),
        (at: stampTime(c.stamps.now), by: 'phone-2'),
      );
      await c.census.addDetail(
        harvested.id,
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          measurements: {HarvestMeasureKeys.pointsLeft: 5},
        ),
      );
      expect(await c.rawCount('harvest_records'), 1);
      final record = (await c.entryService.harvests.getRecord(hid))!;
      expect(record.weightLb, 150);
      expect(record.measurements.stored, {
        'points_right': 4,
        'beard_in': 9.5,
        'points_left': 5,
      });
    });
  });

  group('S07-4 AC3: an update writes only what the form changed (D41)', () {
    late CensusRecord saved;
    late String route;
    late String feeder;
    late CensusFormValues opened;

    setUp(() async {
      route = await c.route(propertyId);
      feeder = await c.feeder(propertyId);
      saved = await c.census.add(
        c.countEntry(propertyId, amount: 1),
        spotlight,
        featureIds: [route, feeder],
        counts: {bucks: 3, does: 5},
      );
      opened = CensusFormValues(
        entry: c.countEntry(propertyId, amount: 1),
        detail: spotlight,
        featureIds: {route},
        counts: {bucks: 3, does: 5},
      );
      c.tick();
    });

    test(
      'S07-4 AC3: a Save of the entry\'s fields alone writes no census row',
      () async {
        final survey = await c.surveyRow(saved.detailId);
        final lines = await c.allLines(saved.detailId);
        final result = await c.census.update(
          saved.entry.id,
          opened: opened,
          now: CensusFormValues(
            entry: c.countEntry(propertyId, amount: 1, notes: 'Clear night'),
            detail: spotlight,
            featureIds: {route},
            counts: {bucks: 3, does: 5},
          ),
        );
        expect(result.changed, isTrue);
        expect(result.entry.notes, 'Clear night');
        expect(await c.surveyRow(saved.detailId), survey);
        expect(await c.allLines(saved.detailId), lines);
        expect(await c.history('census_surveys', saved.detailId), isEmpty);
      },
    );

    test(
      'S07-4 AC3: a Save of the counts alone writes no entry field',
      () async {
        final entry = await c.entryRow(saved.entry.id);
        final result = await c.census.update(
          saved.entry.id,
          opened: opened,
          now: CensusFormValues(
            entry: c.countEntry(propertyId, amount: 1),
            detail: spotlight,
            featureIds: {route},
            counts: {bucks: 4, does: 5},
          ),
        );
        expect(result.changed, isTrue);
        expect(await c.entryRow(saved.entry.id), entry);
        expect(await c.history('log_entries', saved.entry.id), isEmpty);
        final lines = await c.allLines(saved.detailId);
        expect(
          [for (final l in lines) (l.classKey, l.count)],
          [('adultMale', 3), ('adultFemale', 5), ('adultMale', 1)],
        );
      },
    );

    test('S07-4 AC3: a field another writer changed meanwhile survives a Save of another field, on the entry and on the survey', () async {
      // Another writer: the entry's notes and the survey's temperature.
      await c.data.entries.update(
        saved.entry.id,
        c.countEntry(propertyId, amount: 1, notes: 'From phone 2'),
      );
      await c.entryService.surveys.update(
        saved.detailId,
        opened: spotlight,
        now: const SurveyFields(
          method: CensusMethods.spotlight,
          startMinute: 21 * 60 + 10,
          temperatureF: 74,
          windMph: 6,
          windDirection: 'S',
          cloudCoverPct: 20,
        ),
      );
      c.tick();
      await c.census.update(
        saved.entry.id,
        opened: opened,
        now: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1, performedBy: 'Ana, Bo'),
          detail: const SurveyFields(
            method: CensusMethods.spotlight,
            startMinute: 21 * 60 + 10,
            temperatureF: 78,
            windMph: 9,
            windDirection: 'S',
            cloudCoverPct: 20,
          ),
          featureIds: {route},
          counts: {bucks: 3, does: 5},
        ),
      );
      final entry = await c.entryRow(saved.entry.id);
      expect(entry.notes, 'From phone 2');
      expect(entry.performedBy, 'Ana, Bo');
      final survey = await c.surveyRow(saved.detailId);
      expect(survey.temperatureF, 74);
      expect(survey.windMph, 9);
    });

    test('S07-4 AC3: the route is saved as the links added and removed; the entry\'s other features stay linked', () async {
      final other = await c.route(propertyId, 'South Loop');
      await c.census.update(
        saved.entry.id,
        opened: opened,
        now: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1),
          detail: spotlight,
          featureIds: {other},
          counts: {bucks: 3, does: 5},
        ),
      );
      expect((await c.links.featureIdsFor(saved.entry.id)).toSet(), {
        feeder,
        other,
      });
    });

    test(
      'S07-4 AC3: a Save that changes nothing writes nothing and says so',
      () async {
        final before = await counts();
        final entry = await c.entryRow(saved.entry.id);
        final result = await c.census.update(
          saved.entry.id,
          opened: opened,
          now: opened,
        );
        expect(result.changed, isFalse);
        expect(await c.entryRow(saved.entry.id), entry);
        expect(await counts(), before);
      },
    );

    test('S07-4 AC3: a deleted entry is gone and a changed value out of shape is invalid, writing nothing', () async {
      final before = await counts();
      await expectLater(
        c.census.update(
          saved.entry.id,
          opened: opened,
          now: CensusFormValues(
            entry: c.countEntry(propertyId, amount: 1, notes: 'x' * 2001),
            detail: spotlight,
            featureIds: {route},
            counts: {bucks: 9, does: 5},
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.update(
          saved.entry.id,
          opened: opened,
          now: CensusFormValues(
            entry: c.countEntry(propertyId, amount: 1, notes: 'Saved'),
            detail: const SurveyFields(method: 'spotlight', windMph: 201),
            counts: {bucks: 3, does: 5},
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectNothingWritten(before);
      await c.entryService.softDelete(saved.entry.id);
      await expectLater(
        c.census.update(
          saved.entry.id,
          opened: opened,
          now: CensusFormValues(
            entry: c.countEntry(propertyId, amount: 1),
            counts: {bucks: 4},
          ),
        ),
        throwsRefused(WriteRefusalReason.gone),
      );
    });
  });

  group(
    'S07-4 AC4: a counts table Save while another phone\'s lines arrive',
    () {
      test(
        'S07-4 AC4: the other phone\'s lines are kept and add to the total',
        () async {
          final saved = await c.census.add(
            c.countEntry(propertyId),
            spotlight,
            counts: {bucks: 10},
          );
          final opened = CensusFormValues(
            entry: c.countEntry(propertyId),
            detail: spotlight,
            counts: {bucks: 10},
          );
          c.tick();
          final theirs = await c.otherPhonesLine(saved.detailId, bucks, 3);
          c.tick();
          await c.census.update(
            saved.entry.id,
            opened: opened,
            now: CensusFormValues(
              entry: c.countEntry(propertyId),
              detail: spotlight,
              counts: {bucks: 12},
            ),
          );
          final lines = await c.allLines(saved.detailId);
          expect(lines.firstWhere((l) => l.id == theirs.id).deletedAt, isNull);
          expect(lines.firstWhere((l) => l.id == theirs.id).count, 3);
          expect(_live(lines), 15);
        },
      );

      test('S07-4 AC4: a fall is the form\'s difference against the lines as stored, never below zero', () async {
        final saved = await c.census.add(
          c.countEntry(propertyId),
          spotlight,
          counts: {bucks: 10},
        );
        final opened = CensusFormValues(
          entry: c.countEntry(propertyId),
          detail: spotlight,
          counts: {bucks: 10},
        );
        c.tick();
        await c.otherPhonesLine(saved.detailId, bucks, 3);
        c.tick();
        Future<void> save(int from, int to) => c.census.update(
          saved.entry.id,
          opened: CensusFormValues(
            entry: opened.entry,
            detail: spotlight,
            counts: {bucks: from},
          ),
          now: CensusFormValues(
            entry: opened.entry,
            detail: spotlight,
            counts: {bucks: to},
          ),
        );
        await save(10, 4);
        expect(_live(await c.allLines(saved.detailId)), 7);
        await save(4, 0);
        expect(_live(await c.allLines(saved.detailId)), 3);
        await save(10, 0);
        expect(_live(await c.allLines(saved.detailId)), 0);
      });
    },
  );

  group('S07-4 AC5: the tally\'s writes', () {
    test('S07-4 AC5: start writes the entry and the survey with its start minute; addTap commits one line of 1 and returns its id; undoTap soft-deletes it', () async {
      final started = await c.census.start(c.countEntry(propertyId), spotlight);
      final survey = (await c.entryService.surveys.surveyFor(
        started.entry.id,
      ))!;
      expect(survey.id, started.detailId);
      expect(survey.startMinute, 21 * 60 + 10);
      expect(survey.endMinute, isNull);
      final lineId = await c.census.addTap(started.detailId, bucks);
      expect(lineId, isUuidV4);
      var lines = await c.allLines(started.detailId);
      expect(
        [for (final l in lines) (l.id, l.count, l.deletedAt)],
        [(lineId, 1, null)],
      );
      c.tick();
      await c.census.undoTap(lineId);
      lines = await c.allLines(started.detailId);
      expect(lines.single.deletedAt, stampTimeOf(c));
    });

    test('S07-4 AC5: setCount writes S07-3 AC11\'s differences', () async {
      final started = await c.census.start(c.countEntry(propertyId), spotlight);
      final id = started.detailId;
      await c.census.addTap(id, does);
      c.tick();
      await c.census.addTap(id, does);
      c.tick();
      await c.census.setCount(id, does, 7);
      var lines = await c.allLines(id);
      expect([for (final l in lines) l.count], [1, 1, 5]);
      c.tick();
      await c.census.setCount(id, does, 1);
      lines = await c.allLines(id);
      expect(
        [for (final l in lines) (l.count, l.deletedAt != null)],
        [(1, false), (1, true), (5, true)],
      );
      expect(_live(lines), 1);
    });

    test('S07-4 AC5: finish writes the end minute only', () async {
      final started = await c.census.start(c.countEntry(propertyId), spotlight);
      final before = await c.surveyRow(started.detailId);
      final entry = await c.entryRow(started.entry.id);
      c.tick();
      await c.census.finish(started.detailId, 50);
      final after = await c.surveyRow(started.detailId);
      expect(after.endMinute, 50);
      expect(
        after.copyWith(
          endMinute: const Value(null),
          updatedAt: before.updatedAt,
        ),
        before,
      );
      expect(await c.history('census_surveys', started.detailId), [
        'end_minute: null -> 50',
      ]);
      expect(await c.entryRow(started.entry.id), entry);
    });

    test('S07-4 AC5: each refused write (a deleted survey: gone; a count out of range: invalid) writes nothing', () async {
      final started = await c.census.start(c.countEntry(propertyId), spotlight);
      final id = started.detailId;
      final tap = await c.census.addTap(id, bucks);
      await c.census.setCount(id, does, 9999);
      var before = await counts();
      await expectLater(
        c.census.setCount(id, bucks, 10000),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.setCount(id, bucks, -1),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.addTap(id, does),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectLater(
        c.census.finish(id, 1440),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectNothingWritten(before);
      expect((await c.surveyRow(id)).endMinute, isNull);

      c.tick();
      await c.entryService.softDelete(started.entry.id);
      before = await counts();
      final survey = await c.surveyRow(id);
      await expectLater(
        c.census.addTap(id, bucks),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        c.census.undoTap(tap),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        c.census.setCount(id, bucks, 3),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectLater(
        c.census.finish(id, 50),
        throwsRefused(WriteRefusalReason.gone),
      );
      await expectNothingWritten(before);
      expect(await c.surveyRow(id), survey);
    });
  });

  group('S07-4 AC11: validations again, and the amount never rewritten', () {
    test('S07-4 AC11: no update of counts, route or harvest fields rewrites log_entries.amount (D57)', () async {
      final route = await c.route(propertyId);
      final count = await c.census.add(
        c.countEntry(propertyId, amount: 1),
        spotlight,
        counts: {bucks: 2},
      );
      final harvest = await c.census.add(
        c.countEntry(propertyId, amount: 1),
        buck,
      );
      // Another writer changes the amounts.
      for (final id in [count.entry.id, harvest.entry.id]) {
        await c.data.entries.update(id, c.countEntry(propertyId, amount: 2));
      }
      final entryHistory = {
        for (final id in [count.entry.id, harvest.entry.id])
          id: await c.history('log_entries', id),
      };
      c.tick();
      await c.census.update(
        count.entry.id,
        opened: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1),
          detail: spotlight,
          counts: {bucks: 2},
        ),
        now: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1),
          detail: const SurveyFields(
            method: CensusMethods.spotlight,
            startMinute: 21 * 60 + 10,
            temperatureF: 80,
            windMph: 6,
            windDirection: 'S',
            cloudCoverPct: 20,
          ),
          featureIds: {route},
          counts: {bucks: 5, hogs: 2},
        ),
      );
      await c.census.update(
        harvest.entry.id,
        opened: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1),
          detail: buck,
        ),
        now: CensusFormValues(
          entry: c.countEntry(propertyId, amount: 1),
          detail: const HarvestFields(
            speciesKey: 'white_tailed_deer',
            sex: HarvestSexes.male,
            ageYears: 4.5,
            weightLb: 150,
            measurements: {HarvestMeasureKeys.pointsLeft: 6},
          ),
        ),
      );
      for (final id in [count.entry.id, harvest.entry.id]) {
        expect((await c.entryRow(id)).amount, 2);
        expect(await c.history('log_entries', id), entryHistory[id]);
      }
    });

    test('S07-4 AC11: a stored value that breaks a rule never stops a Save of another field (only changed fields are checked)', () async {
      final saved = await c.census.add(c.countEntry(propertyId), spotlight);
      // Stored below the rules, as an older or newer build might.
      await c.data.writer.update(
        c.db.censusSurveys,
        saved.detailId,
        const CensusSurveysCompanion(temperatureF: Value(150)),
        c.stamps.stamp,
      );
      final stored = await c.entryService.surveys.getSurvey(saved.detailId);
      final opened = SurveyFields(
        method: CensusMethods.spotlight,
        startMinute: stored!.startMinute,
        temperatureF: 150,
      );
      await c.entryService.surveys.update(
        saved.detailId,
        opened: opened,
        now: SurveyFields(
          method: CensusMethods.spotlight,
          startMinute: stored.startMinute,
          temperatureF: 150,
          weatherNotes: 'Humid',
        ),
      );
      final row = await c.surveyRow(saved.detailId);
      expect(row.weatherNotes, 'Humid');
      expect(row.temperatureF, 150);
    });
  });

  group('S07-7 AC4, AC7: the row on a saved plain entry, saved by update', () {
    test('S07-7 AC7: update with no detail as opened and a survey now writes '
        "the entry's changed fields, then the survey with its derived id and "
        'its counts, in one transaction', () async {
      final entry = await c.data.entries.add(c.countEntry(propertyId));
      c.tick();
      final saved = await c.census.update(
        entry.id,
        opened: CensusFormValues(entry: c.countEntry(propertyId)),
        now: CensusFormValues(
          entry: c.countEntry(propertyId, performedBy: 'Luis'),
          detail: const SurveyFields(
            method: CensusMethods.custom,
            methodName: 'Stand count',
          ),
          counts: {bucks: 2, does: 0},
        ),
      );
      expect(saved.changed, isTrue);
      expect(saved.entry.performedBy, 'Luis');
      final survey = await c.surveyRow(censusSurveyId(entry.id));
      expect(survey.logEntryId, entry.id);
      expect(survey.methodName, 'Stand count');
      expect(_live(await c.allLines(survey.id)), 2);
      expect(
        [
          for (final l in await c.allLines(survey.id))
            (l.speciesKey, l.classKey, l.count),
        ],
        [('white_tailed_deer', 'adultMale', 2)],
      );
    });

    test('S07-7 AC7: a survey refused there writes nothing, the entry\'s '
        'fields included', () async {
      final entry = await c.data.entries.add(c.countEntry(propertyId));
      final before = await counts();
      final stored = await c.entryRow(entry.id);
      c.tick();
      await expectLater(
        c.census.update(
          entry.id,
          opened: CensusFormValues(entry: c.countEntry(propertyId)),
          now: CensusFormValues(
            entry: c.countEntry(propertyId, performedBy: 'Luis'),
            detail: const SurveyFields(method: CensusMethods.custom),
            counts: {bucks: 2},
          ),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      await expectNothingWritten(before);
      expect(await c.entryRow(entry.id), stored);
    });

    test("S07-7 AC7: another phone's survey with that id is read and "
        'updated, and the counts add to its lines, never doubled', () async {
      final entry = await c.data.entries.add(c.countEntry(propertyId));
      await c.census.addDetail(
        entry.id,
        const SurveyFields(method: CensusMethods.custom, methodName: 'A'),
        counts: {bucks: 1},
      );
      c.tick();
      await c.census.update(
        entry.id,
        opened: CensusFormValues(entry: c.countEntry(propertyId)),
        now: CensusFormValues(
          entry: c.countEntry(propertyId),
          detail: const SurveyFields(
            method: CensusMethods.custom,
            methodName: 'B',
          ),
          counts: {bucks: 2},
        ),
      );
      expect(await c.rawCount('census_surveys'), 1);
      final survey = await c.surveyRow(censusSurveyId(entry.id));
      expect(survey.methodName, 'B');
      expect(_live(await c.allLines(survey.id)), 3);
    });
  });
}

int _live(List<CensusCount> lines) =>
    lines.where((l) => l.deletedAt == null).fold(0, (sum, l) => sum + l.count);

DateTime stampTimeOf(CensusData c) => stampTime(c.stamps.now);
