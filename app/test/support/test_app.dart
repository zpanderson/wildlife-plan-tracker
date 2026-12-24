// Shared setup for widget tests that pump the app or its screens: an
// in-memory database, a fixed clock, the catalog read from disk, and fakes
// for the file picker, file store, device id store, document opener,
// network check, URL launcher, the backup's service, share sheet and
// picker, and the address lookup (unavailable, S04-1 AC6).
import 'dart:async';
import 'dart:convert' show jsonEncode, utf8;
import 'dart:io';
import 'dart:math' show max;

import 'package:crypto/crypto.dart' show sha256;
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/backup.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart'
    show screenAwakeProvider;
import 'package:wildlife_plan_tracker/core/app/debug_checks.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory.dart';
import 'package:wildlife_plan_tracker/core/catalog/county_directory_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/catalog/species_provider.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/work_details_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/more_details_store.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/completion_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart'
    show zoomButtonsProvider;
import 'package:wildlife_plan_tracker/core/data/write/row_writer.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/platform/device_id_store.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/network_check.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import 'address_lookup_fakes.dart';
import 'backup_fakes.dart';
import 'fixture_ecoregions.dart';
import 'notification_fakes.dart';
import 'screen_awake_fake.dart';
import 'plan_answer_fixtures.dart' show planForm;

export 'address_lookup_fakes.dart';
export 'backup_fakes.dart';
export 'notification_fakes.dart';

/// An in-memory database for a widget test, closed when the test ends.
///
/// Streams close synchronously: by default drift waits a zero-length timer
/// before closing a query stream, which a widget test reports as a timer
/// still pending after the tree is disposed.
AppDatabase newTestDatabase() {
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  // After a failed test, work started inside the test's fake-async zone can
  // hold drift's lock forever; don't let close() hang the next test.
  addTearDown(
    () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
  );
  return db;
}

/// The starter catalog, read from disk so widget tests need no asset I/O.
Catalog diskCatalog() =>
    parseCatalog(File('assets/catalog/practices.json').readAsStringSync());

/// The questions about each job, read from disk (S10-4), so widget tests
/// need no asset I/O.
WorkDetails diskWorkDetails() =>
    parseWorkDetails(File(workDetailsAssetPath).readAsStringSync());

/// The bundled references, read from disk (S02-19).
References diskReferences() =>
    parseReferences(File('assets/catalog/references.json').readAsStringSync());

/// The bundled species file, read from disk (S07-2), so widget tests need
/// no asset I/O.
SpeciesCatalog diskSpeciesCatalog() =>
    parseSpeciesCatalog(File('assets/catalog/species.json').readAsStringSync());

/// A [PlanFilePicker] that returns [nextFiles], or else [next] alone (null
/// means canceled), and records what each pick asked for.
class FakePlanFilePicker implements PlanFilePicker {
  PickedFile? next;

  /// The files the next picks return, in the picker's order. Overrides
  /// [next] when set.
  List<PickedFile>? nextFiles;
  var calls = 0;

  /// The extensions and multiple-selection flag of each pick, in order.
  final requests = <({List<String> extensions, bool allowMultiple})>[];

  @override
  Future<List<PickedFile>?> pickFiles({
    required List<String> extensions,
    required bool allowMultiple,
  }) async {
    calls++;
    requests.add((extensions: extensions, allowMultiple: allowMultiple));
    final files = nextFiles;
    if (files != null) return files;
    final file = next;
    return file == null ? null : [file];
  }
}

/// A picked file named [name], [size] bytes long (default 2,400,000).
PickedFile pickedFile(String name, {int size = 2400000}) => PickedFile(
  name: name,
  sizeBytes: size,
  openRead: () => Stream.value(List.filled(4, 0)),
);

/// A [FileStore] that remembers which copies exist, by path, without files.
/// A copy's size is the one the picker gave; when it gave none, the file is
/// read to count its bytes. [sweep] sees each copy as modified at
/// [modified] (default: when it was saved, by [clock]).
class FakeFileStore implements FileStore {
  FakeFileStore({DateTime Function()? clock})
    : clock = clock ?? (() => DateTime.utc(2026, 11, 28, 15));

