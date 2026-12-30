import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart' show launchUrl;

import '../platform/device_id_store.dart';
import '../platform/document_opener.dart';
import '../platform/file_store.dart';
import '../platform/link_opener.dart';
import '../platform/network_check.dart';
import '../platform/plan_file_picker.dart';
import 'census_service.dart';
import 'content_hash_backfill.dart';
import 'database.dart';
import 'device_identity.dart';
import 'entry_service.dart';
import 'feature_service.dart';
import 'file_sweep.dart';
import 'map_filter_store.dart';
import 'map_layers_store.dart';
import 'more_details_store.dart';
import 'plan_import_service.dart';
import 'plan_reading_service.dart';
import 'property_service.dart';
import 'report_service.dart';
import 'repositories/appraisal_account_repository.dart';
import 'repositories/completion_repository.dart';
import 'repositories/document_repository.dart';
import 'repositories/entry_detail_repository.dart';
import 'repositories/entry_feature_repository.dart';
import 'repositories/feature_fact_repository.dart';
import 'repositories/feature_practice_repository.dart';
import 'repositories/local_settings_repository.dart';
import 'repositories/log_entry_repository.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/map_symbol_choice_repository.dart';
import 'repositories/nest_box_check_repository.dart';
import 'repositories/photo_repository.dart';
import 'repositories/plan_document_repository.dart';
import 'repositories/plan_repository.dart';
import 'repositories/property_species_repository.dart';
import 'repositories/property_owner_repository.dart';
import 'repositories/property_repository.dart';
import 'repositories/reminder_repository.dart';
import 'repositories/route_visibility_repository.dart';
import 'repositories/report_answer_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/stamped_repository.dart';
import 'store_lock.dart';

/// File name of the app's SQLite database.
const databaseName = 'wildlife_plan_tracker';

/// Opens the app's database the way the app always does: drift_flutter's
/// connection, and [AppDatabase]'s migration, which upgrades an older file
/// when it is first used. With [path], the same open on another file: a
/// restore opens and upgrades the backup's database this way before it
/// replaces anything (S03-26, D03-52), and the start checks a finished
/// restore opens.
AppDatabase openAppDatabase({String? path}) => AppDatabase(
  path == null
      // The app's own file, in the app's folder (S03-22 AC3's rules name it).
      ? driftDatabase(name: databaseName)
      : driftDatabase(
          name: databaseName,
          native: DriftNativeOptions(databasePath: () async => path),
        ),
);

/// The app's database. Tests override it with
/// `AppDatabase(NativeDatabase.memory())`.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = openAppDatabase();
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

/// The file that keeps this phone's device id, in the app's folder, left
/// out of Android's backup (S03-22). Tests override it with a fake.
final deviceIdStoreProvider = Provider<DeviceIdStore>(
  (ref) => FileDeviceIdStore(getApplicationDocumentsDirectory),
);

/// This phone's device id (S03-22, D4), worked out once per start: kept
/// when the file and `local_settings` match, renewed when they don't. It is
/// not the actor id ([currentUserIdProvider]). The app reads it right after
/// the first frame (`AppStartUp`).
///
/// A failure is never retried in this start (D03-2): Riverpod 3 would
/// otherwise retry an `Exception` such as a `FileSystemException` with
/// back-off for minutes, keeping `.future` pending and renewing the id each
/// time. It is worked out again on the next start.
final deviceIdProvider = FutureProvider<String>(
  (ref) => DeviceIdentity(
    store: ref.watch(deviceIdStoreProvider),
    settings: ref.watch(localSettingsRepositoryProvider),
  ).ensure(),
  retry: (_, _) => null,
);

