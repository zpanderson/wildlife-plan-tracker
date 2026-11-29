import 'package:drift/drift.dart';

import '../../domain/month_day.dart';
import '../../domain/report_requirement.dart';
import '../database.dart';
import 'stamped_repository.dart';

/// The fields a user edits on a property (PLN-1, without the boundary).
final class PropertyFields {
  const PropertyFields({
    required this.name,
    this.county,
    this.countyFips,
    this.appraisalDistrict,
    this.appraisalDistrictWebsite,
    this.appraisalDistrictPhone,
    this.appraisalDistrictAddress,
    this.totalAcres,
    this.wildlifeAcres,
    this.ecoregion,
    this.ecoregionKey,
    this.accountNumbers = const [],
    this.owners = const [],
    this.reportRequired = ReportRequirement.unknown,
    this.reportDue,
  });

  /// The editable fields of [property], e.g. to change some of them.
  factory PropertyFields.of(Property property) => PropertyFields(
    name: property.name,
    county: property.county,
    countyFips: property.countyFips,
    appraisalDistrict: property.appraisalDistrict,
    appraisalDistrictWebsite: property.appraisalDistrictWebsite,
    appraisalDistrictPhone: property.appraisalDistrictPhone,
    appraisalDistrictAddress: property.appraisalDistrictAddress,
    totalAcres: property.totalAcres,
    wildlifeAcres: property.wildlifeAcres,
    ecoregion: property.ecoregion,
    ecoregionKey: property.ecoregionKey,
    accountNumbers: property.accountNumbers,
    owners: property.owners,
    reportRequired: property.reportRequired,
    reportDue: switch ((property.reportDueMonth, property.reportDueDay)) {
      (final int month, final int day) => MonthDay(month, day),
      _ => null,
    },
  );

  final String name;

  /// "Llano County", or Sprint 1's free text.
  final String? county;

  /// The county's FIPS code when picked from the directory (S02-6).
  final String? countyFips;
  final String? appraisalDistrict;
  final String? appraisalDistrictWebsite;
  final String? appraisalDistrictPhone;
  final String? appraisalDistrictAddress;
  final double? totalAcres;
  final double? wildlifeAcres;

  /// The ecoregion's name, or Sprint 1's free text.
  final String? ecoregion;

  /// The S02-2 key, when the ecoregion was chosen from the list.
  final String? ecoregionKey;
  final List<String> accountNumbers;
  final List<String> owners;
  final ReportRequirement reportRequired;

  /// The annual report's due date (CAD-2, Q20).
  final MonthDay? reportDue;

  /// A copy with the given fields replaced. Pass null to clear a nullable
  /// field; leave it out to keep it.
  PropertyFields copyWith({
    String? name,
    Object? county = _keep,
    Object? countyFips = _keep,
    Object? appraisalDistrict = _keep,
    Object? appraisalDistrictWebsite = _keep,
    Object? appraisalDistrictPhone = _keep,
    Object? appraisalDistrictAddress = _keep,
    Object? totalAcres = _keep,
    Object? wildlifeAcres = _keep,
    Object? ecoregion = _keep,
    Object? ecoregionKey = _keep,
    List<String>? accountNumbers,
    List<String>? owners,
    ReportRequirement? reportRequired,
    Object? reportDue = _keep,
  }) {
    T pick<T>(Object? value, T current) =>
        identical(value, _keep) ? current : value as T;
    return PropertyFields(
      name: name ?? this.name,
      county: pick(county, this.county),
      countyFips: pick(countyFips, this.countyFips),
      appraisalDistrict: pick(appraisalDistrict, this.appraisalDistrict),
      appraisalDistrictWebsite: pick(
        appraisalDistrictWebsite,
        this.appraisalDistrictWebsite,
      ),
      appraisalDistrictPhone: pick(
        appraisalDistrictPhone,
        this.appraisalDistrictPhone,
      ),
      appraisalDistrictAddress: pick(
        appraisalDistrictAddress,
        this.appraisalDistrictAddress,
      ),
      totalAcres: pick(totalAcres, this.totalAcres),
      wildlifeAcres: pick(wildlifeAcres, this.wildlifeAcres),
      ecoregion: pick(ecoregion, this.ecoregion),
      ecoregionKey: pick(ecoregionKey, this.ecoregionKey),
      accountNumbers: accountNumbers ?? this.accountNumbers,
      owners: owners ?? this.owners,
      reportRequired: reportRequired ?? this.reportRequired,
      reportDue: pick(reportDue, this.reportDue),
    );
  }

  static const _keep = Object();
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
            countyFips: Value(fields.countyFips),
            appraisalDistrict: Value(fields.appraisalDistrict),
            appraisalDistrictWebsite: Value(fields.appraisalDistrictWebsite),
            appraisalDistrictPhone: Value(fields.appraisalDistrictPhone),
            appraisalDistrictAddress: Value(fields.appraisalDistrictAddress),
            totalAcres: Value(fields.totalAcres),
            wildlifeAcres: Value(fields.wildlifeAcres),
            ecoregion: Value(fields.ecoregion),
            ecoregionKey: Value(fields.ecoregionKey),
            accountNumbers: Value(fields.accountNumbers),
            owners: Value(fields.owners),
            reportRequired: Value(fields.reportRequired),
            reportDueMonth: Value(fields.reportDue?.month),
            reportDueDay: Value(fields.reportDue?.day),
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
            countyFips: Value(fields.countyFips),
            appraisalDistrict: Value(fields.appraisalDistrict),
            appraisalDistrictWebsite: Value(fields.appraisalDistrictWebsite),
            appraisalDistrictPhone: Value(fields.appraisalDistrictPhone),
            appraisalDistrictAddress: Value(fields.appraisalDistrictAddress),
            totalAcres: Value(fields.totalAcres),
            wildlifeAcres: Value(fields.wildlifeAcres),
            ecoregion: Value(fields.ecoregion),
            ecoregionKey: Value(fields.ecoregionKey),
            accountNumbers: Value(fields.accountNumbers),
            owners: Value(fields.owners),
            reportRequired: Value(fields.reportRequired),
            reportDueMonth: Value(fields.reportDue?.month),
            reportDueDay: Value(fields.reportDue?.day),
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
