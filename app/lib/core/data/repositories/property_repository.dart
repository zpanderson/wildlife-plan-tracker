import 'package:drift/drift.dart';

import '../database.dart';
import 'stamped_repository.dart';

/// The fields a user edits on a property (PLN-1, without the boundary).
final class PropertyFields {
  const PropertyFields({
    required this.name,
    this.county,
    this.appraisalDistrict,
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    this.accountNumbers = const [],
    this.owners = const [],
  });

  /// The editable fields of [property], e.g. to change some of them.
  factory PropertyFields.of(Property property) => PropertyFields(
    name: property.name,
    county: property.county,
    appraisalDistrict: property.appraisalDistrict,
    totalAcres: property.totalAcres,
    wildlifeAcres: property.wildlifeAcres,
    ecoregion: property.ecoregion,
    accountNumbers: property.accountNumbers,
    owners: property.owners,
  );

  final String name;
  final String? county;
  final String? appraisalDistrict;
  final double? totalAcres;
  final double? wildlifeAcres;
  final String? ecoregion;
  final List<String> accountNumbers;
  final List<String> owners;
}

/// Properties: create, edit, list.
class PropertyRepository extends StampedRepository {
  PropertyRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  /// Stores a new property and returns it.
  Future<Property> create(PropertyFields fields) async {
    final s = await stamp();
    return db
        .into(db.properties)
        .insertReturning(
          PropertiesCompanion.insert(
            id: newId(),
            createdAt: s.at,
            createdBy: s.by,
            updatedAt: s.at,
            updatedBy: s.by,
            name: fields.name,
            county: Value(fields.county),
            appraisalDistrict: Value(fields.appraisalDistrict),
            totalAcres: Value(fields.totalAcres),
            wildlifeAcres: Value(fields.wildlifeAcres),
            ecoregion: Value(fields.ecoregion),
            accountNumbers: Value(fields.accountNumbers),
            owners: Value(fields.owners),
          ),
        );
  }

  /// Replaces the editable fields of property [id] and returns it.
  ///
  /// Throws a [StateError] when there is no such property (or it is
  /// deleted).
  Future<Property> update(String id, PropertyFields fields) async {
    final s = await stamp();
    final rows =
        await (db.update(
          db.properties,
        )..where((p) => p.id.equals(id) & p.deletedAt.isNull())).writeReturning(
          PropertiesCompanion(
            updatedAt: Value(s.at),
            updatedBy: Value(s.by),
            name: Value(fields.name),
            county: Value(fields.county),
            appraisalDistrict: Value(fields.appraisalDistrict),
            totalAcres: Value(fields.totalAcres),
            wildlifeAcres: Value(fields.wildlifeAcres),
            ecoregion: Value(fields.ecoregion),
            accountNumbers: Value(fields.accountNumbers),
            owners: Value(fields.owners),
          ),
        );
    if (rows.isEmpty) throw StateError('No property $id');
    return rows.single;
  }

  SimpleSelectStatement<$PropertiesTable, Property> _byId(String id) =>
      db.select(db.properties)
        ..where((p) => p.id.equals(id) & p.deletedAt.isNull());

  /// The property [id], or null when there is none or it is deleted.
  Future<Property?> getById(String id) => _byId(id).getSingleOrNull();

  /// The property [id], emitted again whenever it changes.
  Stream<Property?> watchById(String id) => _byId(id).watchSingleOrNull();

  /// All properties in case-insensitive name order.
  Stream<List<Property>> watchAll() => _all().watch();

  /// All properties in case-insensitive name order.
  Future<List<Property>> getAll() => _all().get();

  SimpleSelectStatement<$PropertiesTable, Property> _all() =>
      db.select(db.properties)
        ..where((p) => p.deletedAt.isNull())
        ..orderBy([
          (p) => OrderingTerm.asc(p.name.collate(Collate.noCase)),
          (p) => OrderingTerm.asc(p.name),
          (p) => OrderingTerm.asc(p.id),
        ]);
}
