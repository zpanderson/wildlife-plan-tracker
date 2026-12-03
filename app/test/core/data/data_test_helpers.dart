import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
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

/// The files under lib/ that write the `properties` column whose companion
/// field is [field] (`owners`, `accountNumbers`): a companion setting it
/// (`owners: Value(…)`) or SQL that sets it. Generated code and the
/// migration steps, which only read or copy it, are left out. S03-29 AC6
/// and AC24: a derived column has one writer, its derive function.
List<String> derivedColumnWrites(String field) {
  final column = field.replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => '_${m[0]!.toLowerCase()}',
  );
  final companion = RegExp('\\b$field:\\s*(?:const\\s+)?Value\\b');
  final sql = RegExp('SET\\s[^;\'"]*\\b$column\\s*=', caseSensitive: false);
  return [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          !file.path.endsWith('.g.dart') &&
          !file.path.endsWith('database.steps.dart'))
        if (file.readAsStringSync() case final source
            when companion.hasMatch(source) || sql.hasMatch(source))
          file.path.replaceAll(r'\', '/'),
  ]..sort();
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
  late final owners = PropertyOwnerRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );
  late final accounts = AppraisalAccountRepository(
    db,
    clock: stamps.clock,
    currentUserId: stamps.currentUserId,
  );

  /// A property with its owners and accounts in one transaction (S03-29).
  late final propertyService = PropertyService(
    db: db,
    properties: properties,
    ownerRepository: owners,
    accountRepository: accounts,
  );

  /// A property with owners named [ownerNames] and accounts numbered
  /// [accountNumbers] (in [fields]' county), through [propertyService]: the
  /// setup Sprint 1's `PropertyFields(owners:, accountNumbers:)` gave
  /// before S03-29.
  Future<Property> propertyWith(
    PropertyFields fields, {
    List<String> ownerNames = const [],
    List<String> accountNumbers = const [],
  }) => propertyService.save(
    fields: fields,
    owners: [for (final name in ownerNames) OwnerFields(name: name)],
    accounts: [
      for (final number in accountNumbers)
        AccountFields(number: number, countyFips: fields.countyFips),
    ],
  );

  /// Account rows numbered [numbers] (in [countyFips]) after property
  /// [propertyId]'s live accounts, written below the repository's checks
  /// (S03-21 AC4), as a restore or an earlier version could leave them;
  /// `account_numbers` is derived again.
  Future<List<AppraisalAccount>> seedAccounts(
    String propertyId,
    List<String> numbers, {
    String? countyFips,
  }) async {
    final start = (await accounts.getForProperty(propertyId)).length;
    final rows = [
      for (final (i, number) in numbers.indexed)
        await writer.insert(
          db.appraisalAccounts,
          AppraisalAccountsCompanion(
            propertyId: Value(propertyId),
            position: Value(start + i + 1),
            accountNumber: Value(number),
            countyFips: Value(countyFips),
          ),
          stamps.stamp,
        ),
    ];
    await accounts.deriveAccountNumbers(propertyId);
    return rows;
  }

  /// Owner rows named [names] after property [propertyId]'s live owners,
  /// written below the repository's checks; `owners` is derived again.
  Future<List<PropertyOwner>> seedOwners(
    String propertyId,
    List<String> names,
  ) async {
    final start = (await owners.getForProperty(propertyId)).length;
    final rows = [
      for (final (i, name) in names.indexed)
        await writer.insert(
          db.propertyOwners,
          PropertyOwnersCompanion(
            propertyId: Value(propertyId),
            position: Value(start + i + 1),
            name: Value(name),
          ),
          stamps.stamp,
        ),
    ];
    await owners.deriveOwners(propertyId);
    return rows;
  }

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
