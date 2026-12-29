// S03-21 AC2, AC3, AC5 and AC6: every write to a shared table goes through
// RowWriter, which stamps, compares, reports the change to a ChangeSink in
// the same transaction, and keeps derived and set-once columns apart.
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';

import '../data_test_helpers.dart';

/// A sink that keeps what it is given, and can be made to fail.
class RecordingSink implements ChangeSink {
  final changes = <RowChange>[];
  Object? failWith;

  @override
  Future<void> rowChanged(RowChange change) async {
    changes.add(change);
    final error = failWith;
    if (error != null) throw error;
  }

  List<String> get tables => [for (final c in changes) c.table.name];
}

/// The repositories of [data]'s database, all reporting to [sink].
class SinkRepositories {
  SinkRepositories(TestData data, ChangeSink sink)
    : properties = PropertyRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      documents = DocumentRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      plans = PlanRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      planDocuments = PlanDocumentRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      entries = LogEntryRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      completions = CompletionRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      ),
      reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: sink,
      );

  final PropertyRepository properties;
  final DocumentRepository documents;
  final PlanRepository plans;
  final PlanDocumentRepository planDocuments;
  final LogEntryRepository entries;
  final CompletionRepository completions;
  final ReminderRepository reminders;
}

void main() {
  late TestData data;
  late RecordingSink sink;
  late RowWriter writer;

  setUp(() {
    data = TestData();
    sink = RecordingSink();
    writer = RowWriter(data.db, sink: sink);
  });
  tearDown(() => data.close());

  Stamp stampAt(DateTime at, [String by = 'user-1']) => (at: at, by: by);

  final t1 = DateTime.utc(2026, 3, 14, 10, 30, 15, 123, 456);
  final t2 = DateTime.utc(2026, 3, 15, 8);

  Future<Property> insertProperty([String name = 'Home']) => writer.insert(
    data.db.properties,
    PropertiesCompanion(name: Value(name)),
    stampAt(t1),
  );

  EntryFields entryFields(String propertyId, {double? amount = 12.5}) =>
      EntryFields(
        propertyId: propertyId,
        practiceKey: 'practice-key-1',
        activity: Activity.habitatControl,
        startDate: DateTime.utc(2026, 3, 1),
        amount: amount,
        unit: PracticeUnit.acres,
      );

  group('S03-21 AC2: RowWriter stamps, compares and reports', () {
    test('S03-21 AC2: insert stamps id, created_* and updated_* with '
        'stampTime and reports every shared column it set', () async {
      final row = await insertProperty();

      expect(row.id, isUuidV4);
      final cut = stampTime(t1);
      expect(cut.microsecond, 0);
      expect(row.createdAt, cut);
      expect(row.updatedAt, cut);
      expect(row.createdBy, 'user-1');
      expect(row.updatedBy, 'user-1');
      expect(row.deletedAt, isNull);

      final change = sink.changes.single;
      expect(change.kind, RowChangeKind.insert);
      expect(change.table.name, 'properties');
      expect(change.rowId, row.id);
      expect(change.propertyId, row.id);
      expect(change.stamp, (at: cut, by: 'user-1'));
      expect(change.before, isEmpty);
      expect(change.after['name'], 'Home');
      expect(change.after['report_required'], 'unknown');
      // S03-29 AC24: account_numbers is derived now, so it isn't reported.
      expect(change.after['additional_counties'], '[]');
      expect(change.after.keys, isNot(contains('account_numbers')));
      expect(change.after.keys, isNot(contains('updated_at')));
      expect(change.after.keys, isNot(contains('id')));
      expect(change.after.keys, isNot(contains('appraisal_district')));
    });

    test('S03-21 AC2: a caller whose context makes the row type void still '
        'writes', () async {
      Future<void> add() => writer.insert(
        data.db.properties,
        const PropertiesCompanion(name: Value('Void Ranch')),
        stampAt(t1),
      );
      await add();
      expect(await data.rawCount('properties'), 1);
    });

    test('S03-21 AC2: insert keeps a given id', () async {
      final id = newId();
      final property = await insertProperty();
      final document = await writer.insert(
        data.db.documents,
        DocumentsCompanion(
          id: Value(id),
          propertyId: Value(property.id),
          kind: const Value(DocumentKind.planSource),
          fileName: const Value('Plan.pdf'),
          localPath: Value('documents/$id.pdf'),
        ),
        stampAt(t1),
      );
      expect(document.id, id);
      expect(sink.changes.last.propertyId, property.id);
    });

    test('S03-21 AC2: update stamps the row and reports the shared columns '
        'that changed, before and after', () async {
      final row = await insertProperty();
      sink.changes.clear();

      final updated = await writer.update(
        data.db.properties,
        row.id,
        const PropertiesCompanion(
          name: Value('Home Ranch'),
          totalAcres: Value(250),
          county: Value(null),
        ),
        stampAt(t2, 'user-2'),
      );

      expect(updated!.name, 'Home Ranch');
      expect(updated.totalAcres, 250);
      expect(updated.updatedAt, t2);
      expect(updated.updatedBy, 'user-2');
      expect(updated.createdAt, stampTime(t1));
      expect(updated.createdBy, 'user-1');

      final change = sink.changes.single;
      expect(change.kind, RowChangeKind.update);
      expect(change.rowId, row.id);
      expect(change.propertyId, row.id);
      // County was null and stays null: not a change.
      expect(change.before, {'name': 'Home', 'total_acres': null});
      expect(change.after, {'name': 'Home Ranch', 'total_acres': 250.0});
      expect(change.stamp, (at: t2, by: 'user-2'));
    });

    test("S03-21 AC2: the change names the row's property, by its own column "
        'or through its parent', () async {
      final property = await data.property();
      final repos = SinkRepositories(data, sink);
      final draft = await repos.plans.getOrCreateDraft(property.id);
      final practice = await repos.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.census,
          description: 'Spotlight count',
          unit: PracticeUnit.each,
        ),
      );
      final entry = await repos.entries.add(entryFields(property.id));

      final byRow = {for (final c in sink.changes) c.rowId: c};
      expect(byRow[draft.id]!.propertyId, property.id);
      expect(byRow[practice.id]!.table.name, 'planned_practices');
      expect(byRow[practice.id]!.propertyId, property.id);
      expect(byRow[entry.id]!.propertyId, property.id);
    });

    test('S03-21 AC2: an update with no shared column different writes '
        'nothing and reports nothing', () async {
      final row = await insertProperty();
      sink.changes.clear();

      final same = await writer.update(
        data.db.properties,
        row.id,
        const PropertiesCompanion(name: Value('Home'), county: Value(null)),
        stampAt(t2, 'user-2'),
      );

      expect('$same', '$row');
      expect(sink.changes, isEmpty);
      final read = await data.properties.getById(row.id);
      expect(read!.updatedAt, stampTime(t1));
      expect(read.updatedBy, 'user-1');
    });

    test('S03-21 AC2: the change reaches the sink in the same transaction: a '
        'failing sink leaves nothing written', () async {
      final row = await insertProperty();
      sink.failWith = StateError('sink failed');

      await expectLater(insertProperty('Second'), throwsStateError);
      expect(await data.rawCount('properties'), 1);

      await expectLater(
        writer.update(
          data.db.properties,
          row.id,
          const PropertiesCompanion(name: Value('Renamed')),
          stampAt(t2),
        ),
        throwsStateError,
      );
      await expectLater(
        writer.softDelete(data.db.properties, row.id, stampAt(t2)),
        throwsStateError,
      );
      final read = await data.properties.getById(row.id);
      expect(read!.name, 'Home');
      expect(read.updatedAt, stampTime(t1));
      expect(read.deletedAt, isNull);
    });

    test('S03-21 AC2: softDelete sets deleted_at to the stamp and reports a '
        'delete; a second one writes nothing', () async {
      final row = await insertProperty();
      sink.changes.clear();

      final deleted = await writer.softDelete(
        data.db.properties,
        row.id,
        stampAt(t2, 'user-2'),
      );
      expect(deleted!.deletedAt, t2);
      expect(deleted.updatedAt, t2);
      expect(deleted.updatedBy, 'user-2');
      final change = sink.changes.single;
      expect(change.kind, RowChangeKind.delete);
      expect(change.before, {'deleted_at': null});
      expect(change.after, {'deleted_at': t2});

      expect(
        await writer.softDelete(
          data.db.properties,
          row.id,
          stampAt(t2.add(const Duration(hours: 1))),
        ),
        isNull,
      );
      expect(sink.changes, hasLength(1));
      expect(
        await writer.softDelete(data.db.properties, newId(), stampAt(t2)),
        isNull,
      );
      expect(
        await writer.update(
          data.db.properties,
          newId(),
          const PropertiesCompanion(name: Value('X')),
          stampAt(t2),
        ),
        isNull,
      );
    });

    test('S03-21 AC2: the writer sets the stamps itself and writes only '
        'shared tables', () async {
      final row = await insertProperty();
      for (final values in [
        PropertiesCompanion(updatedAt: Value(t2)),
        const PropertiesCompanion(updatedBy: Value('someone')),
      ]) {
        expect(
          () => writer.update(data.db.properties, row.id, values, stampAt(t2)),
          throwsArgumentError,
        );
        expect(
          () => writer.insert(
            data.db.properties,
            values.copyWith(name: const Value('X')),
            stampAt(t2),
          ),
          throwsArgumentError,
        );
      }
      for (final values in [
        PropertiesCompanion(name: const Value('X'), createdAt: Value(t2)),
        const PropertiesCompanion(name: Value('X'), createdBy: Value('x')),
        PropertiesCompanion(name: const Value('X'), deletedAt: Value(t2)),
      ]) {
        expect(
          () => writer.insert(data.db.properties, values, stampAt(t2)),
          throwsArgumentError,
        );
      }
      expect(
        () => writer.insert(
          data.db.localSettings,
          const LocalSettingsCompanion(key: Value('k'), value: Value('v')),
          stampAt(t2),
        ),
        throwsArgumentError,
      );
      expect(
        () => writer.insert(
          data.db.changes,
          const ChangesCompanion(field: Value('x')),
          stampAt(t2),
        ),
        throwsArgumentError,
      );
      expect(sink.changes, hasLength(1));
    });

    test("S03-21 AC2: every repository's writes to shared tables reach the "
        'sink', () async {
      final repos = SinkRepositories(data, sink);
      final property = await repos.properties.create(
        const PropertyFields(name: 'Home Ranch'),
      );
      await repos.properties.update(
        property.id,
        const PropertyFields(name: 'Home Ranch', totalAcres: 100),
      );
      final document = await repos.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'documents/plan.pdf',
      );
      final draft = await repos.plans.getOrCreateDraft(property.id);
      await repos.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(startYear: Value(2026)),
      );
      final practice = await repos.plans.addPractice(
        draft.id,
        PracticeFields(
          activity: Activity.census,
          description: 'Count',
          unit: PracticeUnit.each,
        ),
      );
      await repos.plans.updatePractice(
        practice.id,
        PracticeFields(
          activity: Activity.census,
          description: 'Spotlight count',
          unit: PracticeUnit.each,
        ),
      );
      await repos.planDocuments.link(draft.id, [document.id]);
      await repos.plans.activateDraft(draft.id);
      final entry = await repos.entries.add(entryFields(property.id));
      await repos.entries.update(
        entry.id,
        entryFields(property.id, amount: 15),
      );
      await repos.entries.softDelete(entry.id);
      await repos.completions.markDone(property.id, practice.practiceKey, 2026);
      await repos.completions.undoDone(property.id, practice.practiceKey, 2026);
      final reminder = await repos.reminders.add(
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1],
          timeOfDay: 420,
          title: 'Fill feeders',
        ),
      );
      await repos.reminders.softDelete(reminder.id);

      expect(sink.changes.map((c) => (c.table.name, c.kind.name)), [
        ('properties', 'insert'),
        ('properties', 'update'),
        ('documents', 'insert'),
        ('plan_versions', 'insert'),
        ('plan_versions', 'update'),
        ('planned_practices', 'insert'),
        ('planned_practices', 'update'),
        ('plan_documents', 'insert'),
        ('plan_versions', 'update'),
        ('log_entries', 'insert'),
        ('log_entries', 'update'),
        ('log_entries', 'delete'),
        ('practice_completions', 'insert'),
        ('practice_completions', 'delete'),
        ('reminders', 'insert'),
        ('reminders', 'delete'),
      ]);
      for (final change in sink.changes) {
        expect(change.propertyId, property.id, reason: '$change');
      }
    });
  });

  group('S03-21 AC3: the default sink keeps history for log entries only', () {
    test('S03-21 AC3: writes to every other table, and creating an entry, '
        'write no changes rows', () async {
      final property = await data.property();
      await data.properties.update(
        property.id,
        PropertyFields.of(property).copyWith(name: 'Renamed', totalAcres: 50.0),
      );
      await data.activePlan(property.id);
      final reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      final reminder = await reminders.add(
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.monthly,
          dayOfMonth: 1,
          timeOfDay: 420,
          title: 'Check water',
        ),
      );
      await reminders.softDelete(reminder.id);
      await data.completions.markDone(property.id, 'key', 2026);
      await data.entries.add(entryFields(property.id));

      expect(await data.rawCount('changes'), 0);
    });

    test('S03-21 AC3: an entry update records each changed shared field as '
        'S02-5 AC5 describes, and never the derived plan_version_id', () async {
      final property = await data.property();
      final entry = await data.entries.add(entryFields(property.id));
      data.stamps.advance(const Duration(hours: 1));
      final version = await data.activePlan(property.id);

      // The plan version (derived) and the amount (shared) both change.
      final updated = await data.entries.update(
        entry.id,
        entryFields(property.id, amount: 15),
      );
      expect(updated.planVersionId, version.id);

      final changes = await ChangeRecorder(data.db)
          .changesFor(logEntriesTable, entry.id);
      expect(
        [for (final c in changes) (c.field, c.oldValue, c.newValue)],
        [('amount', '12.5', '15.0')],
      );
      expect(changes.single.createdAt, stampTime(data.stamps.now));
      expect(changes.single.createdBy, 'user-1');
    });

    test('S03-21 AC3: a derived-only update writes no changes rows', () async {
      final property = await data.property();
      final entry = await data.entries.add(entryFields(property.id));
      await data.activePlan(property.id);

      final updated = await data.entries.update(
        entry.id,
        entryFields(property.id),
      );
      expect(updated.planVersionId, isNotNull);
      expect(await data.rawCount('changes'), 0);
    });
  });

  group('S03-21 AC5: a column set to its current value is no change', () {
    /// One live row in every shared table that RowWriter writes.
    Future<void> fillEveryTable() async {
      final property = await data.property();
      final document = await data.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: 'documents/plan.pdf',
      );
      final version = await data.activePlan(property.id);
      await data.planDocuments.link(version.id, [document.id]);
      final entry = await data.entries.add(entryFields(property.id));
      await data.completions.markDone(property.id, 'key', 2026);
      // S03-7: the schema 3 shared tables, one row each.
      final stamp = data.stamps.stamp;
      final feature = await data.writer.insert(
        data.db.mapFeatures,
        MapFeaturesCompanion(
          propertyId: Value(property.id),
          type: const Value('feeder'),
          geometry: const Value(
            '{"type":"Point","coordinates":[-98.675413,30.751024]}',
          ),
          name: const Value('Feeder 1'),
          activity: const Value(Activity.supplementalFood),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.entryFeatures,
        EntryFeaturesCompanion(
          propertyId: Value(property.id),
          logEntryId: Value(entry.id),
          mapFeatureId: Value(feature.id),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.photos,
        PhotosCompanion(
          propertyId: Value(property.id),
          mapFeatureId: Value(feature.id),
          position: const Value(1),
          origin: const Value('camera'),
          fileName: const Value('IMG_0001.jpg'),
          mimeType: const Value('image/jpeg'),
          sizeBytes: const Value(1000),
          contentHash: Value('a' * 64),
          takenAt: Value(DateTime.utc(2026, 3, 1, 15)),
          takenAtSource: const Value('device'),
          latitude: const Value(30.75),
          longitude: const Value(-98.67),
          locationSource: const Value('device'),
          locationAccuracyM: const Value(4.5),
          includeInReport: const Value(true),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.propertyOwners,
        PropertyOwnersCompanion(
          propertyId: Value(property.id),
          position: const Value(1),
          name: const Value('Jane Doe'),
          mailingState: const Value('TX'),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.appraisalAccounts,
        AppraisalAccountsCompanion(
          propertyId: Value(property.id),
          position: const Value(1),
          accountNumber: const Value('R12345'),
          countyFips: const Value('48299'),
        ),
        stamp,
      );
      // S04-2: the schema 4 shared table.
      await data.writer.insert(
        data.db.mapSymbolChoices,
        MapSymbolChoicesCompanion(
          id: Value(mapSymbolChoiceId(property.id, 'feeder')),
          propertyId: Value(property.id),
          symbol: const Value('feeder'),
          picture: const Value('game-icons:water-tank'),
        ),
        stamp,
      );
      // S05-1 (2026-12-05): the schema 5 shared tables.
      await data.writer.insert(
        data.db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          propertyId: Value(property.id),
          mapFeatureId: Value(feature.id),
          effectiveFrom: const Value('2026-03-01'),
          geometry: const Value(
            '{"type":"Point","coordinates":[-98.67,30.75]}',
          ),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.propertyBoundaries,
        PropertyBoundariesCompanion(
          propertyId: Value(property.id),
          effectiveFrom: const Value('2026-03-01'),
        ),
        stamp,
      );
      // S06-1 (2026-12-08): the schema 6 shared tables.
      await data.writer.insert(
        data.db.reportAnswers,
        ReportAnswersCompanion(
          id: Value(reportAnswerId(property.id, 2026, 'pwd888.part3.member')),
          propertyId: Value(property.id),
          year: const Value(2026),
          fieldKey: const Value('pwd888.part3.member'),
          value: const Value('yes'),
          copiedFromYear: const Value(2025),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.reports,
        ReportsCompanion(
          propertyId: Value(property.id),
          year: const Value(2026),
          appVersion: const Value('0.6.0'),
          formRevision: const Value('07/08'),
          sections: const Value('["form","cover"]'),
          pageCount: const Value(38),
          sizeBytes: const Value(4200000),
          contentHash: Value('ab' * 32),
          filedOn: const Value('2027-01-15'),
        ),
        stamp,
      );
      // S07-1 (2026-12-12): the schema 7 shared tables, every column set.
      final survey = await data.writer.insert(
        data.db.censusSurveys,
        CensusSurveysCompanion(
          id: Value(censusSurveyId(entry.id)),
          propertyId: Value(property.id),
          logEntryId: Value(entry.id),
          method: const Value('spotlight'),
          methodName: const Value('North route'),
          startMinute: const Value(1360),
          endMinute: const Value(50),
          observedFrom: const Value('vehicle'),
          temperatureF: const Value(-4),
          windMph: const Value(5),
          windDirection: const Value('NW'),
          cloudCoverPct: const Value(20),
          weatherNotes: const Value('Clear'),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.censusCounts,
        CensusCountsCompanion(
          propertyId: Value(property.id),
          surveyId: Value(survey.id),
          speciesKey: const Value('white_tailed_deer'),
          classKey: const Value('adultMale'),
          count: const Value(14),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.harvestRecords,
        HarvestRecordsCompanion(
          id: Value(harvestRecordId(entry.id)),
          propertyId: Value(property.id),
          logEntryId: Value(entry.id),
          speciesKey: const Value('white_tailed_deer'),
          quantity: const Value(1),
          sex: const Value('male'),
          ageYears: const Value(4.5),
          ageClass: const Value('adult'),
          weightLb: const Value(148.5),
          weightKind: const Value('fieldDressed'),
          lactating: const Value(0),
          measurements: const Value(
            '{"points_left":5,"inside_spread_in":17.375}',
          ),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.routeVisibility,
        RouteVisibilityCompanion(
          id: Value(firstRouteVisibilityId(feature.id)),
          propertyId: Value(property.id),
          mapFeatureId: Value(feature.id),
          effectiveFrom: const Value('2026-08-01'),
          visibleAcres: const Value(170.3),
          readings: const Value('[[120,80],[95.5,0]]'),
          routeMiles: const Value(7.7),
          notes: const Value('Measured in August'),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.propertySpecies,
        PropertySpeciesCompanion(
          id: Value(propertySpeciesId(property.id, 'custom.x')),
          propertyId: Value(property.id),
          speciesKey: const Value('custom.x'),
          name: const Value('Ringtail'),
          speciesGroup: const Value('predator'),
          listed: const Value(1),
        ),
        stamp,
      );
      // S10-1 (2026-12-22): the schema 8 shared table, every column set.
      await data.writer.insert(
        data.db.entryDetails,
        EntryDetailsCompanion(
          id: Value(entryDetailId(entry.id, 'food_plot.crops')),
          propertyId: Value(property.id),
          logEntryId: Value(entry.id),
          detailKey: const Value('food_plot.crops'),
          value: const Value('Milo, cowpeas'),
        ),
        stamp,
      );
      // S15-4 (2026-12-25): the schema 9 shared table.
      final place = (await data.db.select(data.db.mapFeatures).get()).first;
      await data.writer.insert(
        data.db.featurePractices,
        FeaturePracticesCompanion(
          id: Value(featurePracticeId(place.id, 'practice-key-1')),
          propertyId: Value(place.propertyId),
          mapFeatureId: Value(place.id),
          practiceKey: const Value('practice-key-1'),
        ),
        stamp,
      );
      // S17-1 (2026-12-29): the schema 10 shared tables, every column set.
      final link = (await data.db.select(data.db.entryFeatures).get()).first;
      await data.writer.insert(
        data.db.nestBoxChecks,
        NestBoxChecksCompanion(
          id: Value(nestBoxCheckId(link.id)),
          propertyId: Value(link.propertyId),
          entryFeatureId: Value(link.id),
          status: const Value('young'),
          speciesKey: const Value('eastern_bluebird'),
          adults: const Value(2),
          eggs: const Value(1),
          young: const Value(3),
          actions: const Value('["cleaned"]'),
          notes: const Value('Hinge is loose'),
        ),
        stamp,
      );
      await data.writer.insert(
        data.db.featureFacts,
        FeatureFactsCompanion(
          id: Value(featureFactId(place.id, 'nest_box.target_species')),
          propertyId: Value(place.propertyId),
          mapFeatureId: Value(place.id),
          factKey: const Value('nest_box.target_species'),
          value: const Value('eastern_bluebird'),
        ),
        stamp,
      );
      await ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      ).add(
        ReminderFields(
          propertyId: property.id,
          ruleKind: ReminderRuleKind.weekly,
          weekdays: const [1, 4],
          timeOfDay: 420,
          title: 'Fill feeders',
        ),
      );
    }

    test('S03-21 AC5: writing every column of a row back, in every shared '
        'table, leaves updated_at alone and reports nothing', () async {
      await fillEveryTable();
      final tables = [
        for (final table in data.db.allTables)
          if (tableRegistry[table.actualTableName] case final spec
              when spec.isShared && !spec.appendOnly)
            table,
      ];
      // 8 tables in schema 2; S03-7 adds map_features, entry_features,
      // photos, property_owners and appraisal_accounts; S04-2
      // map_symbol_choices; S05-1 (2026-12-05) map_feature_placements and
      // property_boundaries; S06-1 (2026-12-08) report_answers and reports;
      // S07-1 (2026-12-12) the five census tables; S10-1 (2026-12-22)
      // entry_details; S15-4 (2026-12-25) feature_practices; S17-1
      // (2026-12-29) nest_box_checks and feature_facts.
      expect(tables, hasLength(27));
      for (final table in tables) {
        final rows = await data.db.select(table).get();
        expect(rows, isNotEmpty, reason: table.actualTableName);
        for (final row in rows) {
          final columns = (row as Insertable<Object?>).toColumns(false)
            ..remove('updated_at')
            ..remove('updated_by');
          final id = (columns['id']! as Variable<String>).value!;
          final written = await writer.update(
            table,
            id,
            RawValuesInsertable<Object?>(columns),
            stampAt(t2, 'user-2'),
          );
          expect('$written', '$row', reason: table.actualTableName);
        }
      }
      expect(sink.changes, isEmpty);
      for (final table in tables) {
        final stamped = await data.db
            .customSelect(
              'SELECT COUNT(*) AS n FROM ${table.actualTableName} '
              "WHERE updated_by = 'user-2'",
            )
            .getSingle();
        expect(stamped.read<int>('n'), 0, reason: table.actualTableName);
      }
    });

    test("S03-21 AC5: the repositories' updates with unchanged fields keep "
        'updated_at and updated_by', () async {
      final property = await data.property();
      final draft = await data.plans.getOrCreateDraft(property.id);
      final practiceFields = PracticeFields(
        activity: Activity.census,
        description: 'Count',
        unit: PracticeUnit.each,
        years: const [2026],
      );
      final practice = await data.plans.addPractice(draft.id, practiceFields);
      final reminders = ReminderRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
      );
      final reminderFields = ReminderFields(
        propertyId: property.id,
        ruleKind: ReminderRuleKind.weekly,
        weekdays: const [4, 1],
        timeOfDay: 420,
        title: 'Fill feeders',
      );
      final reminder = await reminders.add(reminderFields);
      final before = (
        property: (await data.properties.getById(property.id))!,
        draft: (await data.plans.getVersion(draft.id))!,
      );

      data.stamps
        ..advance(const Duration(days: 1))
        ..user = 'user-2';
      final sameProperty = await data.properties.update(
        property.id,
        PropertyFields.of(before.property),
      );
      final sameDraft = await data.plans.updateDraft(
        draft.id,
        PlanVersionsCompanion(
          importStep: Value(before.draft.importStep),
          activities: Value(before.draft.activities),
        ),
      );
      final samePractice = await data.plans.updatePractice(
        practice.id,
        practiceFields,
      );
      final sameReminder = await reminders.update(reminder.id, reminderFields);

      // Rows with list columns don't compare with ==, so compare their text.
      expect('$sameProperty', '${before.property}');
      expect('$sameDraft', '${before.draft}');
      expect('$samePractice', '$practice');
      expect('$sameReminder', '$reminder');
      expect(sameReminder.updatedBy, 'user-1');
    });

    test('S03-21 AC5, observation 64: an in-place plan save that changes '
        'nothing keeps the version\'s updated_at and updated_by', () async {
      final property = await data.property();
      final version = await data.activePlan(property.id);
      data.stamps
        ..advance(const Duration(days: 1))
        ..user = 'user-2';
      final draft = await data.plans.startEdit(property.id);

      final result = await data.plans.saveEdit(draft.id);

      expect(result.inPlace, isTrue);
      expect(result.version.updatedAt, version.updatedAt);
      expect(result.version.updatedBy, 'user-1');
      final practices = await data.plans.getPractices(version.id);
      expect(practices.every((p) => p.updatedBy == 'user-1'), isTrue);
    });
  });

  group('S03-21 AC6: derived and set-once columns', () {
    test('S03-21 AC6: setDerived writes a derived column without stamping '
        'and the sink gets nothing (D7, O7)', () async {
      final property = await data.property();
      final entry = await data.entries.add(entryFields(property.id));
      final version = await data.activePlan(property.id);
      sink.changes.clear();

      final moved = await writer.setDerived(
        data.db.logEntries,
        entry.id,
        LogEntriesCompanion(planVersionId: Value(version.id)),
      );

      expect(moved!.planVersionId, version.id);
      expect(moved.updatedAt, entry.updatedAt);
      expect(moved.updatedBy, entry.updatedBy);
      expect(sink.changes, isEmpty);
      // Again: nothing differs, nothing is written.
      expect(
        await writer.setDerived(
          data.db.logEntries,
          entry.id,
          LogEntriesCompanion(planVersionId: Value(version.id)),
        ),
        moved,
      );
    });

    test(
      'S03-21 AC6: setDerived refuses a column that is not derived',
      () async {
        final property = await data.property();
        final entry = await data.entries.add(entryFields(property.id));

        await expectLater(
          writer.setDerived(
            data.db.logEntries,
            entry.id,
            const LogEntriesCompanion(amount: Value(99)),
          ),
          throwsArgumentError,
        );
        expect((await data.entries.getEntry(entry.id))!.amount, 12.5);
      },
    );

    test('S03-21 AC6: reassignEntryVersions and planTimeline stamp nothing '
        'and report nothing', () async {
      final repos = SinkRepositories(data, sink);
      final property = await data.property();
      final entry = await repos.entries.add(entryFields(property.id));
      final version = await data.activePlan(property.id);
      sink.changes.clear();

      expect(await repos.entries.reassignEntryVersions(property.id), 1);
      final read = (await repos.entries.getEntry(entry.id))!;
      expect(read.planVersionId, version.id);
      expect(read.updatedAt, entry.updatedAt);

      // An edit saved as a new version: the old version's status and
      // effective_to move (derived), and are not reported.
      await repos.entries.update(entry.id, entryFields(property.id, amount: 3));
      final draft = await repos.plans.startEdit(property.id);
      sink.changes.clear();
      await repos.plans.saveEdit(
        draft.id,
        effectiveFrom: DateTime.utc(2026, 3, 10),
        changeNote: 'More counts',
      );
      final old = (await repos.plans.getVersion(version.id))!;
      expect(old.status, PlanVersionStatus.superseded);
      expect(old.updatedAt, version.updatedAt);
      expect(
        sink.changes.where((c) => c.rowId == version.id || c.rowId == entry.id),
        isEmpty,
      );
    });

    test('S03-21 AC6: an update that would change id, created_at, created_by '
        'or property_id throws a StateError and writes nothing', () async {
      final property = await data.property();
      final other = await data.property('Other Ranch');
      final entry = await data.entries.add(entryFields(property.id));
      sink.changes.clear();

      for (final values in [
        LogEntriesCompanion(id: Value(newId())),
        LogEntriesCompanion(createdAt: Value(t2)),
        const LogEntriesCompanion(createdBy: Value('user-2')),
        LogEntriesCompanion(propertyId: Value(other.id)),
      ]) {
        await expectLater(
          writer.update(
            data.db.logEntries,
            entry.id,
            values.copyWith(amount: const Value(99)),
            stampAt(t2, 'user-2'),
          ),
          throwsStateError,
          reason: '$values',
        );
      }
      expect(await data.entries.getEntry(entry.id), entry);
      expect(sink.changes, isEmpty);

      // The same values are no change, so they pass.
      final same = await writer.update(
        data.db.logEntries,
        entry.id,
        LogEntriesCompanion(
          id: Value(entry.id),
          createdAt: Value(entry.createdAt),
          createdBy: Value(entry.createdBy),
          propertyId: Value(entry.propertyId),
          amount: const Value(20),
        ),
        stampAt(t2, 'user-2'),
      );
      expect(same!.amount, 20);
      expect(sink.changes.single.after, {'amount': 20.0});
    });
  });
}
