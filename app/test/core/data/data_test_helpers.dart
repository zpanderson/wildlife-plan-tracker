import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

/// S02-5 AC11's `releaseIfUnlinked`, which returned the released
/// document's stored local path. Since S03-23 the app calls
/// [PlanDocumentRepository.release], which returns the row, and never reads
/// `local_path` (AC2, D12); S02-5's tests read it here, so their assertions
/// stay as they were.
extension ReleaseIfUnlinked on PlanDocumentRepository {
  Future<String?> releaseIfUnlinked(String documentId) async =>
      (await release(documentId))?.localPath;
}

/// A UUID v4 string, lowercase as the `uuid` package writes it.
final uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

Matcher get isUuidV4 => matches(uuidV4);

/// A clock and current user that tests can move and switch.
class TestStamps {
  TestStamps({DateTime? now, this.user = 'user-1'})
    : now = now ?? DateTime.utc(2026, 3, 14, 10, 30, 15, 123);

  DateTime now;
  String user;

  DateTime clock() => now;
  Future<String> currentUserId() async => user;

  void advance(Duration duration) => now = now.add(duration);

  /// The stamp a repository would write with now.
  Stamp get stamp => (at: stampTime(now), by: user);
}

/// An in-memory database and its repositories, sharing one [TestStamps].
class TestData {
  /// On [db], an in-memory database by default (S03-26 uses one in a
  /// file).
  TestData([AppDatabase? db]) : db = db ?? AppDatabase(NativeDatabase.memory());

  final AppDatabase db;
  final stamps = TestStamps();

  late final properties = PropertyRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final documents = DocumentRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final plans = PlanRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final entries = LogEntryRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final completions = CompletionRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final planDocuments = PlanDocumentRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );

  /// The id of version [versionId]'s first file (Sprint 1's one plan
  /// document), or null.
  Future<String?> planDocumentIdOf(String versionId) async =>
      (await planDocuments.documentsFor(versionId)).firstOrNull?.id;

  Future<Property> property([String name = 'Home Ranch']) =>
      properties.create(PropertyFields(name: name));

  /// An active plan for [propertyId] from [startYear], with one practice
  /// per activity in [activities].
  Future<PlanVersion> activePlan(
    String propertyId, {
    int startYear = 2026,
    List<Activity> activities = const [Activity.habitatControl],
  }) async {
    final draft = await plans.getOrCreateDraft(propertyId);
    await plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: Value(startYear),
        activities: Value(activities),
      ),
    );
    for (final activity in activities) {
      await plans.addPractice(
        draft.id,
        PracticeFields(
          activity: activity,
          description: activity.label,
          unit: PracticeUnit.acres,
        ),
      );
    }
    return plans.activateDraft(draft.id);
  }

  /// Rows in [table] as raw SQL sees them, deleted or not.
  Future<int> rawCount(String table, [String where = '1']) async {
    final row = await db
        .customSelect('SELECT COUNT(*) AS n FROM $table WHERE $where')
        .getSingle();
    return row.read<int>('n');
  }

  /// The write path below the repositories, with the default change sink
  /// (S03-21). Tests use it to store rows the repositories now refuse
  /// (S03-21 AC4), such as data saved before a rule existed, or to reach a
  /// CHECK constraint, the database's backstop.
  late final writer = RowWriter(db, sink: ChangeRecorder(db));

  Future<void> close() => db.close();
}
