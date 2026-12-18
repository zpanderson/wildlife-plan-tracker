import 'package:drift/drift.dart';

import '../../domain/activity.dart';
import '../../domain/ids.dart';
import '../../domain/map/geojson.dart';
import '../../domain/map/geometry.dart';
import '../../domain/map/map_feature.dart';
import '../../domain/map/placement.dart';
import '../../domain/map/placement_checks.dart';
import '../../domain/map/placements.dart' show calendarDate;
import '../../domain/plan_rules.dart' show dateOnly;
import '../database.dart';
import '../mappers.dart';
import '../place_writes.dart';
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
/// ([MapFeatureMapping.toInfo]), with its live placements in date order
/// (S05-1 AC8). Without [placements], the info holds one placement from
/// the beginning holding the row's shape.
final class StoredMapFeature {
  StoredMapFeature(this.row, {List<Placement>? placements})
    : info = row.toInfo(placements: placements);

  final MapFeature row;
  final MapFeatureInfo info;

  /// Where the feature was over time: its live placements in date order,
  /// "from the beginning" first (S05-1 AC8, D35).
  List<Placement> get placements => info.placements;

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

  /// Stores a new feature of property [propertyId], on the map from the
  /// beginning, and returns it: [addPlaced] with no dates.
  ///
  /// Throws as [addPlaced] does.
  Future<StoredMapFeature> add(String propertyId, MapFeatureFields fields) =>
      addPlaced(propertyId, fields);

