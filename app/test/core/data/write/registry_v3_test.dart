// S03-7 AC12, AC17, AC20 and AC23: the schema 3 tables and columns in
// S03-21's registry, and RowWriter.fillSetOnce (AC13's hash).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import '../data_test_helpers.dart';

class _RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  TableSpec spec(String name) => tableRegistry[name];

  test('S03-7 AC12: file_states is local to the phone in the registry, and '
      'the shared write path refuses it, so its sink never sees it', () async {
    final fileStates = spec('file_states');
    expect(fileStates.scope, TableScope.local);
    expect(fileStates.property, isA<NoProperty>());
    expect(fileStates.hasHistory, isFalse);
    for (final MapEntry(:key, :value) in fileStates.columns.entries) {
      expect(
        value,
        creationColumns.contains(key) ? ColumnRole.setOnce : ColumnRole.local,
        reason: key,
      );
    }
    final data = TestData();
    addTearDown(data.close);
    final sink = _RecordingSink();
    final writer = RowWriter(data.db, sink: sink);
    expect(
      () => writer.insert(
        data.db.fileStates,
        const FileStatesCompanion(fileId: Value('f-1'), kind: Value('photo')),
        data.stamps.stamp,
      ),
      throwsArgumentError,
    );
    expect(sink.changes, isEmpty);
  });

  test('S03-7 AC17: map_features, entry_features and photos are shared '
      'tables with their own property_id, which is set once', () {
    for (final name in ['map_features', 'entry_features', 'photos']) {
      expect(spec(name).isShared, isTrue, reason: name);
      expect(
        spec(name).property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
        reason: name,
      );
      expect(spec(name).roleOf('property_id'), ColumnRole.setOnce);
    }
  });

  test('S03-7 AC17: the logged position and a photo\'s origin are set once, '
      'the three logged columns as one group', () {
    final entries = spec('log_entries');
    for (final c in [
      'logged_latitude',
      'logged_longitude',
      'logged_accuracy_m',
    ]) {
      expect(entries.roleOf(c), ColumnRole.setOnce, reason: c);
      expect(entries.groupOf(c), {
        'logged_latitude',
        'logged_longitude',
        'logged_accuracy_m',
      });
    }
    expect(spec('photos').roleOf('origin'), ColumnRole.setOnce);
  });

  test('S03-7 AC17: map_features merges geometry as one field, activity '
      'with practice_key as one group, and type, name and notes each alone; '
      'properties.boundary is one field', () {
    final features = spec('map_features');
    expect(features.groupOf('geometry'), isNull);
    // S05-1 AC1 (2026-12-05): a derived copy of the latest placement's
    // shape (D36); the shape merges as one field on its placement.
    expect(features.roleOf('geometry'), ColumnRole.derived);
    expect(
      spec('map_feature_placements').roleOf('geometry'),
      ColumnRole.shared,
    );
    expect(spec('map_feature_placements').groupOf('geometry'), isNull);
    expect(features.groupOf('activity'), {'activity', 'practice_key'});
    expect(features.groupOf('practice_key'), {'activity', 'practice_key'});
    for (final c in ['type', 'name', 'notes']) {
      expect(features.groupOf(c), isNull, reason: c);
      expect(features.roleOf(c), ColumnRole.shared, reason: c);
    }
    expect(spec('properties').groupOf('boundary'), isNull);
    // S05-1 AC1 (2026-12-05): derived from property_boundaries (D36), where
    // the outline is one field.
    expect(spec('properties').roleOf('boundary'), ColumnRole.derived);
    expect(spec('property_boundaries').roleOf('boundary'), ColumnRole.shared);
    expect(spec('property_boundaries').groupOf('boundary'), isNull);
  });

  test("S03-7 AC17: entry_features' property_id, log_entry_id and "
      'map_feature_id are set once, so only deleted_at changes on a link', () {
    final links = spec('entry_features');
    for (final c in ['property_id', 'log_entry_id', 'map_feature_id']) {
      expect(links.roleOf(c), ColumnRole.setOnce, reason: c);
    }
    expect(links.columnsWith(ColumnRole.shared).toSet(), {
      'updated_at',
      'updated_by',
      'deleted_at',
    });
  });

  test('S03-7 AC17: history is on for map_features.geometry, '
      'properties.boundary and entry_features, and off for the rest of a '
      'feature, photos and documents', () {
    final features = spec('map_features');
    // S05-1 AC1, AC9 (2026-12-05): from schema 5 a shape's history is kept
    // on its placement and the boundary's on its row (M10); the derived
    // copies keep none (D7).
    expect(features.keepsHistoryOf('geometry'), isFalse);
    expect(spec('map_feature_placements').keepsHistoryOf('geometry'), isTrue);
    for (final c in ['type', 'name', 'notes', 'activity', 'practice_key']) {
      expect(features.keepsHistoryOf(c), isFalse, reason: c);
    }
    expect(spec('properties').keepsHistoryOf('boundary'), isFalse);
    expect(spec('property_boundaries').keepsHistoryOf('boundary'), isTrue);
    expect(spec('properties').keepsHistoryOf('name'), isFalse);
    expect(spec('entry_features').history, isTrue);
    expect(spec('entry_features').historyOnInsert, isTrue);
    expect(spec('photos').hasHistory, isFalse);
    expect(spec('documents').hasHistory, isFalse);
  });

  test('S03-7 AC20: property_owners is shared with its own property_id (set '
      'once), history off, the mailing address one group, and name, phone '
      'and position each alone', () {
    final owners = spec('property_owners');
    expect(owners.isShared, isTrue);
    expect(owners.property, isA<OwnPropertyColumn>());
    expect(owners.roleOf('property_id'), ColumnRole.setOnce);
    expect(owners.hasHistory, isFalse);
    const address = {
      'mailing_street',
      'mailing_city',
      'mailing_state',
      'mailing_zip',
    };
    for (final c in address) {
      expect(owners.groupOf(c), address, reason: c);
    }
    for (final c in ['name', 'phone', 'position']) {
      expect(owners.groupOf(c), isNull, reason: c);
      expect(owners.roleOf(c), ColumnRole.shared, reason: c);
    }
  });

  test('S03-7 AC20: on properties, the physical address is one group, high '
      'fence and its note one group, the rest each alone; all shared, history '
      'off; owners is derived since S03-29 AC6', () {
    final properties = spec('properties');
    const address = {
      'address_street',
      'address_city',
      'address_state',
      'address_zip',
    };
    // S04-2 AC3: the address's point merges with the address (D22).
    for (final c in address) {
      expect(properties.groupOf(c), {...address, 'address_point'}, reason: c);
    }
    expect(properties.groupOf('high_fence'), {'high_fence', 'high_fence_note'});
    expect(properties.groupOf('high_fence_note'), {
      'high_fence',
      'high_fence_note',
    });
    for (final c in [
      'location_description',
      'legal_description',
      'additional_counties',
      'map_point',
    ]) {
      expect(properties.groupOf(c), isNull, reason: c);
    }
    for (final c in [
      ...address,
      'high_fence',
      'high_fence_note',
      'location_description',
      'legal_description',
      'additional_counties',
      'map_point',
    ]) {
      expect(properties.roleOf(c), ColumnRole.shared, reason: c);
      expect(properties.keepsHistoryOf(c), isFalse, reason: c);
    }
    expect(properties.roleOf('owners'), ColumnRole.derived);
  });

  test('S03-7 AC23: appraisal_accounts is shared with its own property_id '
      '(set once), history off, number and county one group, position alone; '
      'account_numbers is derived since S03-29 AC24', () {
    final accounts = spec('appraisal_accounts');
    expect(accounts.isShared, isTrue);
    expect(accounts.property, isA<OwnPropertyColumn>());
    expect(accounts.roleOf('property_id'), ColumnRole.setOnce);
    expect(accounts.hasHistory, isFalse);
    expect(accounts.groupOf('account_number'), {
      'account_number',
      'county_fips',
    });
    expect(accounts.groupOf('county_fips'), {'account_number', 'county_fips'});
    expect(accounts.groupOf('position'), isNull);
    expect(accounts.roleOf('position'), ColumnRole.shared);
    expect(spec('properties').roleOf('account_numbers'), ColumnRole.derived);
  });

  test('S03-7 AC11: changes carries device_id, seq and property_id, set once '
      'like the rest of an append-only row', () {
    final changes = spec('changes');
    for (final c in ['device_id', 'seq', 'property_id']) {
      expect(changes.roleOf(c), ColumnRole.setOnce, reason: c);
    }
  });

  group('S03-7 AC13: RowWriter.fillSetOnce', () {
    late TestData data;
    late _RecordingSink sink;
    late RowWriter writer;
    late Document document;
    const hash =
        '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';

    setUp(() async {
      data = TestData();
      sink = _RecordingSink();
      writer = RowWriter(data.db, sink: sink);
      final property = await data.property();
      document =
          await DocumentRepository(
            data.db,
            clock: data.stamps.clock,
            currentUserId: data.stamps.currentUserId,
          ).add(
            propertyId: property.id,
            kind: DocumentKind.planSource,
            fileName: 'Plan.pdf',
            localPath: 'unused',
          );
      sink.changes.clear();
    });
    tearDown(() => data.close());

    test('S03-7 AC13: fills a set-once column that is null, without a stamp '
        'or a change', () async {
      data.stamps.advance(const Duration(days: 1));
      final row = await writer.fillSetOnce(
        data.db.documents,
        document.id,
        const DocumentsCompanion(contentHash: Value(hash)),
      );
      expect(row!.contentHash, hash);
      expect(row.updatedAt, document.updatedAt);
      expect(row.updatedBy, document.updatedBy);
      expect(sink.changes, isEmpty);
      expect(
        await writer.fillSetOnce(
          data.db.documents,
          'no-such-id',
          const DocumentsCompanion(contentHash: Value(hash)),
        ),
        isNull,
      );
    });

    test('S03-7 AC13: refuses another value once set, a column that is not '
        'set once, a creation column, and a null', () async {
      await writer.fillSetOnce(
        data.db.documents,
        document.id,
        const DocumentsCompanion(contentHash: Value(hash)),
      );
      await expectLater(
        writer.fillSetOnce(
          data.db.documents,
          document.id,
          DocumentsCompanion(contentHash: Value('a' * 64)),
        ),
        throwsStateError,
      );
      await expectLater(
        writer.fillSetOnce(
          data.db.documents,
          document.id,
          const DocumentsCompanion(fileName: Value('Other.pdf')),
        ),
        throwsArgumentError,
      );
      await expectLater(
        writer.fillSetOnce(
          data.db.documents,
          document.id,
          const DocumentsCompanion(createdBy: Value('someone')),
        ),
        throwsArgumentError,
      );
      await expectLater(
        writer.fillSetOnce(
          data.db.documents,
          document.id,
          const DocumentsCompanion(contentHash: Value(null)),
        ),
        throwsArgumentError,
      );
      final stored = await data.documents.getById(document.id);
      expect(stored!.contentHash, hash);
      expect(stored.fileName, 'Plan.pdf');
    });

    test("S03-7 AC13: RowWriter.update refuses to change a document's "
        'content hash once set (set once)', () async {
      await writer.fillSetOnce(
        data.db.documents,
        document.id,
        const DocumentsCompanion(contentHash: Value(hash)),
      );
      await expectLater(
        writer.update(
          data.db.documents,
          document.id,
          DocumentsCompanion(contentHash: Value('b' * 64)),
          data.stamps.stamp,
        ),
        throwsStateError,
      );
    });
  });
}
