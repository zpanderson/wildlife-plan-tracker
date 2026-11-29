import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'database.dart';
import 'document_opener.dart';
import 'document_store.dart';
import 'plan_file_picker.dart';
import 'plan_import_service.dart';
import 'repositories/completion_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/local_settings_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/stamped_repository.dart';

/// File name of the app's SQLite database.
const databaseName = 'wildlife_plan_tracker';

/// The app's database. Tests override it with
/// `AppDatabase(NativeDatabase.memory())`.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(driftDatabase(name: databaseName));
  ref.onDispose(db.close);
  return db;
});

/// The current time in UTC. Tests override it with a fixed clock.
final clockProvider = Provider<Clock>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

final localSettingsRepositoryProvider = Provider<LocalSettingsRepository>(
  (ref) => LocalSettingsRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// The id stamped as `createdBy` / `updatedBy`: the per-install
/// `local:<uuid>` from `local_settings` (Q8). Tests override it.
final currentUserIdProvider = Provider<CurrentUserId>(
  (ref) => ref.watch(localSettingsRepositoryProvider).currentUserId,
);

final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DocumentRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => PlanRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

final logEntryRepositoryProvider = Provider<LogEntryRepository>(
  (ref) => LogEntryRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

final completionRepositoryProvider = Provider<CompletionRepository>(
  (ref) => CompletionRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Copies of attached files, in the app documents folder. Widget tests
/// override it with a fake.
final documentStoreProvider = Provider<DocumentStore>(
  (ref) => LocalDocumentStore(getApplicationDocumentsDirectory),
);

/// The system picker for plan documents. Widget tests override it.
final planFilePickerProvider = Provider<PlanFilePicker>(
  (ref) => const SystemPlanFilePicker(),
);

/// Opens documents in another app. Widget tests override it.
final documentOpenerProvider = Provider<DocumentOpener>(
  (ref) => const OpenFilexDocumentOpener(),
);

final planImportServiceProvider = Provider<PlanImportService>(
  (ref) => PlanImportService(
    db: ref.watch(databaseProvider),
    plans: ref.watch(planRepositoryProvider),
    properties: ref.watch(propertyRepositoryProvider),
    documents: ref.watch(documentRepositoryProvider),
    store: ref.watch(documentStoreProvider),
  ),
);
