// Shared setup for widget tests that pump the app or its screens: an
// in-memory database, a fixed clock, the catalog read from disk, and fakes
// for the file picker, document store and document opener.
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_opener.dart';
import 'package:wildlife_plan_tracker/core/data/document_store.dart';
import 'package:wildlife_plan_tracker/core/data/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/data/plan_import_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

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

/// A [PlanFilePicker] that returns [next] (null means cancelled).
class FakePlanFilePicker implements PlanFilePicker {
  PickedFile? next;
  var calls = 0;

  @override
  Future<PickedFile?> pickPlanDocument() async {
    calls++;
    return next;
  }
}

/// A picked file named [name], [size] bytes long (default 2,400,000).
PickedFile pickedFile(String name, {int size = 2400000}) => PickedFile(
  name: name,
  sizeBytes: size,
  openRead: () => Stream.value(List.filled(4, 0)),
);

/// A [DocumentStore] that remembers which copies exist, without files.
class FakeDocumentStore implements DocumentStore {
  /// Copies that exist, by local path, with their size.
  final files = <String, int>{};
  final deleted = <String>[];

  static const root = '/app-docs';

  @override
  Future<StoredFile> save({
    required PickedFile file,
    required String propertyId,
    required String documentId,
    required String extension,
  }) async {
    final localPath = 'documents/$propertyId/$documentId.$extension';
    final size = file.sizeBytes ?? 0;
    files[localPath] = size;
    return StoredFile(localPath: localPath, sizeBytes: size);
  }

  @override
  Future<void> delete(String localPath) async {
    files.remove(localPath);
    deleted.add(localPath);
  }

  @override
  Future<String> absolutePath(String localPath) async => '$root/$localPath';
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

/// The app with test doubles, plus repositories on the same database for
/// setting up and checking data.
class TestApp {
  TestApp({DateTime? now})
    : now = now ?? DateTime.utc(2026, 11, 28, 15),
      db = newTestDatabase();

  /// The injected clock's time (UTC).
  DateTime now;
  final AppDatabase db;
  final picker = FakePlanFilePicker();
  final store = FakeDocumentStore();
  final opener = FakeDocumentOpener();

  DateTime clock() => now;
  Future<String> _user() async => 'local:test-user';

  late final properties = PropertyRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final plans = PlanRepository(db, clock: clock, currentUserId: _user);
  late final documents = DocumentRepository(
    db,
    clock: clock,
    currentUserId: _user,
  );
  late final settings = LocalSettingsRepository(db, clock: clock);
  late final importService = PlanImportService(
    db: db,
    plans: plans,
    properties: properties,
    documents: documents,
    store: store,
  );

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock),
    planFilePickerProvider.overrideWithValue(picker),
    documentStoreProvider.overrideWithValue(store),
    documentOpenerProvider.overrideWithValue(opener),
    catalogProvider.overrideWith((ref) => diskCatalog()),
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

  /// A property with [name] (and other fields), stored directly.
  Future<Property> addProperty(
    String name, {
    String? county,
    double? totalAcres,
    double? wildlifeAcres,
    String? ecoregion,
  }) => properties.create(
    PropertyFields(
      name: name,
      county: county,
      totalAcres: totalAcres,
      wildlifeAcres: wildlifeAcres,
      ecoregion: ecoregion,
    ),
  );

  /// The property's import draft as stored, or null.
  Future<PlanVersion?> draftOf(String propertyId) =>
      plans.watchDraft(propertyId).first;

  /// Makes [propertyId] the remembered current property.
  Future<void> setLastProperty(String propertyId) =>
      settings.setValue(SettingKeys.lastPropertyId, propertyId);

  /// The router of the pumped app.
  GoRouterLike router(WidgetTester tester) =>
      GoRouterLike(tester.element(find.byType(Navigator).first));
}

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

/// The text field labelled [label].
Finder field(String label) => find.widgetWithText(TextFormField, label);

/// Navigation helpers on the app's router.
class GoRouterLike {
  GoRouterLike(this._context);

  final BuildContext _context;

  void go(String location) => GoRouter.of(_context).go(location);

  String get location =>
      GoRouter.of(_context).routerDelegate.currentConfiguration.uri.toString();
}
