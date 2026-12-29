// S03-7 AC1, AC3, AC9, AC10, AC12, AC18 and AC21: the version 3 schema on a
// new database, and its CHECK constraints, written as raw SQL (D8: they
// hold whoever writes the row).
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';

import 'data_test_helpers.dart';

const _common = {
  'id',
  'created_at',
  'created_by',
  'updated_at',
  'updated_by',
  'deleted_at',
};

Matcher get _throwsCheck => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('CHECK constraint failed'),
  ),
);

Matcher get _throwsForeignKey => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('FOREIGN KEY constraint failed'),
  ),
);

Matcher get _throwsUnique => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('UNIQUE constraint failed'),
  ),
);

Matcher get _throwsNotNull => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('NOT NULL constraint failed'),
  ),
);

const _hash =
    '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';
const _point = '{"type":"Point","coordinates":[-98.675413,30.751024]}';

void main() {
  late TestData data;
  late AppDatabase db;
  var n = 0;

  setUp(() async {
    data = TestData();
    db = data.db;
    n = 0;
    await insert(db, 'properties', {'id': 'p1', 'name': 'Home Ranch'});
    await insert(db, 'properties', {'id': 'p2', 'name': 'Other Ranch'});
    await insert(db, 'log_entries', {
      'id': 'e1',
      'property_id': 'p1',
      'activity': 'habitatControl',
      'start_date': '2026-03-01',
      'end_date': '2026-03-01',
    });
    await insert(db, 'map_features', {
      'id': 'f1',
      'property_id': 'p1',
      'type': 'feeder',
      'geometry': _point,
      'name': 'Feeder 1',
    });
  });
  tearDown(() => data.close());

  Future<Map<String, Map<String, Object?>>> columnsOf(String table) async => {
    for (final row in await db.customSelect('PRAGMA table_info($table)').get())
      row.read<String>('name'): row.data,
  };

  Future<Set<String>> indexesOf(String table) async => {
    for (final row
        in await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' "
              "AND tbl_name = '$table' AND name NOT LIKE 'sqlite_%'",
            )
            .get())
      row.read<String>('name'),
  };

  Future<List<String>> indexColumns(String index) async => [
    for (final row in await db.customSelect('PRAGMA index_info($index)').get())
      row.read<String>('name'),
  ];

  Future<Map<String, String>> foreignKeysOf(String table) async => {
    for (final row
        in await db.customSelect('PRAGMA foreign_key_list($table)').get())
      row.read<String>('from'): row.read<String>('table'),
  };

  String nextId() => 'row-${++n}';

  Future<void> photo(Map<String, Object?> values) => insert(db, 'photos', {
    'id': nextId(),
    'property_id': 'p1',
    'log_entry_id': 'e1',
    'position': 1,
    'origin': 'camera',
    'file_name': 'IMG_0001.jpg',
    'mime_type': 'image/jpeg',
    'size_bytes': 1000,
    'content_hash': _hash,
    'include_in_report': 1,
    ...values,
  });

  Future<void> feature(Map<String, Object?> values) =>
      insert(db, 'map_features', {
        'id': nextId(),
        'property_id': 'p1',
        'type': 'feeder',
        'geometry': _point,
        'name': 'Feeder',
        ...values,
      });

  Future<void> entry(Map<String, Object?> values) => insert(db, 'log_entries', {
    'id': nextId(),
    'property_id': 'p1',
    'activity': 'habitatControl',
    'start_date': '2026-03-01',
    'end_date': '2026-03-01',
    ...values,
  });

  Future<void> fileState(Map<String, Object?> values) => insert(
    db,
    'file_states',
    {'id': nextId(), 'file_id': nextId(), 'kind': 'photo', ...values},
  );

  Future<void> owner(Map<String, Object?> values) =>
      insert(db, 'property_owners', {
        'id': nextId(),
        'property_id': 'p1',
        'position': 1,
        'name': 'Jane Doe',
        ...values,
      });

  Future<void> account(Map<String, Object?> values) =>
      insert(db, 'appraisal_accounts', {
        'id': nextId(),
        'property_id': 'p1',
        'position': 1,
        'account_number': 'R12345',
        ...values,
      });

  group('S03-7 AC1: a new database', () {
    test('S03-7 AC1: schemaVersion is 3, map_features and entry_features have '
        'their columns, and entry_features is indexed on both ids', () async {
      // S04-2: the latest version is 4. S05-1 (2026-12-05): the latest version is 5.
      // S06-1 (2026-12-08): the latest version is 6. S07-1 (2026-12-12): 7.
      // S17-1 (2026-12-29): now 10.
      expect(db.schemaVersion, 10);
      expect((await columnsOf('map_features')).keys.toSet(), {
        ..._common,
        'property_id',
        'type',
        'geometry',
        'name',
        'notes',
        'activity',
        'practice_key',
      });
      expect(await foreignKeysOf('map_features'), {
        'property_id': 'properties',
      });
      expect(await indexColumns('map_features_property'), ['property_id']);
      expect((await columnsOf('entry_features')).keys.toSet(), {
        ..._common,
        'property_id',
        'log_entry_id',
        'map_feature_id',
      });
      expect(await foreignKeysOf('entry_features'), {
        'property_id': 'properties',
        'log_entry_id': 'log_entries',
        'map_feature_id': 'map_features',
      });
      expect(await indexesOf('entry_features'), {
        'entry_features_entry',
        'entry_features_feature',
      });
      expect(await indexColumns('entry_features_entry'), ['log_entry_id']);
      expect(await indexColumns('entry_features_feature'), ['map_feature_id']);
    });

    test('S03-7 AC1: log_entries has the logged position and no '
        'map_feature_id; properties has boundary', () async {
      final entries = await columnsOf('log_entries');
      expect(
        entries.keys,
        containsAll([
          'logged_latitude',
          'logged_longitude',
          'logged_accuracy_m',
        ]),
      );
      expect(entries.keys, isNot(contains('map_feature_id')));
      for (final c in [
        'logged_latitude',
        'logged_longitude',
        'logged_accuracy_m',
      ]) {
        expect(entries[c]!['type'], 'REAL', reason: c);
        expect(entries[c]!['notnull'], 0, reason: c);
      }
      final properties = await columnsOf('properties');
      expect(properties['boundary']!['type'], 'TEXT');
      expect(properties['boundary']!['notnull'], 0);
    });

    test('S03-7 AC1: photos has the columns in the notes and none of the '
        'per-phone ones', () async {
      final columns = (await columnsOf('photos')).keys.toSet();
      expect(columns, {
        ..._common,
        'property_id',
        'log_entry_id',
        'map_feature_id',
        'position',
        'origin',
        'file_name',
        'mime_type',
        'size_bytes',
        'width',
        'height',
        'orientation',
        'content_hash',
        'taken_at',
        'taken_at_source',
        'latitude',
        'longitude',
        'location_source',
        'location_accuracy_m',
        'caption',
        'include_in_report',
        'drive_file_id',
      });
      for (final gone in [
        'upload_state',
        'gallery_copy',
        'original_path',
        'display_path',
        'display_size_bytes',
      ]) {
        expect(columns, isNot(contains(gone)));
      }
      expect(await foreignKeysOf('photos'), {
        'property_id': 'properties',
        'log_entry_id': 'log_entries',
        'map_feature_id': 'map_features',
      });
      expect(await indexColumns('photos_entry_position'), [
        'log_entry_id',
        'position',
      ]);
      expect(await indexColumns('photos_feature_position'), [
        'map_feature_id',
        'position',
      ]);
      expect(await indexColumns('photos_property'), ['property_id']);
    });

    test('S03-7 AC1: the local file_states has the columns in the notes, '
        'and changes has device_id, seq and property_id', () async {
      expect((await columnsOf('file_states')).keys.toSet(), {
        ..._common,
        'file_id',
        'kind',
        'has_original',
        'has_display',
        'display_size_bytes',
        'upload_state',
        'gallery_copy',
      });
      final changes = await columnsOf('changes');
      expect(changes['device_id']!['type'], 'TEXT');
      expect(changes['seq']!['type'], 'INTEGER');
      expect(changes['property_id']!['type'], 'TEXT');
      for (final c in ['device_id', 'seq', 'property_id']) {
        expect(changes[c]!['notnull'], 0, reason: c);
      }
    });

    test('S03-7 AC1: documents.log_entry_id is a foreign key to log_entries, '
        'and documents has content_hash and no gallery_copy', () async {
      expect(await foreignKeysOf('documents'), {
        'property_id': 'properties',
        'log_entry_id': 'log_entries',
      });
      final columns = await columnsOf('documents');
      expect(columns.keys, contains('content_hash'));
      expect(columns.keys, isNot(contains('gallery_copy')));
    });
  });

  group('S03-7 AC3: map_features CHECKs', () {
    test('S03-7 AC3: an activity outside the 7 fails', () async {
      await expectLater(feature({'activity': 'fishing'}), _throwsCheck);
    });

    test('S03-7 AC3: an empty or spaces-only name or type fails', () async {
      for (final blank in ['', '   ']) {
        await expectLater(feature({'name': blank}), _throwsCheck);
        await expectLater(feature({'type': blank}), _throwsCheck);
      }
    });

    // S15-4 (2026-12-25, D102): was refused. The column is retired with its
    // old values, so a place that has one must be able to lose its activity.
    test('S03-7 AC3, S15-4: a practice_key with no activity is '
        'stored', () async {
      await feature({'practice_key': 'pk-1'});
      await feature({'practice_key': 'pk-1', 'activity': 'supplementalFood'});
    });

    test("S03-7 AC3: a geometry that isn't JSON fails", () async {
      await expectLater(feature({'geometry': 'not json'}), _throwsCheck);
      await expectLater(feature({'geometry': ''}), _throwsCheck);
    });

    test(
      "S03-7 AC3: a type the app doesn't know, or no activity, is stored",
      () async {
        await feature({'type': 'pond', 'activity': null});
        await feature({
          'type': 'feeder',
          // JSON, but not a shape this version reads (D16): stored.
          'geometry': '{"type":"GeometryCollection","geometries":[]}',
        });
        expect(await data.rawCount('map_features'), 3);
      },
    );
  });

  group('S03-7 AC9: photos and documents CHECKs', () {
    test('S03-7 AC9: a valid photo on an entry, and one on a feature, are '
        'stored', () async {
      await photo({});
      await photo({
        'log_entry_id': null,
        'map_feature_id': 'f1',
        'origin': 'gallery',
        'mime_type': 'image/heic',
        'taken_at': '2026-03-01T15:00:00.000Z',
        'taken_at_source': 'exif',
        'latitude': 90.0,
        'longitude': -180.0,
        'location_source': 'exif',
      });
      await photo({
        'latitude': 30.5,
        'longitude': -98.5,
        'location_source': 'device',
        'location_accuracy_m': 4.5,
        'orientation': 8,
      });
      expect(await data.rawCount('photos'), 3);
    });

    test('S03-7 AC9: both or neither of log_entry_id and map_feature_id '
        'fails', () async {
      await expectLater(photo({'map_feature_id': 'f1'}), _throwsCheck);
      await expectLater(photo({'log_entry_id': null}), _throwsCheck);
    });

    test(
      'S03-7 AC9: position 0, orientation 0 or 9, or size_bytes 0 fails',
      () async {
        await expectLater(photo({'position': 0}), _throwsCheck);
        await expectLater(photo({'orientation': 0}), _throwsCheck);
        await expectLater(photo({'orientation': 9}), _throwsCheck);
        await expectLater(photo({'size_bytes': 0}), _throwsCheck);
      },
    );

    test('S03-7 AC9: mime_type image/gif or origin scanner fails', () async {
      await expectLater(photo({'mime_type': 'image/gif'}), _throwsCheck);
      await expectLater(photo({'origin': 'scanner'}), _throwsCheck);
    });

    test('S03-7 AC9: only one of latitude and longitude, latitude 90.5 or '
        'longitude -180.5 fails', () async {
      await expectLater(
        photo({'latitude': 30.5, 'location_source': 'exif'}),
        _throwsCheck,
      );
      await expectLater(
        photo({'longitude': -98.5, 'location_source': 'exif'}),
        _throwsCheck,
      );
      await expectLater(
        photo({
          'latitude': 90.5,
          'longitude': -98.5,
          'location_source': 'exif',
        }),
        _throwsCheck,
      );
      await expectLater(
        photo({
          'latitude': 30.5,
          'longitude': -180.5,
          'location_source': 'exif',
        }),
        _throwsCheck,
      );
    });

    test('S03-7 AC9: location_source without coordinates or left out with '
        'them, or an accuracy with source exif, fails', () async {
      await expectLater(photo({'location_source': 'device'}), _throwsCheck);
      // An accuracy with no position at all.
      await expectLater(photo({'location_accuracy_m': 5.0}), _throwsCheck);
      await expectLater(
        photo({'latitude': 30.5, 'longitude': -98.5}),
        _throwsCheck,
      );
      await expectLater(
        photo({
          'latitude': 30.5,
          'longitude': -98.5,
          'location_source': 'exif',
          'location_accuracy_m': 5.0,
        }),
        _throwsCheck,
      );
    });

    test('S03-7 AC9: only one of taken_at and taken_at_source fails', () async {
      await expectLater(
        photo({'taken_at': '2026-03-01T15:00:00.000Z'}),
        _throwsCheck,
      );
      await expectLater(photo({'taken_at_source': 'device'}), _throwsCheck);
    });

    test("S03-7 AC9: a content_hash that isn't 64 characters, or a missing "
        'origin, fails', () async {
      await expectLater(photo({'content_hash': 'abc'}), _throwsCheck);
      await expectLater(photo({'content_hash': '${_hash}0'}), _throwsCheck);
      await expectLater(photo({'origin': null}), _throwsNotNull);
    });

    test('S03-7 AC9: a document whose log_entry_id names no entry, or whose '
        "content_hash is set but isn't 64 characters, fails; one with no "
        'content_hash passes', () async {
      Future<void> document(Map<String, Object?> values) =>
          insert(db, 'documents', {
            'id': nextId(),
            'property_id': 'p1',
            'kind': 'receipt',
            'file_name': 'Receipt.pdf',
            'local_path': 'documents/p1/x.pdf',
            ...values,
          });
      await expectLater(
        document({'log_entry_id': 'no-such-entry'}),
        _throwsForeignKey,
      );
      await expectLater(document({'content_hash': 'abc'}), _throwsCheck);
      await document({'log_entry_id': 'e1'});
      await document({'content_hash': _hash});
      expect(await data.rawCount('documents'), 2);
    });
  });

  group('S03-7 AC10: log_entries CHECKs', () {
    test('S03-7 AC10: all three logged columns null, or all three set, '
        'passes', () async {
      await entry({});
      await entry({
        'logged_latitude': 30.751024,
        'logged_longitude': -98.675413,
        'logged_accuracy_m': 0.0,
      });
      await entry({
        'logged_latitude': -90.0,
        'logged_longitude': 180.0,
        'logged_accuracy_m': 12.5,
      });
    });

    test('S03-7 AC10: only one of latitude and longitude, latitude 90.5, '
        'longitude -180.5, a negative accuracy, or an accuracy without '
        'coordinates fails', () async {
      for (final values in [
        {'logged_latitude': 30.5, 'logged_accuracy_m': 5.0},
        {'logged_longitude': -98.5, 'logged_accuracy_m': 5.0},
        {
          'logged_latitude': 90.5,
          'logged_longitude': -98.5,
          'logged_accuracy_m': 5.0,
        },
        {
          'logged_latitude': 30.5,
          'logged_longitude': -180.5,
          'logged_accuracy_m': 5.0,
        },
        {
          'logged_latitude': 30.5,
          'logged_longitude': -98.5,
          'logged_accuracy_m': -0.1,
        },
        {'logged_accuracy_m': 5.0},
      ]) {
        await expectLater(entry(values), _throwsCheck, reason: '$values');
      }
    });

    test('S03-7 AC10: start_date and end_date must be YYYY-MM-DD: '
        '2026-07-15 passes; 2026-7-15, 2026-07-15T00:00 and an empty string '
        'fail', () async {
      await entry({'start_date': '2026-07-15', 'end_date': '2026-07-15'});
      for (final bad in ['2026-7-15', '2026-07-15T00:00', '']) {
        await expectLater(
          entry({'start_date': bad, 'end_date': '2026-07-15'}),
          _throwsCheck,
          reason: 'start $bad',
        );
        await expectLater(
          entry({'start_date': '2026-07-15', 'end_date': bad}),
          _throwsCheck,
          reason: 'end $bad',
        );
      }
    });
  });

  group('S03-7 AC12: file_states', () {
    test('S03-7 AC12: a second row for the same file_id fails', () async {
      await fileState({'file_id': 'file-1'});
      await expectLater(fileState({'file_id': 'file-1'}), _throwsUnique);
    });

    // S06-1 AC3 (2026-12-08): from schema 6 the kind's CHECK is "not
    // blank" (D17), so a kind outside photo and document is stored and a
    // blank one fails (migration_v5_to_v6_test.dart has the rest).
    test('S03-7 AC12: a blank kind, upload_state sent, '
        'gallery_copy maybe, a display size without has_display, or '
        'has_display without a display size above 0, fails', () async {
      for (final values in <Map<String, Object?>>[
        {'kind': ' '},
        {'upload_state': 'sent'},
        {'gallery_copy': 'maybe'},
        {'display_size_bytes': 1000},
        {'has_display': 1},
        {'has_display': 1, 'display_size_bytes': 0},
      ]) {
        await expectLater(fileState(values), _throwsCheck, reason: '$values');
      }
    });

    test('S03-7 AC12: valid rows are stored, and one written without '
        'upload_state has none', () async {
      await fileState({
        'file_id': 'file-1',
        'kind': 'document',
        'has_original': 1,
      });
      await fileState({
        'file_id': 'file-2',
        'has_original': 1,
        'has_display': 1,
        'display_size_bytes': 250000,
        'upload_state': 'queued',
        'gallery_copy': 'saved',
      });
      await fileState({'file_id': 'file-3', 'upload_state': 'uploaded'});
      final row = await (db.select(
        db.fileStates,
      )..where((f) => f.fileId.equals('file-1'))).getSingle();
      expect(row.uploadState, isNull);
      expect(row.hasDisplay, isFalse);
      expect(row.galleryCopy, isNull);
    });
  });

  group('S03-7 AC18: property details and owners', () {
    test('S03-7 AC18: properties has the new columns, all nullable but '
        'additional_counties, NOT NULL with the default []', () async {
      final columns = await columnsOf('properties');
      for (final c in [
        'location_description',
        'legal_description',
        'high_fence',
        'high_fence_note',
        'address_street',
        'address_city',
        'address_state',
        'address_zip',
        'map_point',
      ]) {
        expect(columns[c], isNotNull, reason: c);
        expect(columns[c]!['notnull'], 0, reason: c);
      }
      expect(columns['additional_counties']!['notnull'], 1);
      expect(columns['additional_counties']!['dflt_value'], "'[]'");
      final row = await db
          .customSelect(
            "SELECT additional_counties FROM properties WHERE id = 'p1'",
          )
          .getSingle();
      expect(row.read<String>('additional_counties'), '[]');
    });

    test('S03-7 AC18: property_owners has its columns and an index on '
        'property_id', () async {
      expect((await columnsOf('property_owners')).keys.toSet(), {
        ..._common,
        'property_id',
        'position',
        'name',
        'mailing_street',
        'mailing_city',
        'mailing_state',
        'mailing_zip',
        'phone',
      });
      expect(await indexColumns('property_owners_property'), ['property_id']);
    });

    test('S03-7 AC18: high_fence outside yes, no and partial, or an owner '
        'with an empty or spaces-only name, position 0 or a property_id '
        'that names no property, fails', () async {
      await expectLater(
        db.customStatement(
          "UPDATE properties SET high_fence = 'maybe' WHERE id = 'p1'",
        ),
        _throwsCheck,
      );
      for (final value in ['yes', 'no', 'partial']) {
        await db.customStatement(
          'UPDATE properties SET high_fence = ? WHERE id = ?',
          [value, 'p1'],
        );
      }
      await expectLater(owner({'name': ''}), _throwsCheck);
      await expectLater(owner({'name': '   '}), _throwsCheck);
      await expectLater(owner({'position': 0}), _throwsCheck);
      await expectLater(owner({'property_id': 'nope'}), _throwsForeignKey);
    });

    test('S03-7 AC18: a property with high_fence_note and no high_fence, and '
        'an owner with mailing_state ZZ and mailing_zip 1, are stored: '
        "formats are the forms' rules, not CHECKs (D8)", () async {
      await db.customStatement(
        'UPDATE properties SET high_fence = NULL, high_fence_note = ? '
        'WHERE id = ?',
        ['Partly fenced on the north side', 'p1'],
      );
      await owner({'mailing_state': 'ZZ', 'mailing_zip': '1'});
      expect(await data.rawCount('property_owners'), 1);
    });

    test("S03-7 AC18: a map_point or boundary that isn't JSON fails "
        '(json_valid, as for map_features.geometry)', () async {
      await expectLater(
        db.customStatement(
          "UPDATE properties SET map_point = 'x' WHERE id = 'p1'",
        ),
        _throwsCheck,
      );
      await expectLater(
        db.customStatement(
          "UPDATE properties SET boundary = 'x' WHERE id = 'p1'",
        ),
        _throwsCheck,
      );
      await db.customStatement(
        'UPDATE properties SET map_point = ? WHERE id = ?',
        [_point, 'p1'],
      );
    });
  });

  group('S03-7 AC21: appraisal_accounts', () {
    test('S03-7 AC21: appraisal_accounts has its columns and an index on '
        'property_id', () async {
      expect((await columnsOf('appraisal_accounts')).keys.toSet(), {
        ..._common,
        'property_id',
        'position',
        'account_number',
        'county_fips',
      });
      expect(await indexColumns('appraisal_accounts_property'), [
        'property_id',
      ]);
    });

    test('S03-7 AC21: an empty or spaces-only number, position 0, a '
        "property_id that names no property, or a county_fips that isn't 48 "
        'and 3 digits fails', () async {
      await expectLater(account({'account_number': ''}), _throwsCheck);
      await expectLater(account({'account_number': '  '}), _throwsCheck);
      await expectLater(account({'position': 0}), _throwsCheck);
      await expectLater(account({'property_id': 'nope'}), _throwsForeignKey);
      for (final fips in ['4829', '12345', '48ABC']) {
        await expectLater(
          account({'county_fips': fips}),
          _throwsCheck,
          reason: fips,
        );
      }
    });

    test('S03-7 AC21: no county, a code the directory lacks (48999), R#1, a '
        '31-character number, and a repeat of number and county are stored '
        "(the form's and repository's rules, D8)", () async {
      await account({'county_fips': null});
      await account({'county_fips': '48999'});
      await account({'account_number': 'R#1', 'county_fips': '48299'});
      await account({'account_number': 'A' * 31, 'county_fips': '48299'});
      await account({'account_number': 'R1', 'county_fips': '48299'});
      await account({'account_number': 'R1', 'county_fips': '48299'});
      expect(await data.rawCount('appraisal_accounts'), 6);
    });
  });
}

/// Inserts [values] into [table] with raw SQL, adding the common columns'
/// stamps.
Future<void> insert(AppDatabase db, String table, Map<String, Object?> values) {
  final row = {
    'created_at': '2026-03-14T10:30:15.123Z',
    'created_by': 'user-1',
    'updated_at': '2026-03-14T10:30:15.123Z',
    'updated_by': 'user-1',
    ...values,
  };
  return db.customStatement(
    'INSERT INTO $table (${row.keys.join(', ')}) '
    'VALUES (${List.filled(row.length, '?').join(', ')})',
    row.values.toList(),
  );
}
