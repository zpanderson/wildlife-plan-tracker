import 'package:drift/drift.dart';

import '../../domain/census/census_records.dart';
import '../../domain/census/census_validation.dart';
import '../../domain/ids.dart';
import '../../domain/write_refusal.dart';
import '../census_mappers.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// A property's species list (S07-4 AC10; CEN-7, D59; design 6.2): a
/// catalog species listed or not, and the property's own species. One row
/// per property and species, with the id derived from both
/// (`propertySpeciesId`). A row is never deleted: "remove" writes
/// `listed = 0`, so a count never points at a species with no name. Every
/// write runs its blocking rules again (D11) and refuses with
/// [WriteRefused] (D45), writing nothing.
class PropertySpeciesRepository extends StampedRepository {
  PropertySpeciesRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  SimpleSelectStatement<$PropertySpeciesTable, PropertySpeciesRow> _live(
    String propertyId,
  ) => db.select(db.propertySpecies)
    ..where((r) => r.propertyId.equals(propertyId) & r.deletedAt.isNull())
    ..orderBy([
      (r) => OrderingTerm.asc(r.createdAt),
      (r) => OrderingTerm.asc(r.id),
    ]);

  Future<PropertySpeciesRow?> _row(String id) => (db.select(
    db.propertySpecies,
  )..where((r) => r.id.equals(id))).getSingleOrNull();

  /// Property [propertyId]'s rows, oldest first.
  Future<List<PropertySpeciesInfo>> speciesFor(String propertyId) async => [
    for (final row in await _live(propertyId).get()) row.toInfo(),
  ];

  /// [speciesFor], emitted again whenever they change.
  Stream<List<PropertySpeciesInfo>> watchSpeciesFor(String propertyId) =>
      _live(propertyId)
          .watch()
          .map((rows) => [for (final row in rows) row.toInfo()]);

  Future<void> _liveProperty(String propertyId) async {
    final property = await (db.select(
      db.properties,
    )..where((p) => p.id.equals(propertyId))).getSingleOrNull();
    if (property == null || property.deletedAt != null) {
      throw WriteRefused(
        WriteRefusalReason.gone,
        'no live property $propertyId',
      );
    }
  }

  /// Lists ([listed] true) or unlists species [speciesKey] on property
  /// [propertyId]: writes its row's `listed` as 1 or 0, making the row
  /// with the derived id when there is none, and never deleting it. A
  /// property's own species must have its row already (it has a name).
  ///
  /// Throws [WriteRefused]: `gone` when the property is deleted or
  /// missing; `invalid` for an empty key, or a custom key with no row.
  Future<PropertySpeciesInfo> setListed(
    String propertyId,
    String speciesKey, {
    required bool listed,
  }) async {
    if (speciesKey.trim().isEmpty) {
      throw const WriteRefused(WriteRefusalReason.invalid, 'no species key');
    }
    final s = await stamp();
    return db.transaction(() async {
      await _liveProperty(propertyId);
      final id = propertySpeciesId(propertyId, speciesKey);
      final existing = await _row(id);
      if (existing == null) {
        if (isCustomSpeciesKey(speciesKey)) {
          throw WriteRefused(
            WriteRefusalReason.invalid,
            'custom species $speciesKey has no row, so no name',
          );
        }
        return (await writer.insert(
          db.propertySpecies,
          PropertySpeciesCompanion(
            id: Value(id),
            propertyId: Value(propertyId),
            speciesKey: Value(speciesKey),
            listed: Value(listed ? 1 : 0),
          ),
          s,
        )).toInfo();
      }
      return (await writer.update(
        db.propertySpecies,
        id,
        PropertySpeciesCompanion(
          listed: Value(listed ? 1 : 0),
          // A row is never deleted by the app; one deleted elsewhere is
          // brought back by the user's choice.
          deletedAt: const Value(null),
        ),
        s,
      ))!.toInfo();
    });
  }

  /// "Add a species" (CEN-7): the property's own species named [name]
  /// (trimmed), of kind [group] (a group key of the species file), listed,
  /// with the key `custom.` and a UUID v4. Throws [WriteRefused]: `gone`
  /// for a deleted property, `invalid` for a name that is empty or over 60
  /// characters.
  Future<PropertySpeciesInfo> addCustom(
    String propertyId, {
    required String name,
    required String group,
  }) async {
    _checkName(name);
    final s = await stamp();
    return db.transaction(() async {
      await _liveProperty(propertyId);
      final key = '$customSpeciesKeyPrefix${newId()}';
      return (await writer.insert(
        db.propertySpecies,
        PropertySpeciesCompanion(
          id: Value(propertySpeciesId(propertyId, key)),
          propertyId: Value(propertyId),
          speciesKey: Value(key),
          name: Value(name.trim()),
          speciesGroup: Value(group),
          listed: const Value(1),
        ),
        s,
      )).toInfo();
    });
  }

  /// Renames the property's own species [speciesKey]: writes [name]
  /// (trimmed) and [group], each only when given (D41), and nothing else.
  /// Throws [WriteRefused]: `gone` when it has no live row; `invalid` for a
  /// catalog species (its name is the file's) or a name that is empty or
  /// over 60 characters.
  Future<PropertySpeciesInfo> rename(
    String propertyId,
    String speciesKey, {
    String? name,
    String? group,
  }) async {
    if (!isCustomSpeciesKey(speciesKey)) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        "catalog species $speciesKey's name is the file's",
      );
    }
    if (name != null) _checkName(name);
    final s = await stamp();
    return db.transaction(() async {
      final id = propertySpeciesId(propertyId, speciesKey);
      final row = await _row(id);
      if (row == null || row.deletedAt != null) {
        throw WriteRefused(WriteRefusalReason.gone, 'no live species $id');
      }
      return (await writer.update(
        db.propertySpecies,
        id,
        PropertySpeciesCompanion(
          name: name == null ? const Value.absent() : Value(name.trim()),
          speciesGroup: group == null ? const Value.absent() : Value(group),
        ),
        s,
      ))!.toInfo();
    });
  }

  static void _checkName(String name) {
    final error = customSpeciesNameError(name);
    if (error != null) {
      throw WriteRefused(WriteRefusalReason.invalid, 'name: $error');
    }
  }
}
