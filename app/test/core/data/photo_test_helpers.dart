// Setup for S03-15's repository and sweep tests: a property with an entry
// and a map feature, and prepared photos to add to them.
import 'package:drift/drift.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';

import 'data_test_helpers.dart';

/// [TestData] with the photo and feature repositories.
class PhotoData {
  PhotoData([AppDatabase? db]) : data = TestData(db) {
    // Entries dated up to the end of 2026 aren't in the future.
    data.stamps.now = DateTime.utc(2026, 12, 31, 12);
  }

  final TestData data;
  AppDatabase get db => data.db;

  late final photos = PhotoRepository(
    data.db,
    clock: data.stamps.clock,
    currentUserId: data.stamps.currentUserId,
  );
  late final features = MapFeatureRepository(
    data.db,
    clock: data.stamps.clock,
    currentUserId: data.stamps.currentUserId,
  );

  Future<String> property([String name = 'Home Ranch']) async =>
      (await data.property(name)).id;

  Future<String> entry(String propertyId) async => (await data.entries.add(
    EntryFields(
      propertyId: propertyId,
      activity: Activity.supplementalFood,
      startDate: DateTime.utc(2026, 3, 14),
      endDate: DateTime.utc(2026, 3, 14),
      description: 'Filled the feeders',
    ),
  )).id;

  Future<String> feature(String propertyId, [String name = 'Feeder 4']) async =>
      (await features.add(
        propertyId,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          geometry: toGeoJson(PointGeometry(GeoPoint(30.75, -98.67))),
          name: name,
          activity: Activity.supplementalFood,
        ),
      )).id;

  /// The `file_states` row of [photoId], or null.
  Future<FileState?> stateOf(String photoId) => (db.select(
    db.fileStates,
  )..where((f) => f.fileId.equals(photoId))).getSingleOrNull();

  /// Every photo row of the entry or feature, deleted or not, by position.
  Future<List<Photo>> allOn({String? entryId, String? featureId}) =>
      (db.select(db.photos)
            ..where(
              (p) => entryId != null
                  ? p.logEntryId.equals(entryId)
                  : p.mapFeatureId.equals(featureId!),
            )
            ..orderBy([(p) => OrderingTerm.asc(p.position)]))
          .get();

  Future<void> close() => data.close();
}

var _hashSeed = 0;

/// A prepared photo for [propertyId]: a camera JPEG by default.
PreparedPhoto prepared(
  String propertyId, {
  String? id,
  PhotoOrigin origin = PhotoOrigin.camera,
  String fileName = 'IMG_0001.jpg',
  PhotoType type = PhotoType.jpeg,
  int sizeBytes = 3000000,
  int? displaySizeBytes = 400000,
  GalleryCopyState? galleryCopy = GalleryCopyState.saved,
  DateTime? takenAt,
  PhotoValueSource? takenAtSource,
  GeoPoint? location,
  PhotoValueSource? locationSource,
  double? accuracy,
}) => PreparedPhoto(
  id: id ?? newId(),
  propertyId: propertyId,
  origin: origin,
  fileName: fileName,
  type: type,
  sizeBytes: sizeBytes,
  contentHash: (_hashSeed++).toRadixString(16).padLeft(64, '0'),
  size: PixelSize(4032, 3024),
  orientation: 6,
  displaySizeBytes: displaySizeBytes,
  takenAt: takenAt,
  takenAtSource: takenAtSource,
  location: location,
  locationSource: locationSource,
  locationAccuracyMetres: accuracy,
  galleryCopy: origin == PhotoOrigin.gallery ? null : galleryCopy,
);
