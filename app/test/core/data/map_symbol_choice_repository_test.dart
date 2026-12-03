// S04-9 AC1 to AC4 and AC8: a property's own map icons in
// `map_symbol_choices`, through `MapSymbolChoiceRepository` (D26, D27;
// design 4.6).
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

import 'data_test_helpers.dart';

const barrel = 'game-icons:barrel';
const silo = 'game-icons:round-silo';
const wolf = 'game-icons:wolf-head';

/// A row as another phone or a newer version could leave it, below the
/// repository's checks.
Future<MapSymbolChoice> seed(
  TestData data,
  String propertyId,
  String symbol,
  String? picture, {
  String? id,
}) => data.writer.insert(
  data.db.mapSymbolChoices,
  MapSymbolChoicesCompanion(
    id: Value(id ?? mapSymbolChoiceId(propertyId, symbol)),
    propertyId: Value(propertyId),
    symbol: Value(symbol),
    picture: Value(picture),
  ),
  data.stamps.stamp,
);

/// Every change the repository reports (D5): what reaches sync and
/// history.
class RecordingSink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  late RecordingSink sink;
  late TestData data;
  late MapSymbolChoiceRepository choices;
  late String propertyId;

  MapSymbolChoiceRepository repositoryOn(TestData data, [ChangeSink? to]) =>
      MapSymbolChoiceRepository(
        data.db,
        clock: data.stamps.clock,
        currentUserId: data.stamps.currentUserId,
        changeSink: to,
      );

  Future<List<MapSymbolChoice>> rows([TestData? on]) {
    final db = (on ?? data).db;
    return db.select(db.mapSymbolChoices).get();
  }

  /// How many changes were reported.
  Future<int> changes() async => sink.changes.length;

  setUp(() async {
    data = TestData();
    sink = RecordingSink();
    choices = repositoryOn(data, sink);
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  group('S04-9 AC1: setPicture', () {
    test('S04-9 AC1: the first choice inserts one row with the derived id, '
        "the property, the symbol's name and the picture, stamped with the "
        'actor', () async {
      data.stamps.user = 'user-a';
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      final row = (await rows()).single;
      expect(row.id, mapSymbolChoiceId(propertyId, 'feeder'));
      expect(row.propertyId, propertyId);
      expect(row.symbol, 'feeder');
      expect(row.picture, barrel);
      expect(row.createdBy, 'user-a');
      expect(row.updatedBy, 'user-a');
      expect(row.createdAt, data.stamps.stamp.at);
      expect(row.updatedAt, data.stamps.stamp.at);
      expect(row.deletedAt, isNull);
    });

    test(
      'S04-9 AC1: a second choice changes only picture and updated_*',
      () async {
        await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
        final first = (await rows()).single;
        data.stamps
          ..advance(const Duration(minutes: 5))
          ..user = 'user-b';
        await choices.setPicture(propertyId, MapSymbol.feeder, silo);
        final second = (await rows()).single;
        expect(second.id, first.id);
        expect(second.picture, silo);
        expect(second.propertyId, first.propertyId);
        expect(second.symbol, first.symbol);
        expect(second.createdAt, first.createdAt);
        expect(second.createdBy, first.createdBy);
        expect(second.updatedAt, data.stamps.stamp.at);
        expect(second.updatedBy, 'user-b');
        expect(second.deletedAt, isNull);
      },
    );

    test(
      'S04-9 AC1: the value already stored writes and stamps nothing',
      () async {
        await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
        final before = (await rows()).single;
        final changesBefore = await changes();
        data.stamps
          ..advance(const Duration(minutes: 5))
          ..user = 'user-b';
        await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
        final after = (await rows()).single;
        expect(after, before);
        expect(await changes(), changesBefore);
      },
    );

    test('S04-9 AC1: null ("Reset to default") sets picture to null and '
        'keeps the row live', () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      data.stamps.advance(const Duration(minutes: 5));
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      final row = (await rows()).single;
      expect(row.picture, isNull);
      expect(row.deletedAt, isNull);
      expect(row.updatedAt, data.stamps.stamp.at);
      expect(await choices.getChoices(propertyId), SymbolChoices.none);
    });

    test("S04-9 AC1: the symbol's default id is stored as null, the same "
        'write as a reset', () async {
      final defaultId = defaultPictureOf(MapSymbol.feeder).id;
      // With no row: nothing, as a reset.
      await choices.setPicture(propertyId, MapSymbol.feeder, defaultId);
      expect(await rows(), isEmpty);
      // With a row: null, as a reset.
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      data.stamps.advance(const Duration(minutes: 5));
      await choices.setPicture(propertyId, MapSymbol.feeder, defaultId);
      final row = (await rows()).single;
      expect(row.picture, isNull);
      expect(row.deletedAt, isNull);
      expect(row.updatedAt, data.stamps.stamp.at);
    });

    test('S04-9 AC1: a reset with no row writes nothing', () async {
      final changesBefore = await changes();
      await choices.setPicture(propertyId, MapSymbol.gate, null);
      expect(await rows(), isEmpty);
      expect(await changes(), changesBefore);
    });

    test('S04-9 AC1: a reset of a row already at null writes and stamps '
        'nothing', () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      final before = (await rows()).single;
      final changesBefore = await changes();
      data.stamps.advance(const Duration(minutes: 5));
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      expect((await rows()).single, before);
      expect(await changes(), changesBefore);
    });

    test('S04-9 AC1: a choice after a reset reuses the row', () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      await choices.setPicture(propertyId, MapSymbol.feeder, silo);
      final row = (await rows()).single;
      expect(row.id, mapSymbolChoiceId(propertyId, 'feeder'));
      expect(row.picture, silo);
    });
  });

  group('S04-9 AC2: strict writing', () {
    for (final bad in [
      'game-icons:no-such-picture',
      'barrel',
      '',
      '   ',
      '\t\t',
      ' game-icons:barrel',
    ]) {
      test(
        'S04-9 AC2: "${bad.replaceAll('\t', r'\t')}" throws an ArgumentError and '
        'writes nothing',
        () async {
          await choices.setPicture(propertyId, MapSymbol.gate, wolf);
          final before = await rows();
          final changesBefore = await changes();
          await expectLater(
            choices.setPicture(propertyId, MapSymbol.feeder, bad),
            throwsArgumentError,
          );
          await expectLater(
            choices.setPicture(propertyId, MapSymbol.gate, bad),
            throwsArgumentError,
          );
          expect(await rows(), before);
          expect(await changes(), changesBefore);
        },
      );
    }

    test('S04-9 AC2: a missing property throws a StateError, as '
        'PropertyRepository does, and writes nothing', () async {
      final changesBefore = await changes();
      await expectLater(
        choices.setPicture('no-such-property', MapSymbol.feeder, barrel),
        throwsStateError,
      );
      await expectLater(
        () => data.properties.update(
          'no-such-property',
          PropertyFields(name: 'x'),
        ),
        throwsStateError,
      );
      expect(await rows(), isEmpty);
      expect(await changes(), changesBefore);
    });

    test('S04-9 AC2: a deleted property throws a StateError and writes '
        'nothing, a choice or a reset', () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await data.writer.softDelete(
        data.db.properties,
        propertyId,
        data.stamps.stamp,
      );
      final before = await rows();
      final changesBefore = await changes();
      await expectLater(
        choices.setPicture(propertyId, MapSymbol.feeder, silo),
        throwsStateError,
      );
      await expectLater(
        choices.setPicture(propertyId, MapSymbol.feeder, null),
        throwsStateError,
      );
      await expectLater(
        choices.setPicture(propertyId, MapSymbol.gate, wolf),
        throwsStateError,
      );
      expect(await rows(), before);
      expect(await changes(), changesBefore);
    });

    test('S04-9 AC2: each write is reported to the change sink as a change '
        "of map_symbol_choices' picture (it goes through RowWriter)", () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await choices.setPicture(propertyId, MapSymbol.feeder, silo);
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      final id = mapSymbolChoiceId(propertyId, 'feeder');
      expect(
        [
          for (final change in sink.changes)
            (
              change.table.name,
              change.kind,
              change.rowId,
              change.propertyId,
              change.before['picture'],
              change.after['picture'],
            ),
        ],
        [
          (
            'map_symbol_choices',
            RowChangeKind.insert,
            id,
            propertyId,
            null,
            barrel,
          ),
          (
            'map_symbol_choices',
            RowChangeKind.update,
            id,
            propertyId,
            barrel,
            silo,
          ),
          (
            'map_symbol_choices',
            RowChangeKind.update,
            id,
            propertyId,
            silo,
            null,
          ),
        ],
      );
      // An update reports only the one field that changes (D27).
      expect(sink.changes[1].after.keys, ['picture']);
    });
  });

  group('S04-9 AC3: watchChoices', () {
    test('S04-9 AC3: the live rows\' pictures by symbol name; a null picture '
        'and a deleted row give no choice', () async {
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await choices.setPicture(propertyId, MapSymbol.gate, wolf);
      await choices.setPicture(propertyId, MapSymbol.gate, null);
      final road = await seed(data, propertyId, 'road', silo);
      await data.writer.softDelete(
        data.db.mapSymbolChoices,
        road.id,
        data.stamps.stamp,
      );
      final read = await choices.watchChoices(propertyId).first;
      expect(read.pictures, {'feeder': barrel});
      expect(read.pictureFor(MapSymbol.gate), defaultPictureOf(MapSymbol.gate));
      expect(read.pictureFor(MapSymbol.road), defaultPictureOf(MapSymbol.road));
    });

    test("S04-9 AC3: an id and a symbol name this build doesn't have come "
        'back as stored, and their rows stay exactly as stored after '
        'another symbol is changed', () async {
      final unknownId = await seed(
        data,
        propertyId,
        'feeder',
        'game-icons:a-newer-picture',
      );
      final unknownSymbol = await seed(data, propertyId, 'windmill', barrel);
      final read = await choices.watchChoices(propertyId).first;
      expect(read.pictures, {
        'feeder': 'game-icons:a-newer-picture',
        'windmill': barrel,
      });
      // Read with the fallback (D16).
      expect(
        read.pictureFor(MapSymbol.feeder),
        defaultPictureOf(MapSymbol.feeder),
      );

      data.stamps.advance(const Duration(minutes: 5));
      await choices.setPicture(propertyId, MapSymbol.gate, wolf);
      final all = {for (final row in await rows()) row.id: row};
      expect(all[unknownId.id], unknownId);
      expect(all[unknownSymbol.id], unknownSymbol);
      expect((await choices.getChoices(propertyId)).pictures, {
        'feeder': 'game-icons:a-newer-picture',
        'windmill': barrel,
        'gate': wolf,
      });
    });

    test('S04-9 AC3: with two live rows for one symbol, the one changed last '
        'counts, then the higher id', () async {
      await seed(data, propertyId, 'feeder', barrel, id: 'b-row');
      data.stamps.advance(const Duration(minutes: 1));
      await seed(data, propertyId, 'feeder', silo, id: 'a-row');
      // a-row was changed last.
      expect((await choices.getChoices(propertyId)).pictures, {'feeder': silo});
      // b-row changed later still wins.
      data.stamps.advance(const Duration(minutes: 1));
      await data.writer.update(
        data.db.mapSymbolChoices,
        'b-row',
        const MapSymbolChoicesCompanion(picture: Value(wolf)),
        data.stamps.stamp,
      );
      expect((await choices.getChoices(propertyId)).pictures, {'feeder': wolf});
      // The same time: the higher id.
      await seed(data, propertyId, 'gate', barrel, id: 'row-1');
      await seed(data, propertyId, 'gate', silo, id: 'row-2');
      expect((await choices.getChoices(propertyId)).pictures['gate'], silo);
      // The last row's null counts as no choice.
      data.stamps.advance(const Duration(minutes: 1));
      await data.writer.update(
        data.db.mapSymbolChoices,
        'row-2',
        const MapSymbolChoicesCompanion(picture: Value(null)),
        data.stamps.stamp,
      );
      expect(
        (await choices.getChoices(propertyId)).pictures.containsKey('gate'),
        isFalse,
      );
    });

    test("S04-9 AC3: another property's rows never appear", () async {
      final other = (await data.property('Bar B')).id;
      await choices.setPicture(other, MapSymbol.feeder, barrel);
      await choices.setPicture(other, MapSymbol.predatorControl, wolf);
      expect(await choices.watchChoices(propertyId).first, SymbolChoices.none);
      await choices.setPicture(propertyId, MapSymbol.gate, wolf);
      expect((await choices.watchChoices(propertyId).first).pictures, {
        'gate': wolf,
      });
      expect((await choices.watchChoices(other).first).pictures, {
        'feeder': barrel,
        'predatorControl': wolf,
      });
    });

    test('S04-9 AC3: it emits again after each change', () async {
      final stream = StreamIterator(choices.watchChoices(propertyId));
      expect(await stream.moveNext(), isTrue);
      expect(stream.current, SymbolChoices.none);
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.pictures, {'feeder': barrel});
      await choices.setPicture(propertyId, MapSymbol.feeder, silo);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.pictures, {'feeder': silo});
      await choices.setPicture(propertyId, MapSymbol.gate, wolf);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.pictures, {'feeder': silo, 'gate': wolf});
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.pictures, {'gate': wolf});
      await stream.cancel();
    });
  });

  group('S04-9 AC4: two phones', () {
    test('S04-9 AC4: two databases that change Feeder on one property make '
        'the same row id; Feeder and Gate make different ids', () async {
      final phoneB = TestData();
      addTearDown(phoneB.close);
      // The same property on both phones (sync would bring it).
      final property = await data.db.select(data.db.properties).getSingle();
      await phoneB.db.into(phoneB.db.properties).insert(property);
      final choicesB = repositoryOn(phoneB);
      data.stamps.user = 'user-a';
      phoneB.stamps.user = 'user-b';

      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      await choicesB.setPicture(propertyId, MapSymbol.feeder, silo);
      final a = (await rows()).single;
      final b = (await rows(phoneB)).single;
      expect(a.id, b.id);
      expect(a.picture, isNot(b.picture));

      await choicesB.setPicture(propertyId, MapSymbol.gate, wolf);
      final gate = (await rows(phoneB))
          .singleWhere((row) => row.symbol == 'gate');
      expect(gate.id, isNot(a.id));
      expect(gate.id, mapSymbolChoiceId(propertyId, 'gate'));
    });
  });

  group('S04-9 AC8: a stored id this build does not have', () {
    test('S04-9 AC8: it reads as the default, is not changed or counted, '
        'and the stored text stays until a picture is chosen', () async {
      final stored = await seed(
        data,
        propertyId,
        'feeder',
        'game-icons:a-newer-picture',
      );
      final read = await choices.getChoices(propertyId);
      expect(read.isChanged(MapSymbol.feeder), isFalse);
      expect(read.changedCount, 0);
      expect(
        read.pictureFor(MapSymbol.feeder),
        defaultPictureOf(MapSymbol.feeder),
      );
      // Another symbol's change leaves it as stored.
      await choices.setPicture(propertyId, MapSymbol.gate, wolf);
      expect(
        (await rows()).singleWhere((row) => row.symbol == 'feeder'),
        stored,
      );
      expect((await choices.getChoices(propertyId)).changedCount, 1);
      // A picture chosen replaces it.
      data.stamps.advance(const Duration(minutes: 1));
      await choices.setPicture(propertyId, MapSymbol.feeder, barrel);
      final row = (await rows()).singleWhere((row) => row.symbol == 'feeder');
      expect(row.id, stored.id);
      expect(row.picture, barrel);
      expect((await choices.getChoices(propertyId)).changedCount, 2);
    });
  });
}
