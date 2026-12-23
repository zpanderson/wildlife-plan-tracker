// S10-1 (D84; log details design 6.1, 6.10): an entry's answers, written in
// the entry's transaction for plain and census entries, only those that
// changed; deleted and restored with it; unknown ones kept.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

const _kinds = {
  'food_plot.crops': DetailKind.text,
  'food_plot.acres': DetailKind.number,
  'food_plot.planted': DetailKind.yesNo,
  'brush.pattern': DetailKind.choice,
  'brush.method': DetailKind.choices,
};

DetailChanges _changes(
  Map<String, String?> now, {
  Map<String, String> opened = const {},
}) => DetailChanges(opened: opened, now: now, kinds: _kinds);

void main() {
  late CensusData c;
  late EntryDetailRepository details;
  late String ranch;
  late EntryFields fields;

  setUp(() async {
    c = CensusData();
    details = c.entryService.details;
    ranch = await c.property();
    fields = c.countEntry(ranch);
  });
  tearDown(() => c.close());

  Future<List<EntryDetailRow>> rows() => c.db.select(c.db.entryDetails).get();

  Future<Map<String, String>> of(String entryId) =>
      details.watchForEntry(entryId).first;

  /// A row written below the repository, as another phone's newer build
  /// leaves it.
  Future<EntryDetailRow> otherPhones(
    String entryId,
    String key,
    String? value,
  ) => c.data.writer.insert(
    c.db.entryDetails,
    EntryDetailsCompanion(
      id: Value(entryDetailId(entryId, key)),
      propertyId: Value(ranch),
      logEntryId: Value(entryId),
      detailKey: Value(key),
      value: Value(value),
    ),
    (at: c.stamps.now, by: 'phone-2'),
  );

  group('S11-2 AC1: watchAnsweredWork', () {
    EntryFields plots(DateTime date, {String? of, String key = 'warm'}) =>
        EntryFields(
          propertyId: of ?? ranch,
          practiceKey: key,
          activity: Activity.supplementalFood,
          startDate: date,
        );
    Future<LogEntry> logged(
      DateTime date,
      String? crops, {
      String? of,
      String key = 'warm',
    }) => c.entryService.add(
      plots(date, of: of, key: key),
      detailChanges: _changes({'food_plot.crops': crops}),
    );
    Future<Map<String, Map<String, String>>> work() async => {
      for (final entry in await details.watchAnsweredWork(ranch, 'warm').first)
        entry.entryId: entry.answers,
    };

    test('S11-2 AC1: the practice\'s live entries with an answer, each with '
        'its date and when it was logged; not one deleted, one unanswered, '
        "another practice's or another property's", () async {
      final other = await c.property('Other Ranch');
      final april = await logged(DateTime.utc(2025, 4, 20), 'Milo');
      final may = await logged(DateTime.utc(2025, 5, 20), 'Cowpeas');
      final june = await logged(DateTime.utc(2025, 6, 20), 'Lablab');
      await logged(DateTime.utc(2025, 7, 20), null);
      await logged(DateTime.utc(2025, 8, 20), 'Oats', key: 'cool');
      await logged(DateTime.utc(2025, 9, 20), 'Wheat', of: other);
      expect((await work()).keys, {april.id, may.id, june.id});
      await c.entryService.softDelete(june.id);
      await c.entryService.update(
        may.id,
        plots(DateTime.utc(2025, 5, 20)),
        featureIds: const [],
        detailChanges: _changes(
          {'food_plot.crops': null},
          opened: {'food_plot.crops': 'Cowpeas'},
        ),
      );
      final left =
          (await details.watchAnsweredWork(ranch, 'warm').first).single;
      expect(left.entryId, april.id);
      expect(left.date, DateTime.utc(2025, 4, 20));
      expect(left.createdAt, april.createdAt);
      expect(left.answers, {'food_plot.crops': 'Milo'});
    });
  });

  group('S10-1: applyChanges', () {
    test('S10-1: a new entry stores each answer in its written form, with the '
        "derived id and the entry's property, and no row for an empty "
        'one', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({
          'food_plot.crops': ' Milo, cowpeas ',
          'food_plot.acres': '2.50',
          'brush.method': '["dozer","chemical"]',
          'brush.pattern': null,
          'food_plot.planted': '',
        }),
      );
      expect(await of(entry.id), {
        'food_plot.crops': 'Milo, cowpeas',
        'food_plot.acres': '2.5',
        'brush.method': '["chemical","dozer"]',
      });
      final stored = await rows();
      expect(stored, hasLength(3));
      for (final row in stored) {
        expect(row.id, entryDetailId(entry.id, row.detailKey));
        expect(row.propertyId, ranch);
        expect(row.logEntryId, entry.id);
        expect(row.createdBy, c.stamps.user);
      }
    });

    test('S10-1: a Save with every question empty, or none asked, writes no '
        'row and reports no change', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({
          'food_plot.crops': '  ',
          'brush.method': '[]',
        }),
      );
      expect(await rows(), isEmpty);
      final update = await c.entryService.update(
        entry.id,
        fields,
        featureIds: const [],
        detailChanges: _changes({'food_plot.crops': null}),
      );
      expect(update.changed, isFalse);
      expect(await rows(), isEmpty);
    });

    test('S10-1 (D41, Q71): only the answers that differ are written; a '
        "change to details alone counts as a change, leaves the entry's "
        'updated_at, and keeps the earlier value in its history', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({
          'food_plot.crops': 'Milo',
          'food_plot.acres': '2',
        }),
      );
      final opened = await of(entry.id);
      final before = {for (final r in await rows()) r.detailKey: r};
      c.tick();
      // Another writer answers the question this form doesn't touch.
      await details.applyChanges(
        entry.id,
        _changes({'food_plot.acres': '3'}, opened: opened),
      );
      c.tick();
      final update = await c.entryService.update(
        entry.id,
        fields,
        featureIds: const [],
        detailChanges: _changes({
          'food_plot.crops': 'Milo, cowpeas',
          'food_plot.acres': '2.0',
        }, opened: opened),
      );
      expect(update.changed, isTrue);
      expect(update.entry.updatedAt, entry.updatedAt);
      expect(await of(entry.id), {
        'food_plot.crops': 'Milo, cowpeas',
        'food_plot.acres': '3',
      });
      final crops = before['food_plot.crops']!;
      expect(await c.history('entry_details', crops.id), [
        'value: "Milo" -> "Milo, cowpeas"',
      ]);
      expect(await c.history('log_entries', entry.id), isEmpty);
    });

    test('S10-1: the same Save again writes nothing', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({'food_plot.crops': 'Milo'}),
      );
      final opened = await of(entry.id);
      final before = await rows();
      c.tick();
      expect(
        await details.applyChanges(entry.id, _changes(opened, opened: opened)),
        isFalse,
      );
      // Already stored by another writer meanwhile.
      expect(
        await details.applyChanges(
          entry.id,
          _changes({'food_plot.crops': 'Milo'}),
        ),
        isFalse,
      );
      expect(await rows(), before);
    });

    test('S10-1 (D27): a cleared answer writes null on the same row, and is '
        'left out when read; answered again, it is the same row', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({'food_plot.crops': 'Milo'}),
      );
      final id = (await rows()).single.id;
      await details.applyChanges(
        entry.id,
        _changes({'food_plot.crops': ' '}, opened: await of(entry.id)),
      );
      expect((await rows()).single.value, isNull);
      expect((await rows()).single.deletedAt, isNull);
      expect(await of(entry.id), isEmpty);
      await details.applyChanges(
        entry.id,
        _changes({'food_plot.crops': 'Oats'}),
      );
      expect((await rows()).single.id, id);
      expect(await of(entry.id), {'food_plot.crops': 'Oats'});
    });

    test('S10-1 (design 6.10): a malformed key, a value not of its shape and '
        'a question of no known kind are refused as invalid, and the entry '
        "isn't written either", () async {
      for (final (key, value, kind) in [
        ('crops', 'Milo', DetailKind.text),
        ('food_plot.crops', 'x' * 201, DetailKind.text),
        ('food_plot.acres', '-1', DetailKind.number),
        ('food_plot.acres', '1000000001', DetailKind.number),
        ('food_plot.planted', 'maybe', DetailKind.yesNo),
        ('brush.pattern', 'A b', DetailKind.choice),
        ('brush.method', 'dozer', DetailKind.choices),
        ('brush.method', '["dozer"]', null),
      ]) {
        await expectLater(
          c.entryService.add(
            fields,
            detailChanges: DetailChanges(
              now: {'food_plot.other': 'fine', key: value},
              kinds: {'food_plot.other': DetailKind.text, key: ?kind},
            ),
          ),
          throwsRefused(WriteRefusalReason.invalid),
          reason: '$key $value',
        );
      }
      expect(await c.rawCount('log_entries'), 0);
      expect(await rows(), isEmpty);
    });

    test('S10-1: a refused detail leaves an updated entry as it was; an entry '
        'deleted or missing is gone', () async {
      final entry = await c.entryService.add(fields);
      c.tick();
      await expectLater(
        c.entryService.update(
          entry.id,
          c.countEntry(ranch, notes: 'Changed'),
          featureIds: const [],
          detailChanges: _changes({'food_plot.acres': 'two'}),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      expect(await c.entryRow(entry.id), entry);
      await c.entryService.softDelete(entry.id);
      for (final id in [entry.id, 'missing']) {
        await expectLater(
          details.applyChanges(id, _changes({'food_plot.crops': 'Milo'})),
          throwsRefused(WriteRefusalReason.gone),
        );
      }
      expect(await rows(), isEmpty);
    });
  });

  group("S10-1 (D16): what this build doesn't know", () {
    test('S10-1: an unknown key and an unreadable value survive a Save of '
        'another answer, row for row', () async {
      final entry = await c.entryService.add(fields);
      await otherPhones(entry.id, 'laser.angle', '{"deg": 3}');
      await otherPhones(entry.id, 'Not a key', 'kept');
      await otherPhones(entry.id, 'food_plot.acres', 'about two');
      final before = await rows();
      final opened = await of(entry.id);
      expect(opened, hasLength(3), reason: 'handed out as stored');
      c.tick();
      await c.entryService.update(
        entry.id,
        fields,
        featureIds: const [],
        detailChanges: _changes({
          'food_plot.crops': 'Milo',
          // The form passes on the answer it can't read, untouched.
          'food_plot.acres': 'about two',
        }, opened: opened),
      );
      final after = await rows();
      expect(after, hasLength(4));
      expect(after, containsAll(before));
    });

    test('S10-1: a Save that changes one option writes the stored list with '
        "that one changed: another phone's and an unknown option "
        'stay', () async {
      final entry = await c.entryService.add(fields);
      await otherPhones(entry.id, 'brush.method', '["dozer","laser"]');
      final opened = await of(entry.id);
      // Meanwhile another writer adds chain.
      await details.applyChanges(
        entry.id,
        _changes({'brush.method': '["chain","dozer","laser"]'}, opened: opened),
      );
      await details.applyChanges(
        entry.id,
        _changes({'brush.method': '["chemical","laser"]'}, opened: opened),
      );
      expect(await of(entry.id), {
        'brush.method': '["chain","chemical","laser"]',
      });
    });
  });

  group('S10-1 (D3): deleting and restoring an entry', () {
    test("S10-1: a plain entry's details take its deleted_at and come back "
        'with it, value for value; a detail deleted at another time stays '
        'deleted', () async {
      final entry = await c.entryService.add(
        fields,
        detailChanges: _changes({
          'food_plot.crops': 'Milo',
          'food_plot.acres': '2',
          'brush.pattern': 'strips',
        }),
      );
      final other = await c.entryService.add(
        fields,
        detailChanges: _changes({'food_plot.crops': 'Oats'}),
      );
      await c.data.writer.softDelete(
        c.db.entryDetails,
        entryDetailId(entry.id, 'brush.pattern'),
        c.stamps.stamp,
      );
      c.tick();
      final deletion = (await c.entryService.softDelete(entry.id))!;
      final deletedAt = (await c.entryRow(entry.id)).deletedAt!;
      for (final row in await rows()) {
        if (row.logEntryId == other.id) {
          expect(row.deletedAt, isNull);
        } else if (row.detailKey != 'brush.pattern') {
          expect(row.deletedAt!.isAtSameMomentAs(deletedAt), isTrue);
        }
      }
      expect(await of(entry.id), isEmpty);
      expect(await of(other.id), {'food_plot.crops': 'Oats'});
      c.tick();
      expect(await c.entryService.restore(deletion), isTrue);
      expect(await of(entry.id), {
        'food_plot.crops': 'Milo',
        'food_plot.acres': '2',
      });
    });

    test("S10-1: a census entry's details are stored, changed, deleted and "
        'restored with it, in its transaction', () async {
      for (final detail in [spotlight, buck]) {
        final record = await c.census.add(
          fields,
          detail,
          detailChanges: _changes({'food_plot.crops': 'Milo'}),
        );
        final id = record.entry.id;
        expect(await of(id), {'food_plot.crops': 'Milo'});
        final form = CensusFormValues(entry: fields, detail: detail);
        c.tick();
        final update = await c.census.update(
          id,
          opened: form,
          now: form,
          detailChanges: _changes({
            'food_plot.crops': 'Oats',
          }, opened: await of(id)),
        );
        expect(update.changed, isTrue);
        expect(update.entry.updatedAt, record.entry.updatedAt);
        expect(await of(id), {'food_plot.crops': 'Oats'});
        final same = await c.census.update(id, opened: form, now: form);
        expect(same.changed, isFalse);

        final deletion = (await c.entryService.softDelete(id))!;
        expect(await of(id), isEmpty);
        await c.entryService.restore(deletion);
        expect(await of(id), {'food_plot.crops': 'Oats'});
      }
    });

    test('S10-1: a refused detail writes nothing of a census record, and a '
        "count's Start stores its details", () async {
      await expectLater(
        c.census.add(
          fields,
          spotlight,
          counts: {bucks: 2},
          detailChanges: _changes({'food_plot.planted': 'maybe'}),
        ),
        throwsRefused(WriteRefusalReason.invalid),
      );
      for (final table in ['log_entries', 'census_surveys', 'census_counts']) {
        expect(await c.rawCount(table), 0, reason: table);
      }
      final started = await c.census.start(
        fields,
        spotlight,
        detailChanges: _changes({'food_plot.planted': 'yes'}),
      );
      expect(await of(started.entry.id), {'food_plot.planted': 'yes'});
    });
  });

  group('S10-1: reading', () {
    test('S10-1: watchForEntry emits again when an answer changes', () async {
      final entry = await c.entryService.add(fields);
      final seen = expectLater(
        details.watchForEntry(entry.id),
        emitsInOrder([
          <String, String>{},
          {'food_plot.crops': 'Milo'},
        ]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await details.applyChanges(
        entry.id,
        _changes({'food_plot.crops': 'Milo'}),
      );
      await seen;
    });

    test("S10-1: forEntries gives each entry's answers by its id, an empty "
        'map for one with none, past one query\'s worth of ids', () async {
      final a = await c.entryService.add(
        fields,
        detailChanges: _changes({'food_plot.crops': 'Milo'}),
      );
      final b = await c.entryService.add(
        fields,
        detailChanges: _changes({'food_plot.crops': 'Oats'}),
      );
      final none = await c.entryService.add(fields);
      final many = [for (var i = 0; i < 1200; i++) 'missing-$i'];
      final read = await details.forEntries([a.id, ...many, b.id, none.id]);
      expect(read, hasLength(1203));
      expect(read[a.id], {'food_plot.crops': 'Milo'});
      expect(read[b.id], {'food_plot.crops': 'Oats'});
      expect(read[none.id], isEmpty);
      expect(await details.forEntries(const []), isEmpty);
    });
  });
}