final propertyRepositoryProvider = Provider<PropertyRepository>(
  (ref) => PropertyRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// A property's owners (S03-29 AC4).
final propertyOwnerRepositoryProvider = Provider<PropertyOwnerRepository>(
  (ref) => PropertyOwnerRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// A property's appraisal accounts (S03-29 AC24).
final appraisalAccountRepositoryProvider = Provider<AppraisalAccountRepository>(
  (ref) => AppraisalAccountRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Saves a property with its owners and accounts in one transaction
/// (S03-29 AC5, AC25).
final propertyServiceProvider = Provider<PropertyService>(
  (ref) => PropertyService(
    db: ref.watch(databaseProvider),
    properties: ref.watch(propertyRepositoryProvider),
    ownerRepository: ref.watch(propertyOwnerRepositoryProvider),
    accountRepository: ref.watch(appraisalAccountRepositoryProvider),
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

/// The files linked to each plan version (S02-5).
final planDocumentRepositoryProvider = Provider<PlanDocumentRepository>(
  (ref) => PlanDocumentRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Chore reminders (S02-5; used from Sprint 3).
final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(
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

/// The one store for the app's files, in the app documents folder (S03-23).
/// Widget tests override it with a fake.
final fileStoreProvider = Provider<FileStore>(
  (ref) => LocalFileStore(getApplicationDocumentsDirectory),
);

/// One at a time: the start-up sweep, and a backup's export, unpacking and
/// swap (S03-26).
final storeLockProvider = Provider<StoreLock>((ref) => StoreLock());

/// The start-up sweep of stored files (S03-23 AC3).
final fileSweepProvider = Provider<FileSweep>(
  (ref) => FileSweep(
    store: ref.watch(fileStoreProvider),
    documents: ref.watch(documentRepositoryProvider),
    planDocuments: ref.watch(planDocumentRepositoryProvider),
    clock: ref.watch(clockProvider),
    lock: ref.watch(storeLockProvider),
  ),
);

/// The pass that gives documents saved before S03-7 their content hash
/// (AC13), run after the first frame.
final contentHashBackfillProvider = Provider<ContentHashBackfill>(
  (ref) => ContentHashBackfill(
    store: ref.watch(fileStoreProvider),
    documents: ref.watch(documentRepositoryProvider),
    lock: ref.watch(storeLockProvider),
  ),
);

/// The map's features (S03-7).
final mapFeatureRepositoryProvider = Provider<MapFeatureRepository>(
  (ref) => MapFeatureRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Each property's own map icons (S04-9, O31).
final mapSymbolChoiceRepositoryProvider = Provider<MapSymbolChoiceRepository>(
  (ref) => MapSymbolChoiceRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// The links between entries and map features (S03-7).
final entryFeatureRepositoryProvider = Provider<EntryFeatureRepository>(
  (ref) => EntryFeatureRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// What the map's places are used for (S15-4, D102).
final featurePracticeRepositoryProvider = Provider<FeaturePracticeRepository>(
  (ref) => FeaturePracticeRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// What was found in each nest box and bat house (S17-1, D78).
final nestBoxCheckRepositoryProvider = Provider<NestBoxCheckRepository>(
  (ref) => NestBoxCheckRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// The places' own facts, such as what a box is for (S17-1, D109).
final featureFactRepositoryProvider = Provider<FeatureFactRepository>(
  (ref) => FeatureFactRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// The photos on entries and map features (S03-15 AC8).
final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => PhotoRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Saves an entry with the map features it names (S03-10 AC8) and its
/// photos (S03-16), and deletes and restores it with them.
final entryServiceProvider = Provider<EntryService>(
  (ref) => EntryService(
    db: ref.watch(databaseProvider),
    entries: ref.watch(logEntryRepositoryProvider),
    entryFeatures: ref.watch(entryFeatureRepositoryProvider),
    photos: ref.watch(photoRepositoryProvider),
    documents: ref.watch(documentRepositoryProvider),
    details: ref.watch(entryDetailRepositoryProvider),
    boxChecks: ref.watch(nestBoxCheckRepositoryProvider),
  ),
);

/// What a person said about each job (S10-1, D84). It is written through
/// [entryServiceProvider] and [censusServiceProvider], with the entry.
final entryDetailRepositoryProvider = Provider<EntryDetailRepository>(
  (ref) => EntryDetailRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// Saves a map feature with what it is used for (S15-5), deletes it with its
/// photos and a route's visible acres, and adds photos to it (S03-17, S07-4
/// AC8).
final featureServiceProvider = Provider<FeatureService>(
  (ref) => FeatureService(
    db: ref.watch(databaseProvider),
    features: ref.watch(mapFeatureRepositoryProvider),
    photos: ref.watch(photoRepositoryProvider),
    measurements: ref.watch(routeVisibilityRepositoryProvider),
    uses: ref.watch(featurePracticeRepositoryProvider),
    facts: ref.watch(featureFactRepositoryProvider),
  ),
);

/// Saves census records and the tally's taps (S07-4; D57, D58, D62).
final censusServiceProvider = Provider<CensusService>(
  (ref) => CensusService(
    db: ref.watch(databaseProvider),
    entryService: ref.watch(entryServiceProvider),
  ),
);

/// A route's visible acres by date (S07-4 AC9, D61).
final routeVisibilityRepositoryProvider = Provider<RouteVisibilityRepository>(
  (ref) => RouteVisibilityRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// A property's species list (S07-4 AC10, CEN-7).
final propertySpeciesRepositoryProvider = Provider<PropertySpeciesRepository>(
  (ref) => PropertySpeciesRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// The map's filters, per property, on this phone (S03-7 AC7).
final mapFilterStoreProvider = Provider<MapFilterStore>(
  (ref) => MapFilterStore(ref.watch(localSettingsRepositoryProvider)),
);

/// The overview's map layers on this phone (S04-45 AC2).
final mapLayersStoreProvider = Provider<MapLayersStore>(
  (ref) => MapLayersStore(ref.watch(localSettingsRepositoryProvider)),
);

/// Each form's "More details" fold, open or closed, on this phone (S08-2).
final moreDetailsStoreProvider = Provider<MoreDetailsStore>(
  (ref) => MoreDetailsStore(ref.watch(localSettingsRepositoryProvider)),
);

/// The system picker for plan documents. Widget tests override it.
final planFilePickerProvider = Provider<PlanFilePicker>(
  (ref) => const SystemPlanFilePicker(),
);

/// Opens documents in another app. Widget tests override it.
final documentOpenerProvider = Provider<DocumentOpener>(
  (ref) => const OpenFilexDocumentOpener(),
);

/// Checks a link's host before it is opened (S02-4). Widget tests override
/// it with a fake.
final networkCheckProvider = Provider<NetworkCheck>(
  (ref) => const HttpNetworkCheck(),
);

/// Launches a URL; `url_launcher`'s `launchUrl`. Widget tests override it.
final urlLauncherProvider = Provider<UrlLauncher>((ref) => launchUrl);

/// Opens web links in the browser after a network check (S02-4).
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => BrowserLinkOpener(
    networkCheck: ref.watch(networkCheckProvider),
    launch: ref.watch(urlLauncherProvider),
  ),
);

final planImportServiceProvider = Provider<PlanImportService>(
  (ref) => PlanImportService(
    db: ref.watch(databaseProvider),
    plans: ref.watch(planRepositoryProvider),
    properties: ref.watch(propertyRepositoryProvider),
    documents: ref.watch(documentRepositoryProvider),
    planDocuments: ref.watch(planDocumentRepositoryProvider),
    store: ref.watch(fileStoreProvider),
  ),
);

/// Saves what the person chose of a read plan (S14-4).
final planReadingServiceProvider = Provider<PlanReadingService>(
  (ref) => PlanReadingService(
    db: ref.watch(databaseProvider),
    imports: ref.watch(planImportServiceProvider),
    properties: ref.watch(propertyServiceProvider),
    plans: ref.watch(planRepositoryProvider),
  ),
);

/// A year's answers to the annual report (S06-1, S06-4).
final reportAnswerRepositoryProvider = Provider<ReportAnswerRepository>(
  (ref) => ReportAnswerRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);

/// The annual report's reads and writes that span tables: "Start from last
/// year" (S06-4) and the year's inputs (S06-5).
final reportServiceProvider = Provider<ReportService>(
  (ref) => ReportService(
    db: ref.watch(databaseProvider),
    answers: ref.watch(reportAnswerRepositoryProvider),
  ),
);

/// The built annual reports (S06-1, S06-13).
final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
    currentUserId: ref.watch(currentUserIdProvider),
  ),
);