  /// Stores a new feature of property [propertyId] with its first
  /// placement, in one transaction, and returns it (S05-1 AC4).
  ///
  /// The first placement has the id [firstPlacementId] and holds the shape
  /// from [since] (null: from the beginning). With [takenDown], a "not
  /// there" placement from that date is written too, with a UUID v4 (a past
  /// year's "Add", S05-5, S05-11). Dates are work dates (D2), date-only.
  /// `map_features.geometry` gets the shape, as [deriveGeometry] works it
  /// out.
  ///
  /// Throws an [ArgumentError], writing nothing, when [fields] has no shape
  /// or one that can't be read, its kind doesn't match the type, a line or
  /// an area fails S03-6 AC3 or AC4, or a field fails the feature form's
  /// checks (`validateFeatureFields`, D11). Throws a [StateError] when
  /// there is no such property.
  ///
  /// Refuses the dates with a `WriteRefused` with the reason `invalid`
  /// (S05-9, D45), writing nothing, by S05-13's validations
  /// (`whenThereProblems`, `workDateProblem`): a date with a time of day,
  /// one the stored pattern can't hold (a year before 0), one after today,
  /// or [takenDown] not after [since]. Dates are read by their own fields
  /// (D2), so a local midnight today is today in any time zone.
  Future<StoredMapFeature> addPlaced(
    String propertyId,
    MapFeatureFields fields, {
    DateTime? since,
    DateTime? takenDown,
  }) async {
    final text = fields.geometry;
    if (text == null) {
      throw ArgumentError.value(text, 'geometry', 'A feature needs a shape');
    }
    final shape = _read(text);
    _checkShape(fields.type, shape);
    _checkFields(fields, all: true);
    final today = this.today();
    final from = since == null ? null : checkedWorkDate(since, today: today);
    final until = takenDown == null
        ? null
        : checkedWorkDate(takenDown, today: today);
    final problems = whenThereProblems(
      since: since == null ? null : calendarDate(since),
      stillThere: takenDown == null,
      takenDown: takenDown,
      today: today,
    );
    refuseIfInvalid(problems.since, since);
    refuseIfInvalid(problems.takenDown, takenDown);
    final s = await stamp();
    return db.transaction(() async {
      final property = await (db.select(
        db.properties,
      )..where((p) => p.id.equals(propertyId))).getSingleOrNull();
      if (property == null || property.deletedAt != null) {
        throw StateError('No property $propertyId');
      }
      final written = toGeoJson(shape);
      // map_features.geometry is NOT NULL, so the new row starts with the
      // shape deriveGeometry works out from the placement below (S05-1
      // AC5's one insert).
      final row = await writer.insert(
        db.mapFeatures,
        MapFeaturesCompanion(
          propertyId: Value(propertyId),
          type: Value(fields.type.name),
          geometry: Value(written),
          name: Value(fields.name),
          notes: Value(fields.notes),
          activity: Value(fields.activity),
          practiceKey: Value(fields.practiceKey),
        ),
        s,
      );
      await writer.insert(
        db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          id: Value(firstPlacementId(row.id)),
          propertyId: Value(propertyId),
          mapFeatureId: Value(row.id),
          effectiveFrom: Value(from),
          geometry: Value(written),
        ),
        s,
      );
      if (until != null) {
        await writer.insert(
          db.mapFeaturePlacements,
          MapFeaturePlacementsCompanion(
            propertyId: Value(propertyId),
            mapFeatureId: Value(row.id),
            effectiveFrom: Value(until),
          ),
          s,
        );
      }
      await deriveGeometry(row.id);
      return (await getFeature(row.id))!;
    });
  }

  /// Replaces the fields of feature [id] and returns it. Only what differs
  /// is written. A new shape is written to the feature's latest placement
  /// that has one (S05-1 AC9), which keeps the earlier shape in `changes`
  /// (M10), and `map_features.geometry` follows it ([deriveGeometry]); a
  /// change to anything else keeps none.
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
        name: Value(fields.name),
        notes: Value(fields.notes),
        activity: Value(fields.activity),
        practiceKey: Value(fields.practiceKey),
      );
      final place = await _latestWithShape(id);
      final newText = shape == null ? null : toGeoJson(shape);
      final shapeChanged =
          newText != null && newText != (place?.geometry ?? row.geometry);
      final changed = (await writer.changedColumns(
        db.mapFeatures,
        id,
        values,
      ))!;
      if (shapeChanged) _checkShape(fields.type, shape!);
      _checkFields(fields, changed: changed);
      await writer.update(db.mapFeatures, id, values, s);
      if (shapeChanged) {
        await _setShape(row, place, newText, s);
        await deriveGeometry(id);
      }
      return (await getFeature(id))!;
    });
  }

  /// Writes [text] as the shape of [place], feature [feature]'s latest live
  /// placement with a shape. With none (a feature written before its
  /// placements, by another phone or a raw restore), the feature's first
  /// placement ([firstPlacementId]) is first made to hold the feature's
  /// stored shape, written or restored, and then takes [text], so the
  /// earlier shape is kept in `changes` (M10).
  Future<void> _setShape(
    MapFeature feature,
    MapFeaturePlacement? place,
    String text,
    Stamp s,
  ) async {
    final id = place?.id ?? firstPlacementId(feature.id);
    if (place == null) await _holdStoredShape(feature, s);
    await writer.update(
      db.mapFeaturePlacements,
      id,
      MapFeaturePlacementsCompanion(geometry: Value(text)),
      s,
    );
  }

  /// Makes feature [feature]'s first placement ([firstPlacementId]) hold
  /// its stored shape, from the beginning as the `MapFeatureInfo` default
  /// reads it: written, or restored when it was deleted (S05-1 AC9). For a
  /// feature written before its placements (by another phone or a raw
  /// restore).
  Future<void> _holdStoredShape(MapFeature feature, Stamp s) async {
    final id = firstPlacementId(feature.id);
    final first = await (db.select(
      db.mapFeaturePlacements,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    if (first == null) {
      await writer.insert(
        db.mapFeaturePlacements,
        MapFeaturePlacementsCompanion(
          id: Value(id),
          propertyId: Value(feature.propertyId),
          mapFeatureId: Value(feature.id),
          geometry: Value(feature.geometry),
        ),
        s,
      );
    } else if (first.deletedAt != null) {
      await writer.update(
        db.mapFeaturePlacements,
        id,
        const MapFeaturePlacementsCompanion(deletedAt: Value(null)),
        s,
      );
    }
  }

  /// The changes to a feature's places (S05-9): one function per change,
  /// each in one transaction, refused with a `WriteRefused` (gone,
  /// changed, invalid) before anything is written. The parent id each
  /// takes is the feature's id. See [PlaceWrites].
  late final PlaceWrites places = _FeaturePlaceWrites(this);

  /// Works out `map_features.geometry` for feature [featureId] (S05-1 AC4;
  /// D7, D36): the shape of its latest live placement that has one, in
  /// date order ("from the beginning" first, then by date, then
  /// `created_at`, then id). With none, the column keeps the last shape it
  /// had, since it is NOT NULL. The one function that writes it, through
  /// `RowWriter.setDerived`, so the feature isn't stamped and no change is
  /// recorded. Call it after any change to the feature's placements, in
  /// the same transaction; running it again changes nothing.
  Future<void> deriveGeometry(String featureId) async {
    final place = await _latestWithShape(featureId);
    final text = place?.geometry;
    if (text == null) return;
    await writer.setDerived(
      db.mapFeatures,
      featureId,
      MapFeaturesCompanion(geometry: Value(text)),
    );
  }

  /// Feature [featureId]'s live placements, in date order: "from the
  /// beginning" first, then by date, then `created_at`, then id.
  Future<List<MapFeaturePlacement>> _livePlacements(String featureId) {
    final p = db.mapFeaturePlacements;
    return (db.select(p)
          ..where(
            (_) => p.mapFeatureId.equals(featureId) & p.deletedAt.isNull(),
          )
          ..orderBy([
            (p) => OrderingTerm.asc(p.effectiveFrom),
            (p) => OrderingTerm.asc(p.createdAt),
            (p) => OrderingTerm.asc(p.id),
          ]))
        .get();
  }

  /// The last of [_livePlacements] that has a shape, or null.
  Future<MapFeaturePlacement?> _latestWithShape(String featureId) async =>
      (await _livePlacements(featureId))
          .where((p) => p.geometry != null)
          .lastOrNull;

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

  /// Marks feature [id] deleted, and each of its live placements with the
  /// same `deleted_at` (S05-1 AC6, D3), in one transaction. Its links to
  /// entries stay, so an entry still names it (Q57), and a restore brings
  /// everything back.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await db.transaction(() async {
      final deleted = await writer.softDelete(db.mapFeatures, id, s);
      if (deleted == null) return;
      for (final place in await _livePlacements(id)) {
        await writer.softDelete(db.mapFeaturePlacements, place.id, s);
      }
    });
  }

  /// Undoes the delete at [deletedAt] of feature [id] (D3, S07-4 AC8):
  /// clears `deleted_at` on the feature and on its placements that have
  /// exactly that time, stamped as the user's own action. Returns false,
  /// writing nothing, when the feature isn't deleted by that delete any
  /// more.
  Future<bool> restore(String id, DateTime deletedAt) async {
    final s = await stamp();
    final at = stampTime(deletedAt);
    return db.transaction(() async {
      final row = await _byId(id);
      if (row == null || !(row.deletedAt?.isAtSameMomentAs(at) ?? false)) {
        return false;
      }
      await writer.update(
        db.mapFeatures,
        id,
        const MapFeaturesCompanion(deletedAt: Value(null)),
        s,
      );
      final places =
          await (db.select(db.mapFeaturePlacements)..where(
                (p) => p.mapFeatureId.equals(id) & p.deletedAt.equals(at),
              ))
              .get();
      for (final place in places) {
        await writer.update(
          db.mapFeaturePlacements,
          place.id,
          const MapFeaturePlacementsCompanion(deletedAt: Value(null)),
          s,
        );
      }
      return true;
    });
  }

  /// Property [propertyId]'s features that aren't deleted, oldest
  /// `created_at` first, then by id, each with its live placements (S05-1
  /// AC8). Every row is returned, whatever its type or shape (D16). With
  /// [includeDeleted], deleted ones too, so an entry's form can name a
  /// deleted feature it is linked to (S03-10 AC8). Emitted again when a
  /// feature or a placement changes.
  Stream<List<StoredMapFeature>> watchForProperty(
    String propertyId, {
    bool includeDeleted = false,
  }) {
    final features = db.mapFeatures;
    final query = db.select(features).join([livePlacementsJoin(db)])
      ..where(
        includeDeleted
            ? features.propertyId.equals(propertyId)
            : features.propertyId.equals(propertyId) &
                  features.deletedAt.isNull(),
      )
      ..orderBy([
        OrderingTerm.asc(features.createdAt),
        OrderingTerm.asc(features.id),
        ...livePlacementsOrder(db),
      ]);
    return query.watch().map((rows) => storedFeatures(db, rows));
  }

  /// Feature [id], deleted or not, with its live placements, or null when
  /// there is none.
  Future<StoredMapFeature?> getFeature(String id) async =>
      storedFeatures(db, await _byIdWithPlacements(id).get()).firstOrNull;

  /// [getFeature], emitted again whenever the feature or one of its
  /// placements changes (S03-17 AC4: a photo's location follows a moved
  /// feature).
  Stream<StoredMapFeature?> watchFeature(String id) =>
      _byIdWithPlacements(id)
          .watch()
          .map((rows) => storedFeatures(db, rows).firstOrNull);

  JoinedSelectStatement<HasResultSet, dynamic> _byIdWithPlacements(String id) =>
      db.select(db.mapFeatures).join([livePlacementsJoin(db)])
        ..where(db.mapFeatures.id.equals(id))
        ..orderBy(livePlacementsOrder(db));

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