  /// Copies that exist, by path under the app's folder, with their size.
  final files = <String, int>{};
  final deleted = <String>[];

  /// When each copy was last modified, by path.
  final modified = <String, DateTime>{};
  final DateTime Function() clock;

  static const root = '/app-docs';

  @override
  Future<int> save(FileKey key, PickedFile file) async {
    final size =
        file.sizeBytes ??
        await file.openRead().fold<int>(0, (n, chunk) => n + chunk.length);
    files[key.relativePath] = size;
    modified[key.relativePath] = clock();
    return size;
  }

  @override
  Future<File> open(FileKey key) async => File('$root/${key.relativePath}');

  @override
  Future<bool> exists(FileKey key) async => files.containsKey(key.relativePath);

  @override
  Future<void> delete(FileKey key) async {
    files.remove(key.relativePath);
    deleted.add(key.relativePath);
  }

  /// A stand-in content hash (S03-7 AC13): the copies have no bytes here,
  /// so it is the SHA-256 of the path, the same for the same copy.
  @override
  Future<String?> sha256Of(FileKey key) async =>
      files.containsKey(key.relativePath)
      ? sha256.convert(utf8.encode(key.relativePath)).toString()
      : null;

  @override
  Future<List<String>> sweep(
    bool Function(StoredFileEntry file) removes,
  ) async {
    final swept = [
      for (final path in files.keys)
        if (removes((relativePath: path, modified: modified[path] ?? clock())))
          path,
    ];
    for (final path in swept) {
      files.remove(path);
      deleted.add(path);
    }
    return swept;
  }
}

/// A [DeviceIdStore] in memory: [id] is the file's content, null when
/// there is no file. Reads and writes fail with [error] when it is set.
class FakeDeviceIdStore implements DeviceIdStore {
  FakeDeviceIdStore([this.id]);

  String? id;
  var writes = 0;
  Object? error;

  @override
  Future<String?> read() async {
    if (error case final e?) throw e;
    return id;
  }

  @override
  Future<void> write(String deviceId) async {
    if (error case final e?) throw e;
    writes++;
    id = deviceId;
  }
}

/// A [DocumentOpener] that records calls and returns [result].
class FakeDocumentOpener implements DocumentOpener {
  var result = DocumentOpenResult.opened;
  final calls = <({String path, String? mimeType})>[];

  @override
  Future<DocumentOpenResult> open(String path, {String? mimeType}) async {
    calls.add((path: path, mimeType: mimeType));
    return result;
  }
}

/// A [NetworkCheck] that answers [online] and records the URLs it checked.
class FakeNetworkCheck implements NetworkCheck {
  var online = true;
  final checked = <Uri>[];

  /// When set, each check waits for it and answers what it completes with
  /// (a slow check, S03-32 AC10).
  Completer<bool>? answerLater;

  @override
  Future<bool> isOnline(Uri url) async {
    checked.add(url);
    final later = answerLater;
    if (later != null) return later.future;
    return online;
  }
}

/// Stands in for `launchUrl`: records each call and returns [result], or
/// throws [error] when set.
class FakeUrlLauncher {
  var result = true;
  Object? error;
  final calls = <({Uri url, LaunchMode mode})>[];

  Future<bool> call(Uri url, {LaunchMode mode = LaunchMode.platformDefault}) {
    calls.add((url: url, mode: mode));
    final thrown = error;
    if (thrown != null) return Future.error(thrown);
    return Future.value(result);
  }
}

/// A [LinkOpener] that records the URLs it was asked to open.
class FakeLinkOpener implements LinkOpener {
  var result = LinkOpenResult.opened;
  final opened = <Uri>[];

  @override
  Future<LinkOpenResult> open(Uri url) async {
    opened.add(url);
    return result;
  }
}

/// The app with test doubles, plus repositories on the same database for
/// setting up and checking data.
///
/// [catalog] replaces the catalog read from disk (it may return a future
/// that fails or never completes). The county directory is read from disk
/// and the ecoregion data is the fixture in `fixture_ecoregions.dart`,
/// unless [countyDirectory] or [ecoregionData] replace them. The references
/// are read from disk unless [references] replaces them. Links open
/// through the real [BrowserLinkOpener] on [network] and [launcher], unless
/// [linkOpener] is given.
class TestApp {
  TestApp({
    DateTime? now,
    this.catalog,
    this.workDetails,
    this.linkOpener,
    this.countyDirectory,
    this.ecoregionData,
    this.references,
    this.speciesCatalog,
    this.mapZoomButtons = false,
    this.moreDetailsOpen = true,
  }) : now = now ?? DateTime.utc(2026, 11, 28, 15),
       db = newTestDatabase();

