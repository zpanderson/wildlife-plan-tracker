import '../domain/photos/prepared_photo.dart';
import 'database.dart';
import 'repositories/map_feature_repository.dart';
import 'repositories/photo_repository.dart';

/// Writes that take a map feature and its photos together (S03-17; D10:
/// a service owns a write across repositories).
class FeatureService {
  FeatureService({
    required this.db,
    required this.features,
    required this.photos,
  });

  final AppDatabase db;
  final MapFeatureRepository features;
  final PhotoRepository photos;

  /// Marks feature [featureId] deleted with its photos, all with the same
  /// `deleted_at`, in one transaction (S03-17 AC5, Q63, D3). Their files
  /// stay (S03-15 AC10); its links to entries stay, and entries keep their
  /// own photos. Returns the delete's time, or null when it was already
  /// deleted or doesn't exist.
  Future<DateTime?> softDelete(String featureId) => db.transaction(() async {
    final before = await features.getFeature(featureId);
    if (before == null || before.deletedAt != null) return null;
    await features.softDelete(featureId);
    final deletedAt = (await features.getFeature(featureId))?.deletedAt;
    if (deletedAt != null) {
      await photos.softDeleteForFeature(featureId, deletedAt);
    }
    return deletedAt;
  });

  /// Stores [prepared] on feature [featureId], after its other photos
  /// (S03-17 AC2). "Include in report" is off for a feature's photos (Q68).
  Future<List<Photo>> addPhotos(
    String featureId,
    List<PreparedPhoto> prepared,
  ) => photos.addAll(prepared, featureId: featureId);
}
