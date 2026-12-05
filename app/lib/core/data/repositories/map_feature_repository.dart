import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/map/geojson.dart';
import '../../domain/map/geometry.dart';
import '../../domain/map/map_feature.dart';
import '../database.dart';
import '../mappers.dart';
import 'stamped_repository.dart';

/// The fields a user edits on a map feature (MAP-2, MAP-4; S03-9, S03-10).
final class MapFeatureFields {
  const MapFeatureFields({
    required this.type,
    required this.name,
    this.geometry,
    this.notes,
    this.activity,
    this.practiceKey,
  });

  final MapFeatureType type;

  /// The shape as GeoJSON text, e.g. `toGeoJson(shape)` or a shape from an
  /// import. It is read tolerantly and written in D15's form. Required to
  /// add a feature; on an update, null keeps the stored shape as it is.
  final String? geometry;

  final String name;
  final String? notes;

  /// One of the 7 activities, or null for "No activity" (O10).
  final Activity? activity;

  /// The linked practice; it needs an activity (M2).
  final String? practiceKey;
}

/// A stored feature: the row as stored, and as the map's rules read it
/// ([MapFeatureMapping.toInfo]).
final class StoredMapFeature {
  StoredMapFeature(this.row) : info = row.toInfo();

  final MapFeature row;
  final MapFeatureInfo info;

  String get id => row.id;
  String get propertyId => row.propertyId;

  /// When it was deleted, or null. A deleted feature is still read by id,
  /// so an entry can name it ("Feeder 4 (deleted)", Q57).
  DateTime? get deletedAt => row.deletedAt;

  @override
  String toString() =>
      'StoredMapFeature(${row.id}, ${row.type}, deleted: '
      '${row.deletedAt != null})';
}

/// The map's features (S03-7 AC4; M2, M10, D15, D16).
///
/// Shapes are written strictly and read tolerantly: `add` and `update` write
/// D15's written form and refuse a shape that can't be read, doesn't match
/// the type's kind, or breaks the drawing rules (S03-6 AC3, AC4). Reading
/// never throws on a row, and a row whose type or shape this version can't
/// read is never rewritten unless the user changes that field.
class MapFeatureRepository extends StampedRepository {
  MapFeatureRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Stores a new feature of property [propertyId] and returns it.
  ///
  /// Throws an [ArgumentError], writing nothing, when [fields] has no shape
  /// or one that can't be read, its kind doesn't match the type, a line or
  /// an area fails S03-6 AC3 or AC4, or a field fails the feature form's
  /// checks (`validateFeatureFields`, D11). Throws a [StateError] when there
  /// is no such property.
  Future<StoredMapFeature> add(
    String propertyId,
    MapFeatureFields fields,
  ) async {
    final text = fields.geometry;
    if (text == null) {
      throw ArgumentError.value(text, 'geometry', 'A feature needs a shape');
    }
    final shape = _read(text);
    _checkShape(fields.type, shape);
    _checkFields(fields, all: true);
    final s = await stamp();
    return db.transaction(() async {
      final property = await (db.select(
        db.properties,
      )..where((p) => p.id.equals(propertyId))).getSingleOrNull();
      if (property == null || property.deletedAt != null) {
        throw StateError('No property $propertyId');
      }
      final row = await writer.insert(
        db.mapFeatures,
        MapFeaturesCompanion(
          propertyId: Value(propertyId),
          type: Value(fields.type.name),
          geometry: Value(toGeoJson(shape)),
          name: Value(fields.name),
          notes: Value(fields.notes),
          activity: Value(fields.activity),
          practiceKey: Value(fields.practiceKey),
        ),
        s,
      );
      return StoredMapFeature(row);
    });
  }

