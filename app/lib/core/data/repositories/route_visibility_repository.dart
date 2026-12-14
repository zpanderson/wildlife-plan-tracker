import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/census/census_records.dart';
import '../../domain/census/census_validation.dart';
import '../../domain/entry_validation.dart' show notesError;
import '../../domain/ids.dart';
import '../../domain/map/geometry.dart' show GeometryKind;
import '../../domain/map/placements.dart' show workDateText;
import '../../domain/number_input.dart' show numberText;
import '../../domain/write_refusal.dart';
import '../census_fields.dart' show refuseInvalid;
import '../census_mappers.dart';
import '../database.dart';
import '../mappers.dart';
import 'stamped_repository.dart';

/// A route measurement's fields as a form gives them (S07-6; D61; design
/// 6.2): from [effectiveFrom] (null: from the beginning), the visible
/// acres entered or the readings that give them, and the miles driven.
final class MeasurementFields {
  const MeasurementFields({
    this.effectiveFrom,
    this.visibleAcres,
    this.readings,
    this.routeMiles,
    this.notes,
  });

  /// A date-only UTC value (D2), or null: from the beginning.
  final DateTime? effectiveFrom;
  final double? visibleAcres;

  /// Whole yards, left and right, in route order with the start first
  /// (Q260); null: none.
  final List<VisibilityReading>? readings;
  final double? routeMiles;
  final String? notes;

  String? get _dateText =>
      effectiveFrom == null ? null : workDateText(effectiveFrom!);

  String? get _readingsText => readings == null
      ? null
      : jsonEncode([
          for (final r in readings!) [r.left, r.right],
        ]);

  /// "Fields and their rules": the date a real one not after [today]; the
  /// acres and the miles over 0 in their ranges and decimals; each reading
  /// a whole number of yards, 0 to 999; notes 2,000 characters at most.
  Map<String, String> errors(DateTime today) => {
    'effective_from': ?measurementDateError(effectiveFrom, today),
    'visible_acres': ?(visibleAcres == null
        ? null
        : visibleAcresError(numberText(visibleAcres))),
    'readings': ?_readingsError(),
    'route_miles': ?(routeMiles == null
        ? null
        : routeMilesError(numberText(routeMiles))),
    'notes': ?(notes == null ? null : notesError(notes!)),
  };

  String? _readingsError() {
    for (final reading in readings ?? const <VisibilityReading>[]) {
      final error =
          readingYardsError('${reading.left}') ??
          readingYardsError('${reading.right}');
      if (error != null) return error;
    }
    return null;
  }

  RouteVisibilityCompanion get values => RouteVisibilityCompanion(
    effectiveFrom: Value(_dateText),
    visibleAcres: Value(visibleAcres),
    readings: Value(_readingsText),
    routeMiles: Value(routeMiles),
    notes: Value(notes),
  );

  /// The readings as [_readingsText] would give them, compared without
  /// encoding them: a reading that isn't a finite number gives a key here,
  /// where `jsonEncode` throws (D07-2). Two keys are equal exactly when
  /// the two texts are, since JSON writes a number as its `toString`.
  String? get _readingsKey => readings == null
      ? null
      : [for (final r in readings!) '${r.left},${r.right}'].join(';');

  /// The columns [changesFrom] writes, found without building their
  /// values, so the rules can run on them first (S07-4 AC11, D07-2).
  Set<String> changedColumnsFrom(MeasurementFields opened) {
    final measure =
        visibleAcres != opened.visibleAcres ||
        _readingsKey != opened._readingsKey ||
        routeMiles != opened.routeMiles;
    return {
      if (_dateText != opened._dateText) 'effective_from',
      if (measure) ...['visible_acres', 'readings', 'route_miles'],
      if (notes != opened.notes) 'notes',
    };
  }

  /// The columns whose value differs from [opened]'s (D41). The acres,
  /// the readings and the miles are one merge group (design 6.2): a change
  /// to any writes the three. Encodes the readings: run the rules on
  /// [changedColumnsFrom] first.
  RouteVisibilityCompanion changesFrom(MeasurementFields opened) {
    final changed = changedColumnsFrom(opened);
    final measure = changed.contains('readings');
    return RouteVisibilityCompanion(
      effectiveFrom: changed.contains('effective_from')
          ? Value(_dateText)
          : const Value.absent(),
      visibleAcres: measure ? Value(visibleAcres) : const Value.absent(),
      readings: measure ? Value(_readingsText) : const Value.absent(),
      routeMiles: measure ? Value(routeMiles) : const Value.absent(),
      notes: changed.contains('notes') ? Value(notes) : const Value.absent(),
    );
  }
}

/// A route's visible acres by date (S07-4 AC9; D61; design 6.2): its
/// first measurement has the id derived from the feature's, every later
/// one a UUID v4. A measurement is added, updated (D41) and soft-deleted,
/// and goes and comes back with its route (AC8, D3, D38). Every write runs
/// its blocking rules again (D11) and refuses with [WriteRefused] (D45),
/// writing nothing. Its date and its measurement's changes are kept in
/// `changes` (LOG-9).
class RouteVisibilityRepository extends StampedRepository {
  RouteVisibilityRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  SimpleSelectStatement<$RouteVisibilityTable, RouteVisibilityRow> _liveFor(
    String featureId,
  ) => db.select(db.routeVisibility)
    ..where((r) => r.mapFeatureId.equals(featureId) & r.deletedAt.isNull())
    ..orderBy([
      (r) => OrderingTerm.asc(r.createdAt),
      (r) => OrderingTerm.asc(r.id),
    ]);