/// [PlaceWrites] on `map_feature_placements` (S05-9).
final class _FeaturePlaceWrites extends PlaceWrites {
  _FeaturePlaceWrites(this.features) : super(features);

  final MapFeatureRepository features;

  AppDatabase get _db => features.db;

  @override
  Future<PlaceParent?> parent(String parentId) async {
    final row = await features._byId(parentId);
    if (row == null || row.deletedAt != null) return null;
    return PlaceParent(
      kind: row.toInfo().kind,
      addedOn: dateOnly(row.createdAt.toLocal()),
    );
  }

  @override
  Future<List<Placement>> liveRows(String parentId) async => [
    for (final row in await features._livePlacements(parentId))
      if (row.toPlacement() case final place when !place.saysNothing) place,
  ];

  /// A feature with no live row that says something reads as its default
  /// placement (one from the beginning, `firstPlacementId`, holding its
  /// stored shape; S05-2's `whenEmpty`). Asked about that place, the row
  /// is made first, so the change has a row to change (as `setGeometry`
  /// does, S05-1 AC9).
  @override
  Future<void> beforeChange(String parentId, ShownDates shown, Stamp s) async {
    if (shown.id != firstPlacementId(parentId)) return;
    if ((await liveRows(parentId)).isNotEmpty) return;
    final feature = await features._byId(parentId);
    if (feature != null) await features._holdStoredShape(feature, s);
  }