  /// Replaces the fields of feature [id] and returns it. Only what differs
  /// is written; a change to the shape keeps the earlier one in `changes`
  /// (M10), and one to anything else keeps none.
  ///
  /// - A stored type this version doesn't know is kept while [fields] has
  ///   the type it reads as (its kind's "other" type, D16, D17).
  /// - With no `geometry` in [fields], the stored shape is kept as it is,
  ///   even one this version can't read (D16).
  /// - Only the checks that read a changed column run (S03-31 AC8), so a
  ///   stored value that breaks a rule never stops a change to another.
  ///
  /// Throws an [ArgumentError], writing nothing, when the new shape can't be
  /// read, the kind would change (D15), the type doesn't match the kind, or
  /// a changed field fails its check; a [StateError] when there is no such
  /// feature (or it is deleted).
  Future<StoredMapFeature> update(String id, MapFeatureFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await _byId(id);
      if (row == null || row.deletedAt != null) {
        throw StateError('No map feature $id');
      }
      final stored = row.toInfo();
      final kind = stored.kind;
      if (fields.type.kind != kind) {
        throw ArgumentError.value(
          fields.type.name,
          'type',
          "A ${kind.label.toLowerCase()} feature can't be a "
              '${fields.type.kind.label.toLowerCase()} type',
        );
      }
      final text = fields.geometry;
      final Geometry? shape = text == null ? null : _read(text);
      if (shape != null && shape.kind != kind) {
        throw ArgumentError.value(
          text,
          'geometry',
          "A feature's kind never changes: this "
              '${kind.label.toLowerCase()} can\'t take a '
              '${shape.kind.label.toLowerCase()} shape',
        );
      }
      final values = MapFeaturesCompanion(
        // The stored name is kept while it reads as the chosen type.
        type: Value(
          typeNameToStore(
            storedName: row.type,
            readAs: stored.type,
            saved: fields.type,
          ),
        ),
        geometry: Value(shape == null ? row.geometry : toGeoJson(shape)),
        name: Value(fields.name),
        notes: Value(fields.notes),
        activity: Value(fields.activity),
        practiceKey: Value(fields.practiceKey),
      );
      final changed = (await writer.changedColumns(
        db.mapFeatures,
        id,
        values,
      ))!;
      if (changed.contains('geometry')) _checkShape(fields.type, shape!);
      _checkFields(fields, changed: changed);
      return StoredMapFeature(
        (await writer.update(db.mapFeatures, id, values, s))!,
      );
    });
  }

  /// Moves feature [id] to the shape [geometry] (S03-10 AC5's "Move"),
  /// keeping every other field as stored: a type this version doesn't know
  /// stays as it is (D16). Throws as [update] does.
  Future<StoredMapFeature> setGeometry(String id, String geometry) async {
    final row = await _byId(id);
    if (row == null || row.deletedAt != null) {
      throw StateError('No map feature $id');
    }
    return update(
      id,
      MapFeatureFields(
        type: row.toInfo().type,
        name: row.name,
        geometry: geometry,
        notes: row.notes,
        activity: row.activity,
        practiceKey: row.practiceKey,
      ),
    );
  }

  /// Marks feature [id] deleted. Its links to entries stay, so an entry
  /// still names it (Q57), and a restore brings everything back.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await writer.softDelete(db.mapFeatures, id, s);
  }

  /// Property [propertyId]'s features that aren't deleted, oldest
  /// `created_at` first, then by id. Every row is returned, whatever its
  /// type or shape (D16). With [includeDeleted], deleted ones too, so an
  /// entry's form can name a deleted feature it is linked to (S03-10 AC8).
  Stream<List<StoredMapFeature>> watchForProperty(
    String propertyId, {
    bool includeDeleted = false,
  }) =>
      (db.select(db.mapFeatures)
            ..where(
              (f) => includeDeleted
                  ? f.propertyId.equals(propertyId)
                  : f.propertyId.equals(propertyId) & f.deletedAt.isNull(),
            )
            ..orderBy([
              (f) => OrderingTerm.asc(f.createdAt),
              (f) => OrderingTerm.asc(f.id),
            ]))
          .watch()
          .map((rows) => [for (final row in rows) StoredMapFeature(row)]);

  /// Feature [id], deleted or not, or null when there is none.
  Future<StoredMapFeature?> getFeature(String id) async {
    final row = await _byId(id);
    return row == null ? null : StoredMapFeature(row);
  }

  /// [getFeature], emitted again whenever the feature changes (S03-17 AC4:
  /// a photo's location follows a moved feature).
  Stream<StoredMapFeature?> watchFeature(String id) =>
      (db.select(db.mapFeatures)..where((f) => f.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => row == null ? null : StoredMapFeature(row));

  Future<MapFeature?> _byId(String id) => (db.select(
    db.mapFeatures,
  )..where((f) => f.id.equals(id))).getSingleOrNull();

  /// The shape in [text], or an [ArgumentError] when it can't be read.
  static Geometry _read(String text) {
    try {
      return geometryFromGeoJson(text);
    } on FormatException catch (e) {
      throw ArgumentError.value(text, 'geometry', e.message);
    }
  }

  /// S03-6 AC8 (the type's kind), AC3 (a line) and AC4 (an area, each
  /// ring of each part). The point limit blocks here, where shapes are
  /// written, though `areaProblem` no longer checks it (S04-28 AC1).
  static void _checkShape(MapFeatureType type, Geometry shape) {
    validateFeature(type: type, geometry: shape);
    final problem = switch (shape) {
      PointGeometry() => null,
      LineGeometry(:final points) => validateLine(points),
      AreaGeometry() => areaPointCountProblem(shape) ?? areaProblem(shape),
    };
    if (problem != null) {
      throw ArgumentError.value(toGeoJson(shape), 'geometry', problem);
    }
  }

  /// The feature form's checks (S03-6 AC10, D11): every one with [all],
  /// otherwise those that read a column in [changed].
  static void _checkFields(
    MapFeatureFields fields, {
    bool all = false,
    Set<String> changed = const {},
  }) {
    final errors = validateFeatureFields(
      type: fields.type,
      name: fields.name,
      activity: fields.activity,
      practiceKey: fields.practiceKey,
      notes: fields.notes ?? '',
    );
    bool runs(List<String> columns) => all || columns.any(changed.contains);
    for (final (field, value, columns, message) in [
      ('name', fields.name, const ['name'], errors.name),
      (
        'practiceKey',
        fields.practiceKey,
        const ['activity', 'practice_key'],
        errors.practice,
      ),
      ('notes', fields.notes, const ['notes'], errors.notes),
    ]) {
      if (message != null && runs(columns)) {
        throw ArgumentError.value(value, field, message);
      }
    }
  }
}
