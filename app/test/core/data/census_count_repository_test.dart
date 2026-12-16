// S07-4 AC5, AC11, AC12: a survey's count lines (D58): a tap is one
// insert, a pair's total keeps the field's limit, the form's lines are
// checked again, and a line's count is kept in changes. S07-9 AC18: a tap
// reads its pair's live total as one row.
import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_count_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';

import '../../support/census_helpers.dart';
import '../../support/write_refusal_matchers.dart';

void main() {
  late CensusData c;
  late CensusCountRepository repo;
  late String ranch;
  late String surveyId;

  setUp(() async {
    c = CensusData();
    repo = c.census.counts;
    ranch = await c.property();
    surveyId = (await c.census.start(c.countEntry(ranch), spotlight)).detailId;
  });
  tearDown(() => c.close());

  test('S07-4 AC5: a tap is one line of 1 with the survey\'s property; a tap that would take a pair past 9,999 is refused (invalid)', () async {
    final id = await repo.addTap(surveyId, bucks);
    final line = (await repo.linesFor(surveyId)).single;
    expect(line.id, id);
    expect(line.count, 1);
    expect(line.propertyId, ranch);
    expect(line.surveyId, surveyId);
    await repo.setCount(surveyId, bucks, 9999);
    final before = await c.allLines(surveyId);
    await expectLater(
      repo.addTap(surveyId, bucks),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect(await c.allLines(surveyId), before);
    await repo.addTap(surveyId, does);
  });

  test('S07-4 AC11: lines out of shape (a count over 9,999 or below 0, no species or class) are refused (invalid), writing none', () async {
    for (final counts in [
      {bucks: 3, does: 10000},
      {bucks: -1},
      {(speciesKey: '', classKey: 'adultMale'): 1},
      {(speciesKey: 'white_tailed_deer', classKey: ' '): 1},
    ]) {
      await expectLater(
        repo.addCounts(surveyId, counts),
        throwsRefused(WriteRefusalReason.invalid),
      );
    }
    await expectLater(
      repo.applyChange(surveyId, bucks, from: 0, to: 10000),
      throwsRefused(WriteRefusalReason.invalid),
    );
    await repo.addCounts(surveyId, {bucks: 9999});
    await expectLater(
      repo.applyChange(surveyId, bucks, from: 0, to: 1),
      throwsRefused(WriteRefusalReason.invalid),
    );
    expect([for (final l in await c.allLines(surveyId)) l.count], [9999]);
  });

  test('S07-4 AC12: a line\'s count is kept in changes', () async {
    await repo.addCounts(surveyId, {does: 9});
    final line = (await repo.linesFor(surveyId)).single;
    c.tick();
    await repo.setCount(surveyId, does, 4);
    expect(await c.history('census_counts', line.id), ['count: 9 -> 4']);
  });

  group('S07-9 AC18: a tap reads its pair\'s live total as one row', () {
    late CensusData d;
    late _ReadLog log;
    late String survey;

    setUp(() async {
      log = _ReadLog();
      d = CensusData(AppDatabase(NativeDatabase.memory().interceptWith(log)));
      final ranch = await d.property();
      survey = (await d.census.start(d.countEntry(ranch), spotlight)).detailId;
      // 300 live lines of does and 2 deleted ones.
      final undone = <String>[];
      for (var i = 0; i < 302; i++) {
        d.tick();
        final id = await d.census.addTap(survey, does);
        if (i == 10 || i == 200) undone.add(id);
      }
      for (final id in undone) {
        await d.census.undoTap(id);
      }
    });
    tearDown(() => d.close());

    int liveTotal(List<CensusCountLine> lines) =>
        lines.fold(0, (sum, line) => sum + line.count);

    test('S07-9 AC18: with 300 live lines and 2 deleted, a tap reads the '
        'pair\'s total with one SUM, no read returns more than one row, and it '
        'writes one insert', () async {
      final all = await d.allLines(survey);
      expect(all.where((l) => l.deletedAt == null), hasLength(300));
      expect(all.where((l) => l.deletedAt != null), hasLength(2));

      d.tick();
      log.recording = true;
      final id = await d.census.addTap(survey, does);
      log.recording = false;

      expect(
        log.reads,
        isNotEmpty,
        reason: 'the tap reads the survey and the total',
      );
      for (final (statement, rows) in log.reads) {
        expect(rows, lessThanOrEqualTo(1), reason: statement);
      }
      expect(
        log.reads.where((r) => r.$1.contains('SUM(')),
        hasLength(1),
        reason: '${log.reads}',
      );
      expect(
        log.statements.where((s) => s.contains('INSERT INTO "census_counts"')),
        hasLength(1),
        reason: '${log.statements}',
      );
      final lines = await d.census.counts.linesFor(survey);
      expect(lines, hasLength(301));
      expect(liveTotal(lines), 301);
      expect(lines.last.id, id);
    });

    test(
      'S07-9 AC18: the limit holds as S07-4 AC5 says: a tap to 9,999 is '
      'taken, the next refused (invalid), and deleted lines add nothing',
      () async {
        // 9,998 live, with the 2 deleted lines beside them: were they added,
        // the next tap would pass 9,999.
        await d.census.setCount(survey, does, 9998);
        final before = await d.allLines(survey);
        expect(before.where((l) => l.deletedAt != null), isNotEmpty);
        await d.census.addTap(survey, does);
        expect(liveTotal(await d.census.counts.linesFor(survey)), 9999);
        final full = await d.allLines(survey);
        await expectLater(
          d.census.addTap(survey, does),
          throwsRefused(WriteRefusalReason.invalid),
        );
        expect(await d.allLines(survey), full);
        // Another pair is its own total.
        await d.census.addTap(survey, bucks);
      },
    );

    test('S07-9 AC18: setCount is unchanged: it reads the lines to lower them '
        'newest first', () async {
      final lines = await d.census.counts.linesFor(survey);
      log.recording = true;
      await d.census.setCount(survey, does, 298);
      log.recording = false;
      expect(
        log.reads.any((r) => r.$2 > 1),
        isTrue,
        reason: 'setCount reads the pair\'s lines',
      );
      final after = await d.census.counts.linesFor(survey);
      expect(liveTotal(after), 298);
      // The two newest lines went; the oldest stay.
      expect(
        [for (final l in after) l.id],
        [for (final l in lines.take(298)) l.id],
      );
    });
  });
}

/// Records each statement run, and each select's rows, while [recording].
class _ReadLog extends QueryInterceptor {
  var recording = false;

  /// Each select's statement and how many rows it returned.
  final reads = <(String, int)>[];

  /// Every statement run.
  final statements = <String>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final rows = await super.runSelect(executor, statement, args);
    if (recording) {
      reads.add((statement, rows.length));
      statements.add(statement);
    }
    return rows;
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (recording) statements.add(statement);
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (recording) statements.add(statement);
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (recording) statements.add(statement);
    return super.runCustom(executor, statement, args);
  }
}