  /// S08-12 (2026-12-21): the maps' "+" and "−" show unless "false" is
  /// stored, for the map tests whose layouts were measured with the full
  /// button stack (the gloves case). Off, the app's own default: shown only
  /// for a stored "true" (zoom_buttons_test.dart pins it).
  final bool mapZoomButtons;

  /// S08-4, S08-5 (2026-12-21): the folds that remember on the phone
  /// whether they were left open (Log work's "More details", the count's
  /// "Weather" and "Counting rules") open unless "false" is stored, as if
  /// left open, for the tests of the fields under them written before the
  /// folds. False is the app's own default, closed until opened
  /// (log_work_folds_test.dart and count_form_folds_test.dart pin it).
  final bool moreDetailsOpen;

  final FutureOr<Catalog> Function()? catalog;

  /// The questions about each job; the disk's when null (S10-4).
  final WorkDetails Function()? workDetails;
  final FutureOr<CountyDirectory> Function()? countyDirectory;
  final FutureOr<EcoregionData> Function()? ecoregionData;

  /// Replaces the references read from disk (S02-19); it may fail or never
  /// complete.
  final FutureOr<References> Function()? references;

  /// Replaces the species file read from disk (S07-5 AC9); it may fail.
  final FutureOr<SpeciesCatalog> Function()? speciesCatalog;
  final LinkOpener? linkOpener;
  final network = FakeNetworkCheck();
  final launcher = FakeUrlLauncher();

  /// The injected clock's time (UTC).
  DateTime now;
  final AppDatabase db;
  final picker = FakePlanFilePicker();
  late final store = FakeFileStore(clock: clock);
  final deviceIds = FakeDeviceIdStore();
  final opener = FakeDocumentOpener();

  /// Export and restore, the share sheet and the backup picker (S03-26).
  final backup = FakeBackupService();
  final shareSheet = FakeShareSheet();
  final backupPicker = FakeBackupFilePicker();

  /// The phone's notifications (S03-5).
  final notifications = FakeNotificationScheduler();

  /// The phone's address lookup (S04-1 AC6): unavailable unless a test
  /// makes it available, so no test reaches the plugin.
  final addressLookup = FakeAddressLookup(available: false);

  /// Whether the developer's checks show (`debugChecksProvider`, S04-1
  /// AC9): false, as in a release build, unless a test sets it.
  bool debugChecks = false;

  /// The phone's Android API level as the check screen reads it
  /// (`androidSdkVersionProvider`): unknown unless a test sets it.
  int? androidSdkVersion;

  /// The phone's screen, kept on while the tally shows (S07-9 AC2).
  final screenAwake = FakeScreenAwake();

  /// Where a new entry's form finds the phone (S03-19): nothing, at once,
  /// unless a test sets it before pumping.
  EntryLocation entryLocation = const NoEntryLocation();

  DateTime clock() => now;

  static final _directory = diskCountyDirectory();
  static CountyDirectory _diskDirectory() => _directory;
  Future<String> _user() async => 'local:test-user';

  late final properties = PropertyRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final plans = PlanRepository(db, clock: clock, currentUserId: _user);
  late final owners = PropertyOwnerRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final accounts = AppraisalAccountRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final propertyService = PropertyService(
    db: db,
    properties: properties,
    ownerRepository: owners,
    accountRepository: accounts,
  );
  late final documents = DocumentRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final entries = LogEntryRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final completions = CompletionRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final settings = LocalSettingsRepository(db, clock: clock);
  late final planDocuments = PlanDocumentRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final importService = PlanImportService(
    db: db,
    plans: plans,
    properties: properties,
    documents: documents,
    planDocuments: planDocuments,
    store: store,
  );

