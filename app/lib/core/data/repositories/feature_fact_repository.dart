import 'package:drift/drift.dart';

import '../../domain/ids.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import 'stamped_repository.dart';

export '../../domain/census/nest_box_check.dart' show FeatureFactKeys;

/// A place's own facts (S17-1, D109): the rows of `feature_facts`, one per
/// map feature and key ([FeatureFactKeys]).
///
/// Deleting a place leaves its rows live, as what it is used for is left
/// (`feature_practices`), so a restored place has its facts again.
class FeatureFactRepository extends StampedRepository {
  FeatureFactRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Feature [featureId]'s fact [factKey] as stored, or null when it isn't
  /// set.
  Future<String?> get(String featureId, String factKey) async =>
      (await _fact(featureId, factKey).getSingleOrNull())?.value;

  /// [get], emitted again whenever it changes.
  Stream<String?> watch(String featureId, String factKey) =>
      _fact(featureId, factKey).watchSingleOrNull().map((row) => row?.value);

  SimpleSelectStatement<$FeatureFactsTable, FeatureFactRow> _fact(
    String featureId,
    String factKey,
  ) => db.select(db.featureFacts)
    ..where(
      (f) =>
          f.id.equals(featureFactId(featureId, factKey)) & f.deletedAt.isNull(),
    );

  /// The fact [factKey] of every place on property [propertyId] that has it
  /// set, by feature id, deleted places included; emitted again whenever one
  /// changes.
  Stream<Map<String, String>> watchForProperty(
    String propertyId,
    String factKey,
  ) => _facts(propertyId, factKey).watch().map(Map.fromEntries);

  /// [watchForProperty], read once.
  Future<Map<String, String>> getForProperty(
    String propertyId,
    String factKey,
  ) async => Map.fromEntries(await _facts(propertyId, factKey).get());

  Selectable<MapEntry<String, String>> _facts(
    String propertyId,
    String factKey,
  ) =>
      (db.select(db.featureFacts)..where(
            (f) =>
                f.propertyId.equals(propertyId) &
                f.factKey.equals(factKey) &
                f.deletedAt.isNull() &
                f.value.isNotNull(),
          ))
          .map((row) => MapEntry(row.mapFeatureId, row.value!));

  /// Makes feature [featureId]'s fact [factKey] [value], blank being null,
  /// and returns whether anything was written. The first value inserts the
  /// row; clearing it writes null and keeps the row (D27); clearing what was
  /// never set writes nothing. The feature itself isn't stamped.
  ///
  /// Refused with [WriteRefused], writing nothing: `invalid` for a blank
  /// key; `gone` without a live feature.
  Future<bool> set(String featureId, String factKey, String? value) async {
    if (factKey.trim().isEmpty) {
      throw const WriteRefused(WriteRefusalReason.invalid, 'a blank fact key');
    }
    final next = value == null || value.trim().isEmpty ? null : value;
    final s = await stamp();
    return db.transaction(() async {
      final feature =
          await (db.select(db.mapFeatures)
                ..where((f) => f.id.equals(featureId) & f.deletedAt.isNull()))
              .getSingleOrNull();
      if (feature == null) {
        throw WriteRefused(
          WriteRefusalReason.gone,
          'no live feature $featureId',
        );
      }
      final id = featureFactId(featureId, factKey);
      final row = await (db.select(
        db.featureFacts,
      )..where((f) => f.id.equals(id))).getSingleOrNull();
      if (next == (row?.deletedAt == null ? row?.value : null)) return false;
      if (row == null) {
        await writer.insert(
          db.featureFacts,
          FeatureFactsCompanion(
            id: Value(id),
            propertyId: Value(feature.propertyId),
            mapFeatureId: Value(featureId),
            factKey: Value(factKey),
            value: Value(next),
          ),
          s,
        );
      } else {
        await writer.update(
          db.featureFacts,
          id,
          FeatureFactsCompanion(
            value: Value(next),
            deletedAt: const Value(null),
          ),
          s,
        );
      }
      return true;
    });
  }
}
