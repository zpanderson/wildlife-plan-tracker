// S04-2 AC3 and AC9: schema 4's names in S03-21's registry, and what the
// database itself refuses in map_symbol_choices.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart' show SqliteException;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/write/table_registry.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';

import 'data_test_helpers.dart';

Matcher _throwsCheckFailure() => throwsA(
  isA<SqliteException>().having(
    (e) => e.message,
    'message',
    contains('CHECK constraint failed'),
  ),
);

void main() {
  group('S04-2 AC3: the registry', () {
    test('S04-2 AC3: properties.address_point is shared, in the address\'s '
        'merge group with the four address parts, and keeps no history', () {
      final properties = tableRegistry['properties'];
      expect(properties.roleOf('address_point'), ColumnRole.shared);
      const group = {
        'address_street',
        'address_city',
        'address_state',
        'address_zip',
        'address_point',
      };
      for (final column in group) {
        expect(properties.groupOf(column), group, reason: column);
      }
      expect(properties.keepsHistoryOf('address_point'), isFalse);
      // The placed point and the boundary stay out of it (D22).
      expect(properties.groupOf('map_point'), isNull);
      expect(properties.groupOf('boundary'), isNull);
    });

    test('S04-2 AC3: map_symbol_choices is a shared table with its own '
        'property_id (D14); property_id and symbol are set once, picture is '
        'shared, in no merge group and with no history; its RowRule names '
        'the derived id', () {
      final choices = tableRegistry['map_symbol_choices'];
      expect(choices.isShared, isTrue);
      expect(choices.appendOnly, isFalse);
      expect(
        choices.property,
        isA<OwnPropertyColumn>().having(
          (p) => p.column,
          'column',
          'property_id',
        ),
      );
      expect(choices.roleOf('property_id'), ColumnRole.setOnce);
      expect(choices.roleOf('symbol'), ColumnRole.setOnce);
      expect(choices.roleOf('picture'), ColumnRole.shared);
      expect(choices.columns.keys.toSet(), {
        'id',
        'created_at',
        'created_by',
        'updated_at',
        'updated_by',
        'deleted_at',
        'property_id',
        'symbol',
        'picture',
      });
      // One field changes (D27).
      expect(choices.columnsWith(ColumnRole.shared).toSet(), {
        'updated_at',
        'updated_by',
        'deleted_at',
        'picture',
      });
      expect(choices.groups, isEmpty);
      expect(choices.groupOf('picture'), isNull);
      expect(choices.hasHistory, isFalse);
      expect(choices.history, isFalse);
      expect(choices.historyOnInsert, isFalse);
      expect(choices.rules, hasLength(1));
      final rule = choices.rules.single;
      expect(rule.columns, containsAll(['property_id', 'symbol']));
      expect(rule.rule, contains('mapSymbolChoiceId'));
      expect(
        rule.rule,
        contains('derivedId([map_symbol_choices, property_id, symbol])'),
      );
    });

    test('S04-2 AC3: every table and column of the schema is listed (the '
        'registry test), map_symbol_choices included', () async {
      final db = TestData();
      addTearDown(db.close);
      final columns = {
        for (final table in db.db.allTables)
          table.actualTableName: {for (final c in table.$columns) c.name},
      };
      expect(columns['map_symbol_choices'], isNotNull);
      for (final MapEntry(key: table, value: names) in columns.entries) {
        expect(tableRegistry.lookup(table), isNotNull, reason: table);
        expect(tableRegistry[table].columns.keys.toSet(), names, reason: table);
      }
    });
  });

  group('S04-2 AC9: what map_symbol_choices refuses', () {
    late TestData data;
    late String propertyId;

    setUp(() async {
      data = TestData();
      propertyId = (await data.property()).id;
    });
    tearDown(() => data.close());

    Future<MapSymbolChoice> insert(String symbol, String? picture) =>
        data.writer.insert(
          data.db.mapSymbolChoices,
          MapSymbolChoicesCompanion(
            id: Value(mapSymbolChoiceId(propertyId, symbol)),
            propertyId: Value(propertyId),
            symbol: Value(symbol),
            picture: Value(picture),
          ),
          data.stamps.stamp,
        );

    Future<void> rawInsert(String id, String symbol, String? picture) =>
        data.db.customStatement(
          'INSERT INTO map_symbol_choices (id, created_at, created_by, '
          'updated_at, updated_by, property_id, symbol, picture) '
          "VALUES (?, '2026-12-03T10:00:00.000Z', 'u', "
          "'2026-12-03T10:00:00.000Z', 'u', ?, ?, ?)",
          [id, propertyId, symbol, picture],
        );

    test(
      'S04-2 AC9: a symbol that is empty or only spaces is refused',
      () async {
        for (final (i, symbol) in ['', ' ', '   '].indexed) {
          await expectLater(
            rawInsert('raw-$i', symbol, null),
            _throwsCheckFailure(),
            reason: '"$symbol"',
          );
        }
        // Through the write path too.
        await expectLater(insert('  ', null), _throwsCheckFailure());
        expect(await data.db.select(data.db.mapSymbolChoices).get(), isEmpty);
      },
    );

    test('S04-2 AC9: a picture that is empty or only spaces is refused; '
        'null is accepted', () async {
      for (final (i, picture) in ['', ' ', '   '].indexed) {
        await expectLater(
          rawInsert('raw-$i', 'feeder', picture),
          _throwsCheckFailure(),
          reason: '"$picture"',
        );
      }
      final row = await insert('feeder', null);
      expect(row.picture, isNull);
      expect(row.symbol, 'feeder');
    });

    test('S04-2 AC9, D17: a symbol name and a picture id no build knows are '
        'accepted (no list CHECK), so an older build can hold a newer one\'s '
        'rows', () async {
      final row = await insert('someNewType', 'game-icons:not-yet');
      expect(row.symbol, 'someNewType');
      expect(row.picture, 'game-icons:not-yet');
      expect(row.id, mapSymbolChoiceId(propertyId, 'someNewType'));
      await rawInsert('raw-1', 'anotherNewType', 'mdi:some-future-icon');
      expect(
        await data.db.select(data.db.mapSymbolChoices).get(),
        hasLength(2),
      );
    });

    test('S04-2 AC9: property_id is a foreign key to properties', () async {
      await expectLater(
        data.db.customStatement(
          'INSERT INTO map_symbol_choices (id, created_at, created_by, '
          'updated_at, updated_by, property_id, symbol) '
          "VALUES ('x', '2026-12-03T10:00:00.000Z', 'u', "
          "'2026-12-03T10:00:00.000Z', 'u', 'no-such-property', 'feeder')",
        ),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('FOREIGN KEY constraint failed'),
          ),
        ),
      );
    });
  });
}