  List<Override> get overrides => [
    // From disk, as the app's other files: over 50 KB, a real asset never
    // loads in a widget test (S14-4).
    planFormProvider.overrideWith((ref) => planForm),
    if (moreDetailsOpen)
      moreDetailsStoreProvider.overrideWithValue(LeftOpenMoreDetails(settings)),
    if (mapZoomButtons)
      zoomButtonsProvider.overrideWith(
        (ref) => settings
            .watchValue(SettingKeys.mapZoomButtons)
            .map((stored) => stored != 'false'),
      ),
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock),
    planFilePickerProvider.overrideWithValue(picker),
    fileStoreProvider.overrideWithValue(store),
    deviceIdStoreProvider.overrideWithValue(deviceIds),
    documentOpenerProvider.overrideWithValue(opener),
    backupServiceProvider.overrideWithValue(backup),
    shareSheetProvider.overrideWithValue(shareSheet),
    backupFilePickerProvider.overrideWithValue(backupPicker),
    notificationSchedulerProvider.overrideWithValue(notifications),
    addressLookupProvider.overrideWithValue(addressLookup),
    androidSdkVersionProvider.overrideWith((ref) async => androidSdkVersion),
    debugChecksProvider.overrideWithValue(debugChecks),
    entryLocationProvider.overrideWithValue(entryLocation),
    catalogProvider.overrideWith((ref) => (catalog ?? diskCatalog)()),
    workDetailsProvider.overrideWith(
      (ref) => (workDetails ?? diskWorkDetails)(),
    ),
    countyDirectoryProvider.overrideWith(
      (ref) => (countyDirectory ?? _diskDirectory)(),
    ),
    ecoregionDataProvider.overrideWith(
      (ref) => (ecoregionData ?? fixtureEcoregionData)(),
    ),
    referencesProvider.overrideWith((ref) => (references ?? diskReferences)()),
    speciesCatalogProvider.overrideWith(
      (ref) => (speciesCatalog ?? diskSpeciesCatalog)(),
    ),
    networkCheckProvider.overrideWithValue(network),
    screenAwakeProvider.overrideWithValue(screenAwake),
    urlLauncherProvider.overrideWithValue(launcher.call),
    if (linkOpener case final opener?)
      linkOpenerProvider.overrideWithValue(opener),
  ];

  /// Pumps the whole app and waits for it to settle.
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A property with [name] (and other fields), stored directly, with
  /// [owners] and [accountNumbers] as rows (S03-29).
  Future<Property> addProperty(
    String name, {
    String? county,
    double? totalAcres,
    double? wildlifeAcres,
    String? ecoregion,
    List<String> owners = const [],
    List<String> accountNumbers = const [],
  }) => seedProperty(
    PropertyFields(
      name: name,
      county: county,
      totalAcres: totalAcres,
      wildlifeAcres: wildlifeAcres,
      ecoregion: ecoregion,
    ),
    owners: owners,
    accountNumbers: accountNumbers,
  );

  /// The write path below the repositories (S03-21).
  late final writer = RowWriter(db, sink: ChangeRecorder(db));

  Future<Stamp> _stamp() async => (at: stampTime(now), by: await _user());

  /// A property with [fields] as stored data, written below the
  /// repository's checks (S03-21 AC4), e.g. a Sprint 1 property that breaks
  /// a later rule, or a name longer than the form allows. [owners] become
  /// owner rows and [accountNumbers] account rows in the property's
  /// `countyFips`, as S03-7's upgrade makes them, also below the checks
  /// ([seedOwners], [seedAccounts]); the derived `owners` and
  /// `account_numbers` follow (S03-29).
  Future<Property> seedProperty(
    PropertyFields fields, {
    List<String> owners = const [],
    List<String> accountNumbers = const [],
  }) async {
    final property = await writer.insert(
      db.properties,
      PropertiesCompanion(
        name: Value(fields.name),
        county: Value(fields.county),
        countyFips: Value(fields.countyFips),
        appraisalDistrict: Value(fields.appraisalDistrict),
        appraisalDistrictWebsite: Value(fields.appraisalDistrictWebsite),
        appraisalDistrictPhone: Value(fields.appraisalDistrictPhone),
        appraisalDistrictAddress: Value(fields.appraisalDistrictAddress),
        totalAcres: Value(fields.totalAcres),
        wildlifeAcres: Value(fields.wildlifeAcres),
        ecoregion: Value(fields.ecoregion),
        ecoregionKey: Value(fields.ecoregionKey),
        reportRequired: Value(fields.reportRequired),
        reportDueMonth: Value(fields.reportDue?.month),
        reportDueDay: Value(fields.reportDue?.day),
        additionalCounties: Value(jsonEncode(fields.additionalCounties)),
        locationDescription: Value(fields.locationDescription),
        legalDescription: Value(fields.legalDescription),
        highFence: Value(fields.highFence),
        highFenceNote: Value(fields.highFenceNote),
        addressStreet: Value(fields.addressStreet),
        addressCity: Value(fields.addressCity),
        addressState: Value(fields.addressState),
        addressZip: Value(fields.addressZip),
      ),
      await _stamp(),
    );
    await seedOwners(property.id, [
      for (final name in owners) OwnerFields(name: name),
    ]);
    await seedAccounts(property.id, [
      for (final number in accountNumbers)
        AccountFields(number: number, countyFips: fields.countyFips),
    ]);
    return (await properties.getById(property.id))!;
  }

  /// Adds [owners] after property [propertyId]'s live owners, written below
  /// the repository's checks (S03-21 AC4), and derives `owners` again.
  Future<List<PropertyOwner>> seedOwners(
    String propertyId,
    List<OwnerFields> owners,
  ) async {
    final start = (await this.owners.getForProperty(propertyId)).length;
    final rows = [
      for (final (i, owner) in owners.indexed)
        await writer.insert(
          db.propertyOwners,
          PropertyOwnersCompanion(
            propertyId: Value(propertyId),
            position: Value(start + i + 1),
            name: Value(owner.name),
            mailingStreet: Value(owner.mailingStreet),
            mailingCity: Value(owner.mailingCity),
            mailingState: Value(owner.mailingState),
            mailingZip: Value(owner.mailingZip),
            phone: Value(owner.phone),
          ),
          await _stamp(),
        ),
    ];
    await this.owners.deriveOwners(propertyId);
    return rows;
  }

  /// Adds [accounts] after property [propertyId]'s live accounts, written
  /// below the repository's checks (S03-21 AC4), and derives
  /// `account_numbers` again.
  Future<List<AppraisalAccount>> seedAccounts(
    String propertyId,
    List<AccountFields> accounts,
  ) async {
    final start = (await this.accounts.getForProperty(propertyId)).length;
    final rows = [
      for (final (i, account) in accounts.indexed)
        await writer.insert(
          db.appraisalAccounts,
          AppraisalAccountsCompanion(
            propertyId: Value(propertyId),
            position: Value(start + i + 1),
            accountNumber: Value(account.number),
            countyFips: Value(account.countyFips),
          ),
          await _stamp(),
        ),
    ];
    await this.accounts.deriveAccountNumbers(propertyId);
    return rows;
  }

  /// A practice with [fields] at the end of draft [versionId], written below
  /// the repository's checks (S03-21 AC4), e.g. a location longer than the
  /// editor allows.
  Future<PlannedPractice> seedPractice(
    String versionId,
    PracticeFields fields,
  ) async {
    final orders = [
      for (final p in await plans.getPractices(versionId)) p.sortOrder,
    ];
    return writer.insert(
      db.plannedPractices,
      PlannedPracticesCompanion(
        planVersionId: Value(versionId),
        practiceKey: Value(newId()),
        activity: Value(fields.activity),
        catalogKey: Value(fields.catalogKey),
        description: Value(fields.description),
        targetAmount: Value(fields.targetAmount),
        unit: Value(fields.unit),
        location: Value(fields.location),
        years: Value(fields.years),
        windowStartMonth: Value(fields.window.startMonth),
        windowEndMonth: Value(fields.window.endMonth),
        frequencyKind: Value(fields.frequency.kind),
        frequencyCount: Value(fields.frequency.count),
        sortOrder: Value(orders.isEmpty ? 0 : orders.reduce(max) + 1),
      ),
      await _stamp(),
    );
  }

  /// The property's import draft as stored, or null.
  ///
  /// Widget tests read with plain queries: taking `.first` of a drift watch
  /// stream that the app also watches can stall later queries inside the
  /// test's fake-async zone.
  Future<PlanVersion?> draftOf(String propertyId) => plans.getDraft(propertyId);

  /// The id of the property's draft's first file (Sprint 1's one plan
  /// document), or null when it has none. The draft must exist.
  Future<String?> planDocumentIdOf(String propertyId) async {
    final draft = (await draftOf(propertyId))!;
    return (await planDocuments.documentsFor(draft.id)).firstOrNull?.id;
  }

  /// Makes [propertyId] the remembered current property.
  Future<void> setLastProperty(String propertyId) =>
      settings.setValue(SettingKeys.lastPropertyId, propertyId);

  /// Saves a plan for [propertyId] as version 1, from [startYear] to
  /// [endYear] (null: ongoing), with [practices] in that order. The chosen
  /// activities are the practices' activities. Returns the version and its
  /// practices.
  Future<(PlanVersion, List<PlannedPractice>)> addPlan(
    String propertyId, {
    int startYear = 2026,
    int? endYear,
    required List<PracticeFields> practices,
  }) async {
    final draft = await plans.getOrCreateDraft(propertyId);
    final activities = {for (final p in practices) p.activity};
    await plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: Value(startYear),
        endYear: Value(endYear),
        activities: Value([
          for (final activity in Activity.values)
            if (activities.contains(activity)) activity,
        ]),
      ),
    );
    final added = <PlannedPractice>[];
    for (final fields in practices) {
      added.add(await plans.addPractice(draft.id, fields));
    }
    return (await plans.activateDraft(draft.id), added);
  }

  /// Logs work for [practice] (or unplanned work under [activity]) on the
  /// date-only [date], stored directly. The clock moves on a second first,
  /// so each entry has its own `createdAt`.
  Future<LogEntry> logWork({
    required String propertyId,
    PlannedPractice? practice,
    Activity? activity,
    required DateTime date,
    double? amount,
    PracticeUnit? unit,
    String? description,
  }) {
    now = now.add(const Duration(seconds: 1));
    return entries.add(
      EntryFields(
        propertyId: propertyId,
        practiceKey: practice?.practiceKey,
        activity: practice?.activity ?? activity!,
        startDate: date,
        amount: amount,
        unit: unit ?? practice?.unit,
        description: description,
      ),
    );
  }
}

