// S05-4: the map's "Move" and "Edit shape" write through S05-9's place
// writes (`MapFeatureRepository.places`), not `setGeometry`. A feature
// repository whose place writes wait for a gate, or throw, for the tests
// that hold or refuse those writes.
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/write/stamp.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';

/// [inner]'s writes, each counted in [writes]; while [gate] is set, each
/// waits for it first, and with [error] set, each throws it, writing
/// nothing.
class GatedPlaceWrites extends PlaceWrites {
  GatedPlaceWrites(this.inner) : super(inner.repository);

  final PlaceWrites inner;

  /// The writes asked for, held or refused ones included.
  var writes = 0;

  /// While set, each write waits for it.
  Completer<void>? gate;

  /// While set, each write throws it.
  Object? error;

  /// Holds every write from now until [gate] completes.
  void hold() => gate = Completer<void>();

  @override
  Future<List<Placement>> change(
    String parentId,
    ShownDates? shown,
    List<Placement> Function(PlaceChange c) rowsAfter,
  ) async {
    writes++;
    final waiting = gate;
    if (waiting != null) await waiting.future;
    final refusal = error;
    if (refusal != null) throw refusal;
    return inner.change(parentId, shown, rowsAfter);
  }

  @override
  Future<PlaceParent?> parent(String parentId) => inner.parent(parentId);

  @override
  Future<List<Placement>> liveRows(String parentId) => inner.liveRows(parentId);

  @override
  Future<void> beforeChange(String parentId, ShownDates shown, Stamp s) =>
      inner.beforeChange(parentId, shown, s);

  @override
  Future<void> insertRow(
    String parentId,
    String id,
    String? from,
    String? shape,
    Stamp s,
  ) => inner.insertRow(parentId, id, from, shape, s);

  @override
  Future<void> updateRow(
    String id,
    Stamp s, {
    Value<String?> from = const Value.absent(),
    Value<String?> shape = const Value.absent(),
  }) => inner.updateRow(id, s, from: from, shape: shape);

  @override
  Future<void> deleteRow(String id, Stamp s) => inner.deleteRow(id, s);

  @override
  Future<void> derive(String parentId) => inner.derive(parentId);
}

/// A feature repository whose place writes are [GatedPlaceWrites].
class GatedPlacesFeatures extends MapFeatureRepository {
  GatedPlacesFeatures(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  late final _gated = GatedPlaceWrites(super.places);

  @override
  GatedPlaceWrites get places => _gated;
}
