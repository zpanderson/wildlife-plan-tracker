// S17-1 (D78, D79; nest box design 5.3, 5.8): what a round found in each box,
// written with its link, only the fields that changed; deleted and restored
// with the entry and with the link; read by entry and by property.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/report_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/feature_fact_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/nest_box_check_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/report_answer_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/report_fixtures.dart' show pwd888;
import '../../support/write_refusal_matchers.dart';

const _bluebird = 'eastern_bluebird';

void main() {
  late CensusData c;
  late NestBoxCheckRepository checks;
  late String ranch;
  late String box1;
  late String box2;
  late String round;

  Future<String> addBox(
    String propertyId,
    String name, [
    MapFeatureType type = MapFeatureType.nestBox,
  ]) async => (await c.features.add(
    propertyId,
    MapFeatureFields(
      type: type,
      name: name,
      geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
    ),
  )).id;

  Future<String> addRound({DateTime? date, String? of}) async {
    c.tick();
    return (await c.entryService.add(c.countEntry(of ?? ranch, date: date))).id;
  }

  setUp(() async {
    c = CensusData();
    checks = c.entryService.boxChecks;
    ranch = await c.property();
    box1 = await addBox(ranch, 'Box 1');
    box2 = await addBox(ranch, 'Bat house 1', MapFeatureType.batHouse);
    round = await addRound();
  });
  tearDown(() => c.close());

  final eggs = BoxFinding(
    status: BoxStatuses.eggs,
    speciesKey: _bluebird,
    adults: 1,
    eggs: 5,
    actions: const [BoxActions.repaired, BoxActions.cleaned],
    notes: 'Hinge is loose',
  );
  final empty = BoxFinding(status: BoxStatuses.empty);

  Future<Map<String, BoxFinding>> found(String entryId) async => {
    for (final check in await checks.watchForEntry(entryId).first)
      check.featureId: check.finding,
  };
  Future<List<NestBoxCheckRow>> rows() => c.db.select(c.db.nestBoxChecks).get();
  Future<List<EntryFeature>> links() => c.db.select(c.db.entryFeatures).get();

  group('S17-1: save', () {
    test('S17-1: a first check links the box and stores one row with the id '
        "made from the link's, and returns it as the rules read it", () async {
      final before = await c.entryRow(round);
      c.tick();
      final check = await checks.save(round, box1, eggs);
      final link = (await links()).single;
      final row = (await rows()).single;
      expect(link.mapFeatureId, box1);
      expect(row.id, nestBoxCheckId(link.id));
      expect((row.entryFeatureId, row.propertyId), (link.id, ranch));
      expect(row.actions, '["cleaned","repaired"]');
      expect(check.id, row.id);
      expect((check.entryId, check.featureId), (round, box1));
      expect(check.date, DateTime.utc(2026, 8, 12));
      expect(check.createdAt, row.createdAt);
      expect(check.finding, eggs);
      expect(await c.entryRow(round), before);
    });

    test('S17-1: a box already linked keeps its link, and the round its '
        'other places', () async {
      await c.links.setFeatures(round, [box1, box2]);
      final before = await links();
      c.tick();
      await checks.save(round, box2, empty);
      expect(await links(), before);
      expect(await found(round), {box2: empty});
    });

    test('S17-1 (D41): only what the screen changed is written, so another '
        "phone's change of another field stays", () async {
      final check = await checks.save(round, box1, eggs);
      await c.data.writer.update(
        c.db.nestBoxChecks,
        check.id,
        const NestBoxChecksCompanion(
          eggs: Value(4),
          actions: Value('["cleaned","painted","repaired"]'),
        ),
        (at: c.stamps.now, by: 'phone-2'),
      );
      c.tick();
      final saved = await checks.save(
        round,
        box1,
        BoxFinding(
          status: BoxStatuses.young,
          speciesKey: _bluebird,
          adults: 1,
          eggs: 5,
          actions: const [BoxActions.cleaned, BoxActions.removedPests],
          notes: 'Hinge is loose',
        ),
        opened: eggs,
      );
      expect(saved.finding.status, BoxStatuses.young);
      expect(saved.finding.eggs, 4);
      expect(saved.finding.actions, ['cleaned', 'painted', 'removedPests']);
      expect(
        await c.history('nest_box_checks', check.id),
        containsAll(['status: "eggs" -> "young"', 'eggs: 5 -> 4']),
      );
    });

    test('S17-1: saving what is stored writes nothing', () async {
      await checks.save(round, box1, eggs);
      final before = await rows();
      c.tick();
      await checks.save(round, box1, eggs, opened: eggs);
      await checks.save(round, box1, eggs);
      expect(await rows(), before);
    });

    test('S17-1 (D16): a check with a word this build does not know reads as '
        'stored and keeps it through a save', () async {
      final odd = BoxFinding(
        status: 'abandoned',
        speciesKey: 'some_new_bird',
        actions: const ['painted'],
      );
      await checks.save(round, box1, odd);
      expect(await found(round), {box1: odd});
      final saved = await checks.save(
        round,
        box1,
        BoxFinding(
          status: 'abandoned',
          speciesKey: 'some_new_bird',
          actions: const ['painted'],
          notes: 'Look again',
        ),
        opened: odd,
      );
      expect(saved.finding.status, 'abandoned');
      expect(saved.finding.actions, ['painted']);
    });

    test("S17-1: with nothing opened, another phone's live check keeps what "
        'the screen leaves blank', () async {
      await checks.save(round, box1, eggs);
      final saved = await checks.save(
        round,
        box1,
        BoxFinding(
          status: BoxStatuses.young,
          young: 4,
          actions: const [BoxActions.removedPests],
        ),
      );
      expect(
        saved.finding,
        BoxFinding(
          status: BoxStatuses.young,
          speciesKey: _bluebird,
          adults: 1,
          eggs: 5,
          young: 4,
          actions: const ['cleaned', 'removedPests', 'repaired'],
          notes: 'Hinge is loose',
        ),
      );
    });

    test('S17-1: blocked, writing nothing, not even the link: a number out '
        'of the form\'s range, a note past 500 characters, a blank status or '
        'species', () async {
      for (final bad in [
        BoxFinding(status: ' '),
        BoxFinding(status: 'nest', speciesKey: ''),
        BoxFinding(status: 'roost', adults: maxBoxAdults + 1),
        BoxFinding(status: 'eggs', eggs: -1),
        BoxFinding(status: 'eggs', eggs: maxBoxEggsOrYoung + 1),
        BoxFinding(status: 'young', young: maxBoxEggsOrYoung + 1),
        BoxFinding(status: 'nest', notes: 'n' * (maxBoxNotesLength + 1)),
      ]) {
        await expectLater(
          checks.save(round, box1, bad),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      expect(await rows(), isEmpty);
      expect(await links(), isEmpty);
      await checks.save(
        round,
        box1,
        BoxFinding(
          status: 'roost',
          adults: maxBoxAdults,
          eggs: maxBoxEggsOrYoung,
          young: 0,
          notes: 'n' * maxBoxNotesLength,
        ),
      );
    });

    test('S17-1: refused for a place that is no box, one of another '
        'property, and an entry or a check that is gone', () async {
      final other = await c.property('Creek Place');
      final gone = await addRound();
      await c.entryService.softDelete(gone);
      for (final (entry, place, reason) in [
        (round, await c.feeder(ranch), WriteRefusalReason.invalid),
        (round, await addBox(other, 'Box 9'), WriteRefusalReason.gone),
        (round, 'no such place', WriteRefusalReason.gone),
        (gone, box1, WriteRefusalReason.gone),
      ]) {
        await expectLater(
          checks.save(entry, place, empty),
          throwsRefused(reason),
        );
      }
      await expectLater(
        checks.save(round, box1, empty, opened: eggs),
        throwsRefused(WriteRefusalReason.gone),
      );
      expect(await rows(), isEmpty);
      expect(await links(), isEmpty);
    });

    test('S17-1: an entry has one kind of detail: no check beside a survey '
        'or a harvest record, and neither beside a check', () async {
      final count = await c.census.add(c.countEntry(ranch), spotlight);
      final harvest = await c.census.add(c.countEntry(ranch), buck);
      for (final entry in [count.entry.id, harvest.entry.id]) {
        await expectLater(
          checks.save(entry, box1, empty),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      await checks.save(round, box1, empty);
      for (final CensusDetailFields detail in [spotlight, buck]) {
        await expectLater(
          c.census.addDetail(round, detail),
          throwsRefused(WriteRefusalReason.invalid),
        );
      }
      await checks.remove(round, box1);
      await c.census.addDetail(round, spotlight);
    });
  });

  test('S17-1: remove takes the check and keeps the link; the box can be '
      'checked again with nothing of the old finding', () async {
    await checks.save(round, box1, eggs);
    c.tick();
    expect(await checks.remove(round, box1), isTrue);
    expect(await checks.remove(round, box1), isFalse);
    expect(await checks.remove(round, box2), isFalse);
    expect(await found(round), isEmpty);
    expect(await c.links.featureIdsFor(round), [box1]);
    c.tick();
    await checks.save(round, box1, empty);
    expect(await found(round), {box1: empty});
    expect(await rows(), hasLength(1));
  });

  group('S17-1 (D3): with the link', () {
    test('S17-1: unlinking a place deletes its check with the same '
        'deleted_at, and linking it again brings it back', () async {
      await checks.save(round, box1, eggs);
      await checks.save(round, box2, empty);
      c.tick();
      await c.links.setFeatures(round, [box2]);
      final link = (await links()).singleWhere((l) => l.mapFeatureId == box1);
      final row = (await rows()).singleWhere(
        (row) => row.entryFeatureId == link.id,
      );
      expect(row.deletedAt, isNotNull);
      expect(row.deletedAt, link.deletedAt);
      expect(await found(round), {box2: empty});
      c.tick();
      await c.links.setFeatures(round, [box1, box2]);
      expect(await found(round), {box1: eggs, box2: empty});
    });

    test('S17-1: a check removed before the place was unlinked stays '
        'removed', () async {
      await checks.save(round, box1, eggs);
      c.tick();
      await checks.remove(round, box1);
      c.tick();
      await c.links.setFeatures(round, []);
      c.tick();
      await c.links.setFeatures(round, [box1]);
      expect(await found(round), isEmpty);
    });

    test('S17-1: checking an unlinked box links it again, with the new '
        'finding alone', () async {
      await checks.save(round, box1, eggs);
      c.tick();
      await c.links.setFeatures(round, []);
      c.tick();
      await checks.save(round, box1, empty);
      expect(await c.links.featureIdsFor(round), [box1]);
      expect(await found(round), {box1: empty});
    });

    test("S17-1: a census form's save that takes a place off takes its "
        'check', () async {
      await checks.save(round, box1, eggs);
      final entry = c.countEntry(ranch);
      c.tick();
      await c.census.update(
        round,
        opened: CensusFormValues(entry: entry, featureIds: {box1}),
        now: CensusFormValues(entry: entry),
      );
      expect(await found(round), isEmpty);
      expect((await rows()).single.deletedAt, isNotNull);
    });
  });

  test('S17-1 (D3): deleting the entry deletes its checks with its '
      'deleted_at, and restoring it brings back those alone', () async {
    await checks.save(round, box1, eggs);
    await checks.save(round, box2, empty);
    c.tick();
    await checks.remove(round, box2);
    c.tick();
    final deletion = (await c.entryService.softDelete(round))!;
    final entry = await c.entryRow(round);
    expect([
      for (final row in await rows()) row.deletedAt,
    ], contains(entry.deletedAt));
    expect((await rows()).where((row) => row.deletedAt == null), isEmpty);
    expect(await checks.getForProperty(ranch), isEmpty);
    c.tick();
    expect(await c.entryService.restore(deletion), isTrue);
    expect(await found(round), {box1: eggs});
  });

  group('S17-1: reading a property', () {
    test("S17-1: every live check of the property's live entries and links, "
        'by date and then as made, with those of a deleted box', () async {
      final march = await addRound(date: DateTime.utc(2026, 3, 3));
      final other = await c.property('Creek Place');
      final otherRound = await addRound(of: other);
      await checks.save(otherRound, await addBox(other, 'Box 9'), empty);
      await checks.save(round, box2, empty);
      c.tick();
      await checks.save(round, box1, eggs);
      await checks.save(march, box1, empty);
      await c.featureService.softDelete(box2);
      final all = await checks.getForProperty(ranch);
      expect(
        [for (final check in all) (check.entryId, check.featureId)],
        [(march, box1), (round, box2), (round, box1)],
      );
      expect(all.first.date, DateTime.utc(2026, 3, 3));
      expect(await checks.watchForProperty(ranch).first, hasLength(3));
    });

    test('S17-1: a live check under a deleted link or entry, as another '
        'phone may leave it, is not read', () async {
      await checks.save(round, box1, eggs);
      final link = (await links()).single;
      await c.data.writer.softDelete(
        c.db.entryFeatures,
        link.id,
        c.stamps.stamp,
      );
      expect(await checks.getForProperty(ranch), isEmpty);
      expect(await found(round), isEmpty);
      final second = await addRound();
      await checks.save(second, box1, eggs);
      await c.data.entries.softDelete(second);
      expect(await checks.getForProperty(ranch), isEmpty);
      expect(await checks.roundOn(ranch, DateTime(2026, 8, 12)), isNull);
    });

    test('S17-1: watchForProperty emits again for a check and for its '
        "round's date", () async {
      final dates = <List<DateTime>>[];
      final sub = checks
          .watchForProperty(ranch)
          .listen((all) => dates.add([for (final c in all) c.date]));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await checks.save(round, box1, empty);
      await pumpEventQueue();
      await c.data.entries.update(
        round,
        c.countEntry(ranch, date: DateTime.utc(2026, 8, 13)),
      );
      await pumpEventQueue();
      expect(dates.first, isEmpty);
      expect(dates, contains(equals([DateTime.utc(2026, 8, 12)])));
      expect(dates.last, [DateTime.utc(2026, 8, 13)]);
    });
  });

  test(
    "S17-1: today's round is the live entry of that date with a check, the "
    'latest of two; none for a day, a property or an entry without',
    () async {
      final day = DateTime(2026, 8, 12);
      Future<String?> today([String? of]) async =>
          (await checks.roundOn(of ?? ranch, day))?.id;
      await c.links.setFeatures(round, [box1]);
      expect(await today(), isNull);
      await checks.save(round, box1, empty);
      await checks.save(round, box2, empty);
      expect(await today(), round);
      final later = await addRound();
      expect(await today(), round);
      await checks.save(later, box1, empty);
      expect(await today(), later);
      expect((await checks.watchRoundOn(ranch, day).first)?.id, later);
      expect(await today(await c.property('Creek Place')), isNull);
      expect(await checks.roundOn(ranch, DateTime(2026, 8, 13)), isNull);
      c.tick();
      await checks.remove(later, box1);
      expect(await today(), round);
      await c.entryService.softDelete(round);
      expect(await today(), isNull);
    },
  );

  test('S17-8: the report reads the live checks and what each box is for, and '
      "no other property's", () async {
    final facts = FeatureFactRepository(
      c.db,
      clock: checks.clock,
      currentUserId: checks.currentUserId,
    );
    await facts.set(box1, FeatureFactKeys.targetSpecies, _bluebird);
    final saved = await checks.save(round, box1, eggs);
    await checks.save(round, box2, empty);
    await checks.remove(round, box2);
    final deleted = await addRound();
    await checks.save(deleted, box2, eggs);
    await c.entryService.softDelete(deleted);
    final other = await c.property('Other Ranch');
    await checks.save(
      await addRound(of: other),
      await addBox(other, 'Box 1'),
      eggs,
    );

    final inputs = await ReportService(
      db: c.db,
      answers: ReportAnswerRepository(
        c.db,
        clock: checks.clock,
        currentUserId: checks.currentUserId,
      ),
    ).readInputs(ranch, 2026, form: pwd888);
    final check = inputs!.boxChecks.single;
    expect((check.id, check.entryId, check.featureId), (saved.id, round, box1));
    expect(check.finding, eggs);
    expect(check.updatedAt, isNotNull);
    expect(inputs.boxTargets, {box1: _bluebird});
  });

  group('S17-6: a round started with its first box (startRound)', () {
    test('S17-6: the entry, its link and its check are written together, '
        'with where the phone was', () async {
      final check = await c.census.startRound(
        c.countEntry(ranch),
        box1,
        eggs,
        loggedPosition: LoggedFix.tryCreate(30.75, -98.67, 5),
      );
      final entry = (await c.entryService.entries.getEntry(check.entryId))!;
      expect(entry.loggedLatitude, 30.75);
      expect((await found(entry.id)).keys, [box1]);
    });

    test('S17-6: a box that is gone, or another place, is refused and leaves '
        'no entry', () async {
      final before = await c.db.select(c.db.logEntries).get();
      for (final place in ['no-such-place', await c.feeder(ranch)]) {
        await expectLater(
          c.census.startRound(c.countEntry(ranch), place, empty),
          throwsA(isA<WriteRefused>()),
        );
      }
      final after = await c.db.select(c.db.logEntries).get();
      expect(after.length, before.length);
    });
  });
}