/// A practice's fields: [description] under [activity], measured in
/// [unit], with an optional [target].
PracticeFields practiceFields(
  String description,
  Activity activity, {
  PracticeUnit unit = PracticeUnit.acres,
  double? target,
  List<int> years = const [],
  String? location,
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  targetAmount: target,
  years: years,
  location: location,
);

/// Finds the [text] in the AppBar that is on screen.
Finder appBarText(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

/// Scrolls [finder] into view, then taps it and settles.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The text field labeled [label].
Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Opens the "File options" menu on the row of the attached file
/// [fileName] (S02-10 AC6, S02-11 AC3) and taps [option].
Future<void> fileOption(
  WidgetTester tester,
  String fileName,
  String option,
) async {
  final row = find.ancestor(
    of: find.text(fileName),
    matching: find.byType(ListTile),
  );
  await tapVisible(
    tester,
    find.descendant(of: row, matching: find.byTooltip('File options')),
  );
  await tester.tap(find.text(option));
  await tester.pumpAndSettle();
}

/// One file attached through [PlanImportService.attachFiles], for tests that
/// set up a single file. The app attaches whole picks (QA observation 39).
extension AttachDocument on PlanImportService {
  Future<Document> attachDocument(String draftId, PickedFile file) async =>
      (await attachFiles(draftId, [file])).single;
}

/// A [MoreDetailsStore] whose folds open unless "false" is stored (see
/// [TestApp.moreDetailsOpen]).
class LeftOpenMoreDetails extends MoreDetailsStore {
  LeftOpenMoreDetails(this._settings) : super(_settings);

  final LocalSettingsRepository _settings;

  @override
  Future<bool> isOpen(String form) async =>
      await _settings.getValue(MoreDetailsStore.keyOf(form)) != 'false';
}