  @override
  Future<void> insertRow(
    String parentId,
    String id,
    String? from,
    String? shape,
    Stamp s,
  ) async {
    final feature = await features._byId(parentId);
    if (feature == null) throw StateError('No map feature $parentId');
    await features.writer.insert(
      _db.mapFeaturePlacements,
      MapFeaturePlacementsCompanion(
        id: Value(id),
        propertyId: Value(feature.propertyId),
        mapFeatureId: Value(parentId),
        effectiveFrom: Value(from),
        geometry: Value(shape),
      ),
      s,
    );
  }

  @override
  Future<void> updateRow(
    String id,
    Stamp s, {
    Value<String?> from = const Value.absent(),
    Value<String?> shape = const Value.absent(),
  }) => features.writer.update(
    _db.mapFeaturePlacements,
    id,
    MapFeaturePlacementsCompanion(effectiveFrom: from, geometry: shape),
    s,
  );

  @override
  Future<void> deleteRow(String id, Stamp s) =>
      features.writer.softDelete(_db.mapFeaturePlacements, id, s);

  @override
  Future<void> derive(String parentId) => features.deriveGeometry(parentId);
}

/// A left join from `map_features` to each feature's live placements, for
/// a query that hands out features with them (S05-1 AC8).
Join<HasResultSet, dynamic> livePlacementsJoin(AppDatabase db) => leftOuterJoin(
  db.mapFeaturePlacements,
  db.mapFeaturePlacements.mapFeatureId.equalsExp(db.mapFeatures.id) &
      db.mapFeaturePlacements.deletedAt.isNull(),
);

/// The order of each feature's placements in a [livePlacementsJoin] query,
/// after the query's own order of features: "from the beginning" first
/// (SQLite sorts NULL first), then by date, then `created_at`, then id.
List<OrderingTerm> livePlacementsOrder(AppDatabase db) => [
  OrderingTerm.asc(db.mapFeaturePlacements.effectiveFrom),
  OrderingTerm.asc(db.mapFeaturePlacements.createdAt),
  OrderingTerm.asc(db.mapFeaturePlacements.id),
];

/// The features in [rows] of a [livePlacementsJoin] query, in the order
/// each first appears, each with its placements in row order. A placement
/// with no date and no shape says nothing and is left out (design 6.2).
/// Never throws on a row's shape or date (D16).
List<StoredMapFeature> storedFeatures(
  AppDatabase db,
  Iterable<TypedResult> rows,
) {
  final features = <String, MapFeature>{};
  final placements = <String, List<Placement>>{};
  for (final row in rows) {
    final feature = row.readTable(db.mapFeatures);
    features.putIfAbsent(feature.id, () => feature);
    final list = placements.putIfAbsent(feature.id, () => []);
    final place = row.readTableOrNull(db.mapFeaturePlacements)?.toPlacement();
    if (place != null && !place.saysNothing) list.add(place);
  }
  return [
    for (final MapEntry(key: id, value: feature) in features.entries)
      StoredMapFeature(feature, placements: List.unmodifiable(placements[id]!)),
  ];
}
