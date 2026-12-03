// QA, Sprint 4 round 2: S04-2 AC9, the developer's flag that SQLite's
// trim() strips spaces only. These pin what the database does today, so a
// later change to the CHECKs (a migration) or to the write path is
// deliberate. The CHECKs are a backstop (D8): S04-9's repository is where
// a blank symbol or picture is refused for every writer of this app.
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late String propertyId;

  setUp(() async {
    data = TestData();
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  Future<void> choice(String id, String symbol, String? picture) =>
      data.db.customStatement(
        'INSERT INTO map_symbol_choices (id, created_at, created_by, '
        'updated_at, updated_by, property_id, symbol, picture) '
        "VALUES (?, '2026-12-03T10:00:00.000Z', 'u', "
        "'2026-12-03T10:00:00.000Z', 'u', ?, ?, ?)",
        [id, propertyId, symbol, picture],
      );

  Future<void> feature(String id, String type, String name) =>
      data.db.customStatement(
        'INSERT INTO map_features (id, created_at, created_by, updated_at, '
        'updated_by, property_id, type, geometry, name) '
        "VALUES (?, '2026-12-03T10:00:00.000Z', 'u', "
        "'2026-12-03T10:00:00.000Z', 'u', ?, ?, ?, ?)",
        [
          id,
          propertyId,
          type,
          '{"type":"Point","coordinates":[-98.6,30.7]}',
          name,
        ],
      );

  test('QA S04-2 AC9 (today): a symbol or picture of only tabs, newlines or '
      'a no-break space passes the CHECK as the story writes it '
      '(length(trim(x)) > 0 strips spaces only), as map_features\' type and '
      'name CHECKs (S03-7) do; only spaces are refused', () async {
    for (final (i, blank) in ['\t', '\n', ' \t ', ' '].indexed) {
      await choice('s$i', blank, null);
      await choice('q$i', 'feeder$i', blank);
      await feature('f$i', blank, blank);
    }
    for (final (i, spaces) in ['', ' ', '  '].indexed) {
      await expectLater(
        choice('x$i', spaces, null),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        feature('y$i', spaces, 'Name'),
        throwsA(isA<SqliteException>()),
      );
    }
    expect(await data.db.select(data.db.mapSymbolChoices).get(), hasLength(8));
  });
}
