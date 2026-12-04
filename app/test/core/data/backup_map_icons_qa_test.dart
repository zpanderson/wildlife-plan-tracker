// QA, S04-9 AC9 with AC3 and AC8: rows this build can't read (a newer
// app's picture id, a newer app's symbol) and a soft-deleted row travel
// through a backup and a restore exactly as stored, and still draw the
// defaults (D16, D17, D26).
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_symbol_choice_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

import 'backup_map_icons_test.dart' show drawn;
import 'backup_support.dart';
import 'data_test_helpers.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory tmp;
  late BackupApp source;
  late BackupApp phone;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s04_9_backup_');
    source = BackupApp(Directory(p.join(tmp.path, 'source')));
    phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
  });
  tearDown(() async {
    await source.close();
    await phone.close();
    await tmp.delete(recursive: true);
  });

  test("QA S04-9 AC9, AC8: a newer app's picture id, a newer app's symbol "
      'and a deleted row restore exactly as stored, and the map still draws '
      'the defaults for them', () async {
    await source.seed();
    final data = TestData(source.db);
    final property = (await data.properties.getAll()).single;
    Future<MapSymbolChoice> raw(String symbol, String? picture) =>
        data.writer.insert(
          source.db.mapSymbolChoices,
          MapSymbolChoicesCompanion(
            id: Value(mapSymbolChoiceId(property.id, symbol)),
            propertyId: Value(property.id),
            symbol: Value(symbol),
            picture: Value(picture),
          ),
          data.stamps.stamp,
        );
    await raw('feeder', 'game-icons:a-newer-picture');
    await raw('windmill', 'game-icons:barrel');
    final gone = await raw('predatorControl', 'game-icons:wolf-head');
    await data.writer.softDelete(
      source.db.mapSymbolChoices,
      gone.id,
      data.stamps.stamp,
    );
    final rows = await source.rows();
    expect(rows['map_symbol_choices'], hasLength(3));

    final backup = await source.service().export(
      localDate: DateTime(2026, 3, 14),
    );
    final service = phone.service();
    await service.restore(await service.prepareRestore(backup));
    expect(await phone.rows(), rows);

    final restored = await MapSymbolChoiceRepository(
      phone.db,
      clock: data.stamps.clock,
      currentUserId: data.stamps.currentUserId,
    ).getChoices(property.id);
    expect(restored.pictures, {
      'feeder': 'game-icons:a-newer-picture',
      'windmill': 'game-icons:barrel',
    });
    expect(restored.changedCount, 0);
    expect(drawn(restored), {
      'feeder': defaultPictureOf(MapSymbol.feeder).id,
      'trap': defaultPictureOf(MapSymbol.predatorControl).id,
    });
  });
}
