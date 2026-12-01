import 'package:drift/drift.dart';

import '../../domain/map/boundary.dart';
import '../../domain/map/geojson.dart';
import '../../domain/map/geometry.dart';
import '../../domain/month_day.dart';
import '../../domain/number_input.dart';
import '../../domain/property_input.dart';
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

  /// Runs the blocking rules of S02-7's table for a property (NFR-15, D11):
  /// the name, the total and wildlife acres (numbers, total acres required
  /// with wildlife acres, wildlife acres not over the total; S02-8), and
  /// each account number and owner. The minimum acreage note is advice and
  /// is never checked here. The report due date is checked by [MonthDay].
  ///
  /// With no [stored], every rule runs (`create`). For an update (S03-31
  /// AC8), [stored] is the stored row's fields and [changed] the columns
  /// whose value differs from it (`RowWriter.changedColumns`); only the
  /// rules that read a changed column run, so a value already stored is
  /// never checked again and a new value always is:
  /// - the name's rules when `name` changed;
  /// - the acreage rules, as one group (F5), when `total_acres` or
  ///   `wildlife_acres` changed;
  /// - for account numbers and owners, each item that isn't in the stored
  ///   list, against every other item for the repeat rule. Items that are
  ///   in the stored list aren't checked, nor compared with each other.
  ///
  /// Throws an [ArgumentError] naming the first failure, with the form's
  /// message.
  void validate({PropertyFields? stored, Set<String>? changed}) {
    assert(
      (stored == null) == (changed == null),
      'stored and changed go together',
    );
    if (_problems(stored: stored, changed: changed).firstOrNull
        case final problem?) {
      throw ArgumentError.value(problem.value, problem.field, problem.message);
    }
  }

  /// Each field whose value breaks a blocking rule of [validate], once,
  /// with its first failure's message, in the property form's order
  /// (S03-31 AC10). Empty for a valid property.
  List<PropertyProblem> problems() => _problems();

  List<PropertyProblem> _problems({
    PropertyFields? stored,
    Set<String>? changed,
  }) {
    bool runs(List<String> columns) =>
        stored == null || columns.any(changed!.contains);
    final problems = <PropertyProblem>[];
    void check(String field, String label, Object? value, String? message) {
      if (message == null) return;
      problems.add(
        PropertyProblem(
          field: field,
          label: label,
          value: value,
          message: message,
        ),
      );
    }

    if (runs(const [PropertyColumns.name])) {
      check('name', 'Name', name, propertyNameError(name));
    }
    if (runs(PropertyColumns.acreage)) {
      final acres = acreageErrors(
        totalAcres: numberText(totalAcres),
        wildlifeAcres: numberText(wildlifeAcres),
      );
      check('totalAcres', 'Total acres', totalAcres, acres.total);
      check('wildlifeAcres', 'Wildlife acres', wildlifeAcres, acres.wildlife);
    }
    if (runs(const [PropertyColumns.accountNumbers])) {
      final (item, message) = _firstItemError(
        accountNumbers,
        stored?.accountNumbers,
        accountNumberError,
      );
      check('accountNumbers', 'Appraisal account numbers', item, message);
    }
    if (runs(const [PropertyColumns.owners])) {
      final (item, message) = _firstItemError(
        owners,
        stored?.owners,
        ownerError,
      );
      check('owners', 'Owners', item, message);
    }
    return problems;
  }

  /// The first item of [items] that breaks [error], and its message.
  ///
  /// With no [storedItems], each item is checked against the items above
  /// it, as the form does. Otherwise only the items that aren't in
  /// [storedItems] (each stored item matching one item) are checked, each
  /// against every other item.
  static (String?, String?) _firstItemError(
    List<String> items,
    List<String>? storedItems,
    String? Function(String text, {List<String> earlier}) error,
  ) {
    final unmatched = storedItems == null ? null : [...storedItems];
    for (var i = 0; i < items.length; i++) {
      final List<String> others;
      if (unmatched == null) {
        others = items.sublist(0, i);
      } else {
        if (unmatched.remove(items[i])) continue;
        others = [...items]..removeAt(i);
      }
      final message = error(items[i], earlier: others);
      if (message != null) return (items[i], message);
    }
    return (null, null);
  }
}

/// A property field whose value breaks a blocking rule
/// ([PropertyFields.problems], S03-31 AC10).
final class PropertyProblem {
  const PropertyProblem({
    required this.field,
    required this.label,
    required this.message,
    this.value,
  });

