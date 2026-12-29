// QA of the upgrade from v0.7.3 (S10-1; docs/design/log-details.md 6.1,
// 6.9), on a backup v0.7.3's own code made (commit 74bd0fa):
// test/support/backups/v0.7.3.zip. Two made-up ranches: "Home Ranch", and
// "Food Plot Ranch" with a food plots plan, a warm-season planting
// ("warm"), a deleted cool-season one ("gone"), a spotlight count
// ("count") and a harvest record ("harvest"), named by their notes.
//
// QA Sprint 10 round 1 (2026-12-22), probe 2: the database opened as an
// updated phone opens it, and the backup restored into this build; nothing
// changes, and an old entry takes details that go and come back with it.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';

import '../../core/data/backup_support.dart';
import '../../support/census_helpers.dart';
import 'generated/schema_v7.dart' as v7;

typedef _Rows = Map<String, List<Map<String, Object?>>>;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final zip = File('test/support/backups/v0.7.3.zip');
  late Directory tmp;
  late File database;
  late List<String> names;
  late _Rows before;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qa_s10_1_');
    database = File(p.join(tmp.path, 'phone.sqlite'))
      ..writeAsBytesSync(
        ZipDecoder()
            .decodeBytes(zip.readAsBytesSync())
            .findFile(databaseEntryName)!
            .content,
      );
    // As v0.7.3 wrote it, read before this build has touched it.
    final old = v7.DatabaseAtV7(NativeDatabase(database));
    names = [
      for (final row
          in await old
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table' AND "
                "name NOT LIKE 'sqlite_%'",
              )
              .get())
        row.read<String>('name'),
    ];
    before = {
      for (final name in names)
        name: [
          for (final row
              in await old
                  .customSelect('SELECT * FROM "$name" ORDER BY id')
                  .get())
            row.data,
        ],
    };
    final version = await old.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 7);
    await old.close();
  });

  tearDown(() => tmp.delete(recursive: true));

  /// Checks that [db], this build's, holds v0.7.3's rows as they were, in
  /// every table but [except], and no details.
  Future<void> expectAsItWas(
    AppDatabase db, {
    Set<String> except = const {},
  }) async {
    final after = await rowsOf(db);
    // S15-4 (2026-12-25): one more table, empty here: no place in the backup
    // has a practice. S17-1 (2026-12-29): now 10, with two more, empty.
    expect(await db.storedSchemaVersion(), 10);
    expect(after.keys.toSet(), {
      ...names,
      'entry_details',
      'feature_practices',
      'nest_box_checks',
      'feature_facts',
    });
    expect(after['entry_details'], isEmpty);
    expect(after['feature_practices'], isEmpty);
    expect(after['nest_box_checks'], isEmpty);
    expect(after['feature_facts'], isEmpty);
    for (final name in names) {
      if (except.contains(name)) continue;
      expect(after[name], before[name], reason: name);
    }
    for (final (table, atLeast) in [
      ('log_entries', 6),
      ('census_surveys', 1),
      ('census_counts', 2),
      ('harvest_records', 1),
      ('changes', 1),
    ]) {
      expect(after[table]!.length, greaterThanOrEqualTo(atLeast));
    }
  }

  /// Answers [notes]'s entry, deletes it and brings it back, through what
  /// Edit entry, the Entry screen and "Undo" call; then checks that only that entry's
  /// rows and stamps changed.
  Future<void> answerDeleteRestore(
    AppDatabase db,
    String notes,
    Map<String, String> answers,
  ) async {
    final c = CensusData(db);
    c.stamps.now = DateTime.utc(2026, 12, 22, 15);
    final entry = (await db.select(db.logEntries).get()).singleWhere(
      (e) => e.notes == notes,
    );
    final details = c.entryService.details;
    final start = await rowsOf(db);
    await details.applyChanges(
      entry.id,
      DetailChanges(
        now: answers,
        kinds: {for (final key in answers.keys) key: DetailKind.text},
      ),
    );
    expect(await details.watchForEntry(entry.id).first, answers);
    // Details alone leave the old entry's own row as it was (Q71).
    expect(await c.entryRow(entry.id), entry);

    c.tick();
    final deletion = (await c.entryService.softDelete(entry.id))!;
    expect(await details.watchForEntry(entry.id).first, isEmpty);
    for (final row in await db.select(db.entryDetails).get()) {
      if (row.logEntryId == entry.id) {
        expect(row.deletedAt, deletion.deletedAt);
      }
    }
    c.tick();
    expect(await c.entryService.restore(deletion), isTrue);
    expect(await details.watchForEntry(entry.id).first, answers);

    // Everything else is as it was: only stamps and history moved on.
    final end = await rowsOf(db);
    Map<String, Object?> unstamped(Map<String, Object?> row) => {
      for (final MapEntry(:key, :value) in row.entries)
        if (key != 'updated_at' && key != 'updated_by') key: value,
    };
    for (final name in names) {
      // The history, and its counter in `local_settings`.
      if (name == 'changes' || name == 'local_settings') continue;
      expect(
        end[name]!.map(unstamped),
        start[name]!.map(unstamped),
        reason: name,
      );
    }
    expect(await db.foreignKeyProblems(), 0);
  }

  test('QA S10-1 (round 1): v0.7.3\'s own database opens at version 8 with '
      'nothing changed; an old planting and an old count take answers, and '
      'each is deleted and restored with them; the entry deleted before the '
      'upgrade stays deleted', () async {
    final db = AppDatabase(NativeDatabase(database));
    addTearDown(db.close);
    await expectAsItWas(db);
    await answerDeleteRestore(db, 'warm', {'food_plot.crops': 'Milo, cowpeas'});
    await answerDeleteRestore(db, 'count', {'aerial.percent': '75%'});
    final gone = (await db.select(db.logEntries).get()).singleWhere(
      (e) => e.notes == 'gone',
    );
    expect(gone.deletedAt, isNotNull);
    expect(await db.select(db.entryDetails).get(), hasLength(2));
  });

  test('QA S10-1 (round 1): v0.7.3\'s own backup restores into this build '
      'with every row and file; an old entry then takes answers, and a new '
      'backup carries them to another phone', () async {
    final phone = BackupApp(Directory(p.join(tmp.path, 'phone')));
    addTearDown(phone.close);
    final service = phone.service();
    await service.restore(await service.prepareRestore(zip));
    // The phone keeps its own settings (S03-26).
    await expectAsItWas(phone.db, except: {'local_settings'});
    final files = {
      for (final (name, bytes) in zipEntries(zip))
        if (name != manifestEntryName && name != databaseEntryName) name: bytes,
    };
    expect(files, hasLength(4));
    expect(phone.files(), files);

    await answerDeleteRestore(phone.db, 'warm', {
      'food_plot.crops': 'Milo, cowpeas',
    });
    final again = await service.export(localDate: DateTime(2026, 12, 22));
    final other = BackupApp(Directory(p.join(tmp.path, 'other')));
    addTearDown(other.close);
    final otherService = other.service();
    await otherService.restore(await otherService.prepareRestore(again));
    final row = (await other.db.select(other.db.entryDetails).get()).single;
    expect(
      (row.detailKey, row.value, row.deletedAt),
      ('food_plot.crops', 'Milo, cowpeas', null),
    );
  });
}
