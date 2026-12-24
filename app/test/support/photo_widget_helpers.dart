// Widget-test setup for photos on entries and map features (S03-16,
// S03-17): the app with the map fakes, a fake camera and gallery, and an
// intake whose results the test sets.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_providers.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

import 'document_fakes.dart';
import 'fake_map_surface.dart';
import 'feature_helpers.dart';
import 'photo_fakes.dart';
import 'test_app.dart';

/// A [PhotoIntake] whose results the test sets: [next] makes the photos
/// for each pick (by default one camera or gallery JPEG per picked file),
/// and [hold], when set, keeps each call waiting until it completes. It
/// records the photos discarded.
class ScriptedPhotoIntake extends PhotoIntake {
  ScriptedPhotoIntake()
    : super(
        store: FakeFileStore(),
        exif: FakeExifReader(),
        sizes: FakeImageSizeReader(),
        displayCopies: FakeDisplayCopyMaker(),
        gallery: FakeGallerySaver(),
        location: FakePhotoLocation(),
        clock: () => DateTime.utc(2026, 3, 14, 20, 42, 7),
      );

  /// Makes the result of a pick; null gives one JPEG per picked file.
  PhotoIntakeResult Function(
    List<PickedPhoto> picked,
    PhotoIntakeTarget target,
    PhotoOrigin origin,
  )?
  next;

  /// When set, each call waits for it.
  Completer<void>? hold;

  final calls = <PhotoIntakeTarget>[];
  final discarded = <PreparedPhoto>[];

  @override
  Future<PhotoIntakeResult> prepare(
    List<PickedPhoto> picked,
    PhotoIntakeTarget target, {
    required PhotoOrigin origin,
  }) async {
    calls.add(target);
    final gate = hold;
    if (gate != null) await gate.future;
    final make = next;
    if (make != null) return make(picked, target, origin);
    return PhotoIntakeResult(
      photos: [
        for (final photo in picked)
          preparedPhoto(target.propertyId, origin: origin, name: photo.name),
      ],
    );
  }

  @override
  Future<void> discard(Iterable<PreparedPhoto> photos) async {
    discarded.addAll(photos);
  }
}

var _hash = 0;

/// A prepared JPEG of [propertyId], as S03-15 would leave it.
PreparedPhoto preparedPhoto(
  String propertyId, {
  PhotoOrigin origin = PhotoOrigin.gallery,
  String name = 'IMG_0001.jpg',
  DateTime? takenAt,
  GeoPoint? location,
  GalleryCopyState? galleryCopy,
}) => PreparedPhoto(
  id: newId(),
  propertyId: propertyId,
  origin: origin,
  fileName: name,
  type: PhotoType.jpeg,
  sizeBytes: 3000000,
  contentHash: (_hash++).toRadixString(16).padLeft(64, 'c'),
  size: PixelSize(4032, 3024),
  displaySizeBytes: 300000,
  takenAt: takenAt,
  takenAtSource: takenAt == null ? null : PhotoValueSource.exif,
  location: location,
  locationSource: location == null ? null : PhotoValueSource.exif,
  galleryCopy: origin == PhotoOrigin.camera
      ? (galleryCopy ?? GalleryCopyState.saved)
      : null,
);

/// A picked photo that is only a name.
PickedPhoto picked(String name) =>
    PickedPhoto(name: name, path: '/picked/$name', delete: () async {});

/// The app with the map's fakes, a fake camera and gallery ([source]) and
/// a scripted intake ([intake]).
class PhotoTestApp {
  PhotoTestApp({
    DateTime? now,
    bool zoomButtons = true,
    bool moreDetailsOpen = true,
  }) : map = FeatureTestApp(
         now: now,
         zoomButtons: zoomButtons,
         moreDetailsOpen: moreDetailsOpen,
       );

  final FeatureTestApp map;
  final source = FakePhotoSource();
  final intake = ScriptedPhotoIntake();

  /// Receipts and documents (S03-18).
  final attachments = FakeAttachmentService();

  TestApp get app => map.app;
  AppDatabase get db => map.db;

  late final photos = PhotoRepository(
    app.db,
    clock: app.clock,
    currentUserId: () async => 'local:test-user',
  );

  /// With [more] overrides besides its own.
  Future<void> pump(
    WidgetTester tester, {
    ThemeMode? themeMode,
    List<Override> more = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          photoSourceProvider.overrideWithValue(source),
          photoIntakeProvider.overrideWithValue(intake),
          attachmentServiceProvider.overrideWithValue(attachments),
          ...more,
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The gallery gives [names] on the next pick.
  void galleryGives(List<String> names) => source.gallery =
      PhotoSourceResult.picked([for (final n in names) picked(n)]);

  /// The camera gives one photo on the next pick.
  void cameraGives(String name) =>
      source.camera = PhotoSourceResult.picked([picked(name)]);

  /// An entry of [propertyId] on Mar 14, 2026.
  Future<LogEntry> entry(String propertyId, {String text = 'Filled feeders'}) =>
      app.entries.add(
        EntryFields(
          propertyId: propertyId,
          activity: Activity.supplementalFood,
          startDate: DateTime.utc(2026, 3, 14),
          description: text,
        ),
      );

  /// Saved photos on entry [entryId].
  Future<List<Photo>> onEntry(
    String propertyId,
    String entryId,
    List<PreparedPhoto> prepared,
  ) => photos.addAll(prepared, entryId: entryId);

  /// The rows of entry [entryId]'s photos, deleted or not.
  Future<List<Photo>> rowsOfEntry(String entryId) =>
      (db.select(db.photos)..where((p) => p.logEntryId.equals(entryId))).get();
}

/// The "Photos" section.
Finder get photoSection => find.byKey(const ValueKey('photo-section'));

/// "Add photos" in the section on screen, scrolled into view and tapped,
/// then [row] on the sheet.
Future<void> addPhotosVia(WidgetTester tester, String row) async {
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
}

/// Each thumbnail's semantics label, in order.
Finder thumbnail(String photoId) => find.byKey(ValueKey('photo-$photoId'));

/// Checks the tap-target and contrast guidelines on the screen as it is.
Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}