  /// The [PropertyFields] field, as [ArgumentError.name] names it.
  final String field;

  /// The property form's label: "Name", "Total acres", "Wildlife acres",
  /// "Appraisal account numbers" or "Owners".
  final String label;

  /// The form's message for the first failure.
  final String message;

  /// The value refused: the field's value, or the list's item.
  final Object? value;

  @override
  bool operator ==(Object other) =>
      other is PropertyProblem &&
      other.field == field &&
      other.label == label &&
      other.message == message &&
      other.value == value;

  @override
  int get hashCode => Object.hash(field, label, message, value);

  @override
  String toString() => 'PropertyProblem($field, "$message")';
}

/// The `properties` columns [PropertyFields.validate]'s rules read.
abstract final class PropertyColumns {
  static const name = 'name';
  static const totalAcres = 'total_acres';
  static const wildlifeAcres = 'wildlife_acres';
  static const accountNumbers = 'account_numbers';
  static const owners = 'owners';

  /// Total and wildlife acres: their rules read both (F5).
  static const acreage = [totalAcres, wildlifeAcres];
}

/// Properties: create, edit, list.
class PropertyRepository extends StampedRepository {
  PropertyRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
    super.changeSink,
  });

  /// Stores a new property and returns it.
  ///
  /// Throws an [ArgumentError] when [fields] breaks a blocking rule
  /// ([PropertyFields.validate]); nothing is written then.
  Future<Property> create(PropertyFields fields) async {
    fields.validate();
    final s = await stamp();
    return writer.insert(db.properties, _values(fields), s);
  }

  /// Replaces the editable fields of property [id] and returns it. Nothing
  /// is written when no field differs.
  ///
  /// Only the blocking rules that read a field whose value differs from the
  /// stored row run (S03-31 AC8, [PropertyFields.validate]), so a stored
  /// value that breaks a rule never stops a change to another field.
  ///
  /// Throws an [ArgumentError] when a changed field breaks a blocking rule,
  /// and a [StateError] when there is no such property (or it is deleted).
  /// Nothing is written then.
  Future<Property> update(String id, PropertyFields fields) async {
    final s = await stamp();
    return db.transaction(() async {
      final row = await getById(id);
      if (row == null) throw StateError('No property $id');
      final values = _values(fields);
      final changed = await writer.changedColumns(db.properties, id, values);
      fields.validate(stored: PropertyFields.of(row), changed: changed!);
      return (await writer.update(db.properties, id, values, s))!;
    });
  }

  /// Stores [area] as property [propertyId]'s boundary (S03-7 AC6, M5): a
  /// GeoJSON `Polygon` for one part or a `MultiPolygon` for several, in
  /// D15's written form, and returns the property. The property is stamped,
  /// and the earlier boundary is kept in `changes` (M10). Writing the same
  /// boundary again changes nothing. The map point is never touched.
  ///
  /// Throws an [ArgumentError] when a part fails S03-6 AC4 ([areaProblem]),
  /// and a [StateError] when there is no such property (or it is deleted).
  /// Nothing is written then.
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final problem = areaProblem(area);
    if (problem != null) throw ArgumentError.value(area, 'area', problem);
    return _writeBoundary(propertyId, toGeoJson(area));
  }

  /// Removes property [propertyId]'s boundary (sets it to null) and returns
  /// the property. Throws a [StateError] when there is no such property.
  Future<Property> clearBoundary(String propertyId) =>
      _writeBoundary(propertyId, null);

  Future<Property> _writeBoundary(String propertyId, String? text) async {
    final s = await stamp();
    return db.transaction(() async {
      if (await getById(propertyId) == null) {
        throw StateError('No property $propertyId');
      }
      return (await writer.update(
        db.properties,
        propertyId,
        PropertiesCompanion(boundary: Value(text)),
        s,
      ))!;
    });
  }

  /// Property [propertyId]'s boundary, read tolerantly: none when it has
  /// none (or there is no such property), and no area with a reason when
  /// the stored text can't be read (D16). Never throws on the stored text.
  Future<BoundaryReading> getBoundary(String propertyId) async =>
      readBoundary((await getById(propertyId))?.boundary);

  /// [getBoundary], emitted again whenever the property changes.
  Stream<BoundaryReading> watchBoundary(String propertyId) => watchById(
    propertyId,
  ).map((property) => readBoundary(property?.boundary));

  static PropertiesCompanion _values(PropertyFields fields) =>
      PropertiesCompanion(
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
      );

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
