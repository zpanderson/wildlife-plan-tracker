// QA, S04-9 AC1 to AC4 and AC8: edge cases of `MapSymbolChoiceRepository`
// beyond the developer's tests: a soft-deleted row, other blank and
// near-miss ids, the unknown id when the user picks the default, the
// derived id's shape, and no extra emission from another property.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/change_sink.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

import 'data_test_helpers.dart';

const _barrel = 'game-icons:barrel';
const _silo = 'game-icons:round-silo';

class _Sink implements ChangeSink {
  final changes = <RowChange>[];

  @override
  Future<void> rowChanged(RowChange change) async => changes.add(change);
}

void main() {
  late TestData data;
  late _Sink sink;
  late MapSymbolChoiceRepository choices;
  late String propertyId;

  Future<List<MapSymbolChoice>> rows() =>
      data.db.select(data.db.mapSymbolChoices).get();

  Future<MapSymbolChoice> seed(String symbol, String? picture) =>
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

  setUp(() async {
    data = TestData();
    sink = _Sink();
    choices = MapSymbolChoiceRepository(
      data.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
      changeSink: sink,
    );
    propertyId = (await data.property()).id;
  });
  tearDown(() => data.close());

  test(
    'QA S04-9 AC1: a soft-deleted row: a reset writes nothing; a picture '
    'brings the same row back live, stamped, as one reported change',
    () async {
      final row = await seed('feeder', _barrel);
      await data.writer.softDelete(
        data.db.mapSymbolChoices,
        row.id,
        data.stamps.stamp,
      );
      final deleted = (await rows()).single;
      expect(deleted.deletedAt, isNotNull);
      expect(await choices.getChoices(propertyId), SymbolChoices.none);

      data.stamps.advance(const Duration(minutes: 1));
      await choices.setPicture(propertyId, MapSymbol.feeder, null);
      await choices.setPicture(
        propertyId,
        MapSymbol.feeder,
        defaultPictureOf(MapSymbol.feeder).id,
      );
      expect((await rows()).single, deleted);
      expect(sink.changes, isEmpty);

      data.stamps
        ..advance(const Duration(minutes: 1))
        ..user = 'user-b';
      await choices.setPicture(propertyId, MapSymbol.feeder, _silo);
      final back = (await rows()).single;
      expect(back.id, row.id);
      expect(back.picture, _silo);
      expect(back.deletedAt, isNull);
      expect(back.createdAt, row.createdAt);
      expect(back.updatedBy, 'user-b');
      expect(back.updatedAt, data.stamps.stamp.at);
      expect(sink.changes, hasLength(1));
      expect((await choices.getChoices(propertyId)).pictures, {
        'feeder': _silo,
      });
    },
  );

  for (final bad in [
    '\n',
    '\r\n',
    ' \t \n ',
    ' ',
    ' ',
    '﻿',
    'game-icons:barrel\t',
    'game-icons:barrel ',
    'Game-Icons:Barrel',
    'game-icons:BARREL',
    'material:home',
    'game-icons:',
    ':barrel',
  ]) {
    final shown = bad.runes
        .map(
          (r) => r < 0x21 || r > 0x7e
              ? '\\u{${r.toRadixString(16)}}'
              : String.fromCharCode(r),
        )
        .join();
    test('QA S04-9 AC2: "$shown" throws an ArgumentError and writes and '
        'reports nothing, with or without a row', () async {
      await choices.setPicture(propertyId, MapSymbol.gate, _barrel);
      final before = await rows();
      final reported = sink.changes.length;
      await expectLater(
        choices.setPicture(propertyId, MapSymbol.gate, bad),
        throwsArgumentError,
      );
      await expectLater(
        choices.setPicture(propertyId, MapSymbol.road, bad),
        throwsArgumentError,
      );
      expect(await rows(), before);
      expect(sink.changes, hasLength(reported));
    });
  }

  test('QA S04-9 AC2: a bad id is refused even for a missing property, and '
      'nothing is written', () async {
    await expectLater(
      choices.setPicture('no-such-property', MapSymbol.feeder, '\t'),
      throwsArgumentError,
    );
    expect(await rows(), isEmpty);
    expect(sink.changes, isEmpty);
  });

  test('QA S04-9 AC8: with an unknown stored id, only a pick changes it: '
      'another property never touches it, and the default picked writes '
      'null (the user chose)', () async {
    const newer = 'game-icons:a-newer-picture';
    final stored = await seed('feeder', newer);
    final other = (await data.property('Bar B')).id;
    await choices.setPicture(other, MapSymbol.feeder, _barrel);
    await choices.setPicture(other, MapSymbol.feeder, null);
    expect(
      (await rows()).singleWhere((r) => r.propertyId == propertyId),
      stored,
    );

    data.stamps.advance(const Duration(minutes: 1));
    await choices.setPicture(
      propertyId,
      MapSymbol.feeder,
      defaultPictureOf(MapSymbol.feeder).id,
    );
    final row = (await rows()).singleWhere((r) => r.propertyId == propertyId);
    expect(row.id, stored.id);
    expect(row.picture, isNull);
    expect(row.deletedAt, isNull);
  });

  test('QA S04-9 AC4: the id is a UUID v5 named by the table, the property '
      'and the symbol, the same on every phone; it differs by property too', () {
    final v5 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final id = mapSymbolChoiceId('p-1', 'feeder');
    expect(id, matches(v5));
    expect(id, derivedId(['map_symbol_choices', 'p-1', 'feeder']));
    expect(mapSymbolChoiceId('p-1', 'feeder'), id);
    expect(mapSymbolChoiceId('p-2', 'feeder'), isNot(id));
    expect(mapSymbolChoiceId('p-1', 'gate'), isNot(id));
    // The parts can't run together into another's name.
    expect(
      mapSymbolChoiceId('p-1f', 'eeder'),
      isNot(mapSymbolChoiceId('p-1', 'feeder')),
    );
  });

  test("QA S04-9 AC3: another property's change doesn't make this "
      "property's stream emit again (distinct)", () async {
    final other = (await data.property('Bar B')).id;
    final seen = <SymbolChoices>[];
    final sub = choices.watchChoices(propertyId).listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    expect(seen, [SymbolChoices.none]);
    await choices.setPicture(other, MapSymbol.feeder, _barrel);
    await choices.setPicture(other, MapSymbol.gate, _silo);
    await pumpEventQueue();
    expect(seen, [SymbolChoices.none]);
    await choices.setPicture(propertyId, MapSymbol.gate, _barrel);
    await pumpEventQueue();
    expect(seen.last.pictures, {'gate': _barrel});
    expect(seen, hasLength(2));
  });
}