  Future<RouteVisibilityRow?> _row(String id) => (db.select(
    db.routeVisibility,
  )..where((r) => r.id.equals(id))).getSingleOrNull();

  /// Route [featureId]'s live measurements, oldest first. The rules order
  /// them by date (`compareMeasurements`).
  Future<List<RouteVisibilityInfo>> measurementsFor(String featureId) async => [
    for (final row in await _liveFor(featureId).get()) row.toInfo(),
  ];

  /// [measurementsFor], emitted again whenever they change.
  Stream<List<RouteVisibilityInfo>> watchMeasurementsFor(String featureId) =>
      _liveFor(featureId)
          .watch()
          .map((rows) => [for (final row in rows) row.toInfo()]);

  /// Measurement [id], deleted or not, or null.
  Future<RouteVisibilityInfo?> getMeasurement(String id) async =>
      (await _row(id))?.toInfo();

  /// Adds a measurement to route [featureId] of property [propertyId] and
  /// returns it. The route's first row (no row has its derived id yet)
  /// gets `firstRouteVisibilityId`; every later one a UUID v4.
  ///
  /// Throws [WriteRefused]: `gone` when the feature is deleted or missing;
  /// `invalid` when it isn't a line of property [propertyId] or a field is
  /// out of shape. Nothing is written then.
  Future<RouteVisibilityInfo> add({
    required String propertyId,
    required String featureId,
    required MeasurementFields fields,
  }) async {
    final today = this.today();
    final s = await stamp();
    return db.transaction(() async {
      final feature = await (db.select(
        db.mapFeatures,
      )..where((f) => f.id.equals(featureId))).getSingleOrNull();
      if (feature == null || feature.deletedAt != null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live route $featureId');
      }
      if (feature.propertyId != propertyId ||
          feature.toInfo().type.kind != GeometryKind.line) {
        throw WriteRefused(
          WriteRefusalReason.invalid,
          'feature $featureId is not a line of property $propertyId',
        );
      }
      refuseInvalid(fields.errors(today));
      final firstId = firstRouteVisibilityId(featureId);
      final row = await writer.insert(
        db.routeVisibility,
        fields.values.copyWith(
          id: await _row(firstId) == null
              ? Value(firstId)
              : const Value.absent(),
          propertyId: Value(propertyId),
          mapFeatureId: Value(featureId),
        ),
        s,
      );
      return row.toInfo();
    });
  }

  /// Saves measurement [id]'s form (D41): only what [now] changed from
  /// [opened] is written, the acres, readings and miles whole. Only the
  /// changed fields' rules run. Throws [WriteRefused] `gone` when it is
  /// deleted or missing and `invalid` for a changed field out of shape.
  Future<RouteVisibilityInfo> update(
    String id, {
    required MeasurementFields opened,
    required MeasurementFields now,
  }) async {
    final today = this.today();
    final s = await stamp();
    return db.transaction(() async {
      final row = await _row(id);
      if (row == null || row.deletedAt != null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live measurement $id');
      }
      final columns = now.changedColumnsFrom(opened);
      refuseInvalid(now.errors(today), columns: columns);
      if (columns.isEmpty) return row.toInfo();
      return (await writer.update(
        db.routeVisibility,
        id,
        now.changesFrom(opened),
        s,
      ))!.toInfo();
    });
  }

  /// Deletes measurement [id] from its row (the backlog's gap 12). Throws
  /// [WriteRefused] `gone` when it is already deleted or missing.
  Future<void> softDelete(String id) async {
    final s = await stamp();
    await db.transaction(() async {
      final deleted = await writer.softDelete(db.routeVisibility, id, s);
      if (deleted == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live measurement $id');
      }
    });
  }

  /// Marks route [featureId]'s live measurements deleted at [at], the
  /// feature's own `deleted_at` (AC8, D3, D38).
  Future<void> softDeleteForFeature(String featureId, DateTime at) async {
    final s = (at: at, by: (await stamp()).by);
    await db.transaction(() async {
      for (final row in await _liveFor(featureId).get()) {
        await writer.softDelete(db.routeVisibility, row.id, s);
      }
    });
  }

  /// Undoes the delete at [deletedAt] for route [featureId] (AC8, D3):
  /// clears `deleted_at` on its measurements with exactly that time.
  Future<void> restoreDeletedWith(String featureId, DateTime deletedAt) async {
    final s = await stamp();
    await db.transaction(() async {
      final rows =
          await (db.select(db.routeVisibility)..where(
                (r) =>
                    r.mapFeatureId.equals(featureId) &
                    r.deletedAt.equals(stampTime(deletedAt)),
              ))
              .get();
      for (final row in rows) {
        await writer.update(
          db.routeVisibility,
          row.id,
          const RouteVisibilityCompanion(deletedAt: Value(null)),
          s,
        );
      }
    });
  }
}
