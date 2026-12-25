// QA, Sprint 3 round 7: S03-7's schema v3 against D8 and D17, written as
// raw SQL (a CHECK holds whoever writes the row).
//
// - No shared table has a UNIQUE constraint (D8); the one UNIQUE is on
//   the local `file_states`.
// - `map_features.type` has no list CHECK (D17); `activity` keeps its list.
// - No multi-column CHECK lets a row through because one side is NULL.
// - What the CHECKs don't catch, by design or not (observations 100, 101).
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';

import 'data_test_helpers.dart';
import 'schema_v3_test.dart' show insert;

Matcher get _throwsCheck => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('CHECK constraint failed'),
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

  String nextId() => 'qa-row-${++n}';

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

  Future<void> entry(Map<String, Object?> values) => insert(db, 'log_entries', {
    'id': nextId(),
    'property_id': 'p1',
    'activity': 'habitatControl',
    'start_date': '2026-03-01',
    'end_date': '2026-03-01',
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

  Future<void> fileState(Map<String, Object?> values) => insert(
    db,
    'file_states',
    {'id': nextId(), 'file_id': nextId(), 'kind': 'photo', ...values},
  );

  Future<String> tableSql(String table) async =>
      (await db
              .customSelect(
                "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
                variables: [Variable<String>(table)],
              )
              .getSingle())
          .read<String>('sql');

  test('QA S03-7 D8: no shared table has a UNIQUE constraint or index; the '
      'only UNIQUE outside primary keys is file_states.file_id and '
      'local_settings.key, both local', () async {
    final unique = <String>[];
    for (final spec in tableRegistry.tables) {
      for (final index
          in await db
              .customSelect(
                'SELECT name, origin FROM pragma_index_list(?) WHERE "unique" = 1',
                variables: [Variable<String>(spec.name)],
              )
              .get()) {
        if (index.read<String>('origin') == 'pk') continue;
        final columns = [
          for (final c
              in await db
                  .customSelect(
                    'SELECT name FROM pragma_index_info(?)',
                    variables: [Variable<String>(index.read<String>('name'))],
                  )
                  .get())
            c.read<String>('name'),
        ];
        unique.add(
          '${spec.isShared ? 'shared' : 'local'} ${spec.name}'
          '(${columns.join(', ')})',
        );
      }
    }
    expect(
      unique,
      unorderedEquals([
        'local file_states(file_id)',
        'local local_settings(key)',
      ]),
    );
  });

  test('QA S03-7 D17: map_features.type has no list CHECK (a name from a '
      'later version is stored), and activity keeps the 7', () async {
    final sql = await tableSql('map_features');
    expect(sql, isNot(contains('"type" IN')));
    expect(sql, isNot(contains('type IN')));
    expect(sql, contains('"activity" IN'));
    await feature({'type': 'saltLick2031'});
    await feature({'type': 'deerBlind', 'activity': null});
    await expectLater(feature({'activity': 'fishing'}), _throwsCheck);
  });

  group('QA S03-7 D8: a NULL never lets a row past a CHECK over several '
      'columns', () {
    test('QA S03-7 AC9: photos', () async {
      for (final (reason, values) in [
        ('neither parent', {'log_entry_id': null}),
        ('source with no coordinates', {'location_source': 'exif'}),
        ('coordinates with no source', {'latitude': 30.0, 'longitude': -98.0}),
        (
          'accuracy with no source or coordinates',
          {'location_accuracy_m': 3.0},
        ),
        (
          'accuracy with exif',
          {
            'latitude': 30.0,
            'longitude': -98.0,
            'location_source': 'exif',
            'location_accuracy_m': 3.0,
          },
        ),
        ('only taken_at_source', {'taken_at_source': 'exif'}),
        ('only taken_at', {'taken_at': '2026-03-14T10:30:15.123Z'}),
        // SQLite stores a NaN as NULL, so it is "only one coordinate".
        (
          'latitude NaN',
          {
            'latitude': double.nan,
            'longitude': -98.0,
            'location_source': 'device',
          },
        ),
      ]) {
        await expectLater(photo(values), _throwsCheck, reason: reason);
      }
      // And the rows the CHECKs allow.
      await photo({});
      await photo({
        'latitude': 30.0,
        'longitude': -98.0,
        'location_source': 'device',
        'location_accuracy_m': 0.0,
        'taken_at': '2026-03-14T10:30:15.123Z',
        'taken_at_source': 'device',
      });
    });

    test('QA S03-7 AC10: log_entries\' logged position', () async {
      for (final (reason, values) in [
        ('no accuracy', {'logged_latitude': 30.0, 'logged_longitude': -98.0}),
        ('only accuracy', {'logged_accuracy_m': 5.0}),
        ('no longitude', {'logged_latitude': 30.0, 'logged_accuracy_m': 5.0}),
        (
          'longitude NaN',
          {
            'logged_latitude': 30.0,
            'logged_longitude': double.nan,
            'logged_accuracy_m': 5.0,
          },
        ),
        (
          'a latitude that is text',
          {
            'logged_latitude': 'north',
            'logged_longitude': -98.0,
            'logged_accuracy_m': 5.0,
          },
        ),
        ('an empty start date', {'start_date': '', 'end_date': ''}),
      ]) {
        await expectLater(entry(values), _throwsCheck, reason: reason);
      }
    });

    test('QA S03-7 AC12: file_states\' display copy', () async {
      for (final (reason, values) in [
        ('display with no size', {'has_display': 1}),
        ('a size with no display', {'display_size_bytes': 10}),
        ('display of 0 bytes', {'has_display': 1, 'display_size_bytes': 0}),
        ('display of -1 bytes', {'has_display': 1, 'display_size_bytes': -1}),
        ('upload_state empty', {'upload_state': ''}),
      ]) {
        await expectLater(fileState(values), _throwsCheck, reason: reason);
      }
      await fileState({'has_display': 1, 'display_size_bytes': 1});
    });

    test('QA S03-7 AC3 AC18 AC21: a practice with no activity, an empty '
        'code, fence or shape', () async {
      // S15-4 (2026-12-25, D102): was refused; the column is retired, so its
      // old value stays on a place that loses its activity.
      await feature({'practice_key': '', 'activity': null});
      await expectLater(feature({'geometry': ''}), _throwsCheck);
      for (final (column, value) in [
        ('boundary', ''),
        ('map_point', ''),
        ('high_fence', ''),
        ('high_fence', 'Yes'),
      ]) {
        await expectLater(
          insert(db, 'properties', {
            'id': nextId(),
            'name': 'Ranch',
            column: value,
          }),
          _throwsCheck,
          reason: '$column "$value"',
        );
      }
      for (final fips in ['', '48 01', ' 48001']) {
        await expectLater(
          insert(db, 'appraisal_accounts', {
            'id': nextId(),
            'property_id': 'p1',
            'position': 1,
            'account_number': 'R1',
            'county_fips': fips,
          }),
          _throwsCheck,
          reason: 'fips "$fips"',
        );
      }
      await expectLater(
        insert(db, 'documents', {
          'id': nextId(),
          'property_id': 'p1',
          'kind': 'receipt',
          'file_name': 'r.pdf',
          'local_path': 'x',
          'content_hash': '',
        }),
        _throwsCheck,
      );
    });
  });

  group('QA S03-7 D8: what the CHECKs let through', () {
    // Observation 100: SQLite's trim() removes only spaces, so a name of a
    // tab or a line break passes "length(trim(name)) > 0". The app's own
    // writes trim in Dart first (S03-6 AC10, S03-29), so only another
    // writer can store one.
    test('QA S03-7 AC3 AC18 AC21 (observation 100, as it is now): a name, '
        'type or number of only a tab or a line break passes the CHECK; '
        'spaces only fail', () async {
      await feature({'name': '\t'});
      await feature({'type': '\n'});
      await insert(db, 'property_owners', {
        'id': nextId(),
        'property_id': 'p1',
        'position': 1,
        'name': '\t\n',
      });
      await insert(db, 'appraisal_accounts', {
        'id': nextId(),
        'property_id': 'p1',
        'position': 1,
        'account_number': ' ',
      });
      await expectLater(feature({'name': '   '}), _throwsCheck);
    });

    // Observation 101: the tables aren't STRICT, so a value of the wrong
    // type can pass a range CHECK (text sorts after every number). The
    // same holds for every table since Sprint 1.
    test('QA S03-7 AC9 AC18 (observation 101, as it is now): text in an '
        'INTEGER column with a range CHECK passes it; a fraction passes '
        'BETWEEN 1 AND 8', () async {
      await insert(db, 'property_owners', {
        'id': nextId(),
        'property_id': 'p1',
        'position': 'first',
        'name': 'Jane Doe',
      });
      await photo({'orientation': 1.5});
      await photo({'size_bytes': 'big'});
    });
  });
}
