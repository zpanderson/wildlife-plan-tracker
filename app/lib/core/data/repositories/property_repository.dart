import 'package:drift/drift.dart';

import '../../domain/high_fence.dart';
import '../../domain/ids.dart';
import '../../domain/map/boundary.dart';
import '../../domain/map/geo_point.dart';
import '../../domain/map/geojson.dart';
import '../../domain/map/geometry.dart';
import '../../domain/map/inner_point.dart';
import '../../domain/map/placement.dart';
import '../../domain/map/placement_changes.dart';
import '../../domain/map/placements.dart' show workDateText;
import '../../domain/month_day.dart';
import '../../domain/number_input.dart';
import '../../domain/plan_rules.dart' show dateOnly;
import '../../domain/property_details_input.dart';
import '../../domain/property_input.dart';
import '../../domain/report_requirement.dart';
import '../../domain/write_refusal.dart';
import '../database.dart';
import '../mappers.dart';
import '../place_writes.dart';
import 'stamped_repository.dart';

/// The fields a user edits on a property (PLN-1, without the boundary and
/// the placed map point; with the address's point, which is saved with the
/// address, S04-2). Owners and appraisal accounts are rows of their own,
/// written by `PropertyOwnerRepository.setOwners` and
/// `AppraisalAccountRepository.setAccounts` (S03-29 AC3, AC4, AC24).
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
    this.reportRequired = ReportRequirement.unknown,
    this.reportDue,
    this.additionalCounties = const [],
    this.locationDescription,
    this.legalDescription,
    this.highFence,
    this.highFenceNote,
    this.addressStreet,
    this.addressCity,
    this.addressState,
    this.addressZip,
    this.addressPoint,
  });

  /// The editable fields of [property], e.g. to change some of them. The
  /// fields a screen doesn't show are copied as stored, so saving them
  /// back changes nothing (S03-29 AC3). Additional counties and the
  /// address's point are read tolerantly ([readAdditionalCounties],
  /// [readPointText], D16): one that can't be read is none here, and
  /// [PropertyRepository.update] leaves its stored text alone.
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
    reportRequired: property.reportRequired,
    reportDue: switch ((property.reportDueMonth, property.reportDueDay)) {
      (final int month, final int day) => MonthDay(month, day),
      _ => null,
    },
    additionalCounties: readAdditionalCounties(property.additionalCounties),
    locationDescription: property.locationDescription,
    legalDescription: property.legalDescription,
    highFence: property.highFence,
    highFenceNote: property.highFenceNote,
    addressStreet: property.addressStreet,
    addressCity: property.addressCity,
    addressState: property.addressState,
    addressZip: property.addressZip,
    addressPoint: switch (property.addressPoint) {
      final text? => readPointText(text).point,
      null => null,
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
  final ReportRequirement reportRequired;

  /// The annual report's due date (CAD-2, Q20).
  final MonthDay? reportDue;

  /// The other counties the property is in, as FIPS codes, in the order
  /// chosen (O16).
  final List<String> additionalCounties;

  /// "Location": distance and direction from the nearest town (O16).
  final String? locationDescription;
  final String? legalDescription;
  final HighFence? highFence;
  final String? highFenceNote;

  /// The physical address (O16), cleaned by [cleanAddress].
  final String? addressStreet;
  final String? addressCity;
  final String? addressState;
  final String? addressZip;

  /// The address's point (S04-2, O25, D22): where a picked address
  /// suggestion put the property, saved with the address in D15's written
  /// form. Worked out on Save by `addressPointOnSave`. A point needs an
  /// address ([validate]). It never changes the placed point or the
  /// boundary.
  final GeoPoint? addressPoint;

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
    ReportRequirement? reportRequired,
    Object? reportDue = _keep,
    List<String>? additionalCounties,
    Object? locationDescription = _keep,
    Object? legalDescription = _keep,
    Object? highFence = _keep,
    Object? highFenceNote = _keep,
    Object? addressStreet = _keep,
    Object? addressCity = _keep,
    Object? addressState = _keep,
    Object? addressZip = _keep,
    Object? addressPoint = _keep,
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
      reportRequired: reportRequired ?? this.reportRequired,
      reportDue: pick(reportDue, this.reportDue),
      additionalCounties: additionalCounties ?? this.additionalCounties,
      locationDescription: pick(locationDescription, this.locationDescription),
      legalDescription: pick(legalDescription, this.legalDescription),
      highFence: pick(highFence, this.highFence),
      highFenceNote: pick(highFenceNote, this.highFenceNote),
      addressStreet: pick(addressStreet, this.addressStreet),
      addressCity: pick(addressCity, this.addressCity),
      addressState: pick(addressState, this.addressState),
      addressZip: pick(addressZip, this.addressZip),
      addressPoint: pick(addressPoint, this.addressPoint),
    );
  }

  static const _keep = Object();

  /// Runs the blocking rules of S02-7's table and section 1's S03-29 rows
  /// for a property (NFR-15, D11): the name; the total and wildlife acres
  /// (numbers, total acres required with wildlife acres, wildlife acres not
  /// over the total; S02-8); the additional counties (each `48` and 3
  /// digits, no repeat, not the County's code; S03-29 AC3); and the lengths
  /// and formats of the physical address, Location, Legal description and
  /// High fence note (S03-29 AC1). The minimum acreage note and the high
  /// fence advice are advice and are never checked here. The report due
  /// date is checked by [MonthDay]. An address's point needs an address
  /// (S04-2 AC6).
  ///
  /// With no [stored], every rule runs (`create`). For an update (S03-31
  /// AC8), [stored] is the stored row's fields and [changed] the columns
  /// whose value differs from it (`RowWriter.changedColumns`); only the
  /// rules that read a changed column run, so a value already stored is
  /// never checked again and a new value always is. Total and wildlife
  /// acres are one group (F5); the rule that an additional county isn't the
  /// County reads both `additional_counties` and `county_fips`.
  ///
  /// Throws an [ArgumentError] naming the first failure, with the form's
  /// message.
  void validate({PropertyFields? stored, Set<String>? changed}) {
    assert(
      (stored == null) == (changed == null),
      'stored and changed go together',
    );
    if (_problems(changed: changed).firstOrNull case final problem?) {
      throw ArgumentError.value(problem.value, problem.field, problem.message);
    }
  }

  /// Each field whose value breaks a blocking rule of [validate], once,
  /// with its first failure's message, in the property form's order and
  /// with its labels (S03-31 AC10, S03-29 AC3). Empty for a valid property.
  List<PropertyProblem> problems() => _problems();

  List<PropertyProblem> _problems({Set<String>? changed}) {
    bool runs(List<String> columns) =>
        changed == null || columns.any(changed.contains);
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

    void text(
      String field,
      String label,
      String column,
      String? value,
      String? Function(String) error,
    ) {
      if (value != null && runs([column])) {
        check(field, label, value, error(value));
      }
    }

    if (runs(const [PropertyColumns.name])) {
      check('name', 'Name', name, propertyNameError(name));
    }
    check(
      'additionalCounties',
      'Additional counties',
      additionalCounties,
      (runs(const [PropertyColumns.additionalCounties])
              ? additionalCountiesOwnError(additionalCounties)
              : null) ??
          (runs(PropertyColumns.additionalCountiesAndCounty)
              ? additionalCountyIsCountyError(
                  additionalCounties,
                  countyFips: countyFips,
                )
              : null),
    );
    if (runs(PropertyColumns.acreage)) {
      final acres = acreageErrors(
        totalAcres: numberText(totalAcres),
        wildlifeAcres: numberText(wildlifeAcres),
      );
      check('totalAcres', 'Total acres', totalAcres, acres.total);
      check('wildlifeAcres', 'Wildlife acres', wildlifeAcres, acres.wildlife);
    }
    text(
      'addressStreet',
      'Street address',
      PropertyColumns.addressStreet,
      addressStreet,
      streetError,
    );
    text(
      'addressCity',
      'City',
      PropertyColumns.addressCity,
      addressCity,
      cityError,
    );
    text(
      'addressState',
      'State',
      PropertyColumns.addressState,
      addressState,
      stateError,
    );
    text('addressZip', 'ZIP', PropertyColumns.addressZip, addressZip, zipError);
    if (addressPoint != null && runs(PropertyColumns.addressAndPoint)) {
      final hasAddress = [
        addressStreet,
        addressCity,
        addressState,
        addressZip,
      ].any((part) => part != null && part.trim().isNotEmpty);
      check(
        'addressPoint',
        'Physical address',
        addressPoint,
        hasAddress ? null : addressPointWithoutAddressMessage,
      );
    }
    text(
      'locationDescription',
      'Location',
      PropertyColumns.locationDescription,
      locationDescription,
      locationDescriptionError,
    );
    text(
      'legalDescription',
      'Legal description',
      PropertyColumns.legalDescription,
      legalDescription,
      legalDescriptionError,
    );
    text(
      'highFenceNote',
      'High fence note',
      PropertyColumns.highFenceNote,
      highFenceNote,
      highFenceNoteError,
    );
    return problems;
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

  /// The property form's label, e.g. "Name", "Total acres", "Additional
  /// counties" or "Legal description".
  final String label;

  /// The form's message for the first failure.
  final String message;

  /// The value refused.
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
  static const countyFips = 'county_fips';
  static const totalAcres = 'total_acres';
  static const wildlifeAcres = 'wildlife_acres';
  static const additionalCounties = 'additional_counties';
  static const addressStreet = 'address_street';
  static const addressCity = 'address_city';
  static const addressState = 'address_state';
  static const addressZip = 'address_zip';
  static const addressPoint = 'address_point';
  static const locationDescription = 'location_description';
  static const legalDescription = 'legal_description';
  static const highFenceNote = 'high_fence_note';

  /// Total and wildlife acres: their rules read both (F5).
  static const acreage = [totalAcres, wildlifeAcres];

  /// "An additional county isn't the County" reads both (S03-29 AC3).
  static const additionalCountiesAndCounty = [additionalCounties, countyFips];

  /// "An address's point needs an address" reads the point and the four
  /// parts (S04-2 AC6).
  static const addressAndPoint = [
    addressStreet,
    addressCity,
    addressState,
    addressZip,
    addressPoint,
  ];
}

/// The error for an address's point stored with no address (S04-2 AC6).
/// The form can't make one: `addressPointOnSave` gives none for a cleared
/// address.
const addressPointWithoutAddressMessage =
    'A point from the address needs an address';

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
      // Additional counties that read the same as the stored text aren't
      // written, so a value read tolerantly is never rewritten until the
      // user changes it (D16, S03-29's notes).
      final keepCounties = _sameList(
        readAdditionalCounties(row.additionalCounties),
        fields.additionalCounties,
      );
      final values = _values(
        fields,
        withCounties: !keepCounties,
        withAddressPoint: !_keepsAddressPoint(row, fields),
      );
      final changed = await writer.changedColumns(db.properties, id, values);
      fields.validate(stored: PropertyFields.of(row), changed: changed!);
      return (await writer.update(db.properties, id, values, s))!;
    });
  }

  /// Stores [area] as property [propertyId]'s boundary (S03-7 AC6, M5): a
  /// GeoJSON `Polygon` for one part or a `MultiPolygon` for several, in
  /// D15's written form, and returns the property. The map point is never
  /// touched.
  ///
  /// From schema 5 (S05-1 AC7, AC9) the outline is written to the
  /// property's latest live boundary row, which is stamped and keeps the
  /// earlier outline in `changes` (M10). With no live row, the first row
  /// ([firstBoundaryId]) takes it from the beginning: written, or restored
  /// when it was deleted (its old date cleared, S05-8 AC10), so no second
  /// row is made. When the latest live row is "no boundary from" a day
  /// before today (S05-8's "No boundary from"), the outline is a new row
  /// from today instead; one dated today takes the outline.
  /// `properties.boundary` follows ([deriveBoundary]). Writing the
  /// same boundary again changes nothing.
  ///
  /// Throws an [ArgumentError] when the area has more points than the
  /// limit ([areaPointCountProblem], S04-28 AC1) or a part fails S03-6 AC4
  /// ([areaProblem]), and a [StateError] when there is no such property (or
  /// it is deleted). Nothing is written then.
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final problem = areaPointCountProblem(area) ?? areaProblem(area);
    if (problem != null) throw ArgumentError.value(area, 'area', problem);
    final text = toGeoJson(area);
    final s = await stamp();
    return db.transaction(() async {
      await _requireProperty(propertyId);
      final latest = (await _liveBoundaryRows(propertyId)).lastOrNull;
      final today = workDateText(this.today());
      if (latest != null &&
          latest.boundary == null &&
          latest.effectiveFrom != today) {
        // "No boundary from" an earlier day (S05-8 AC2): the outline drawn
        // on today's map holds from today, and the days since keep no
        // boundary, as the user said. Never written into that row, which
        // would date it from that earlier day (D40).
        await writer.insert(
          db.propertyBoundaries,
          PropertyBoundariesCompanion(
            id: Value(newId()),
            propertyId: Value(propertyId),
            effectiveFrom: Value(today),
            boundary: Value(text),
          ),
          s,
        );
      } else if (latest != null) {
        await writer.update(
          db.propertyBoundaries,
          latest.id,
          PropertyBoundariesCompanion(boundary: Value(text)),
          s,
        );
      } else {
        await _writeFirstBoundary(propertyId, text, s);
      }
      await deriveBoundary(propertyId);
      return (await getById(propertyId))!;
    });
  }

  /// Writes [text] to property [propertyId]'s first boundary row
  /// ([firstBoundaryId], D1), from the beginning: restored when it was
  /// deleted, its old date cleared (S05-8 AC10: "Remove it from every
  /// year" leaves no date to bring back, D40), and inserted when there is
  /// none. A property whose `boundary` was written before its rows (by
  /// another phone or a raw restore) first gets the row holding that
  /// outline, so the earlier one is kept in `changes` (M10).
  Future<void> _writeFirstBoundary(
    String propertyId,
    String text,
    Stamp s,
  ) async {
    final id = firstBoundaryId(propertyId);
    final first = await (db.select(
      db.propertyBoundaries,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    final stored = first == null ? (await getById(propertyId))?.boundary : null;
    await _putFirstBoundary(propertyId, from: null, text: stored ?? text, s: s);
    if (stored != null) {
      await writer.update(
        db.propertyBoundaries,
        id,
        PropertyBoundariesCompanion(boundary: Value(text)),
        s,
      );
    }
  }

  /// Writes property [propertyId]'s first boundary row ([firstBoundaryId])
  /// from [from] (a stored work date; null: from the beginning) holding
  /// [text]: inserted when there is none, and otherwise restored (its
  /// `deleted_at` cleared) with that date and outline, so the row keeps its
  /// `created_at`, the boundary's added date ([boundaryAddedOn], S05-8
  /// AC10), and no second first row is ever made (D36).
  Future<void> _putFirstBoundary(
    String propertyId, {
    required String? from,
    required String? text,
    required Stamp s,
  }) async {
    final id = firstBoundaryId(propertyId);
    final first = await (db.select(
      db.propertyBoundaries,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    if (first == null) {
      await writer.insert(
        db.propertyBoundaries,
        PropertyBoundariesCompanion(
          id: Value(id),
          propertyId: Value(propertyId),
          effectiveFrom: Value(from),
          boundary: Value(text),
        ),
        s,
      );
      return;
    }
    await writer.update(
      db.propertyBoundaries,
      id,
      PropertyBoundariesCompanion(
        effectiveFrom: Value(from),
        boundary: Value(text),
        deletedAt: const Value(null),
      ),
      s,
    );
  }

  /// Sets property [propertyId]'s total acres to [acres], rounded to one
  /// decimal place as the boundary's acreage is shown (S03-12 AC5, "Use"),
  /// and returns the property. Every other field is kept, and the property
  /// is stamped (through [update]).
  ///
  /// Throws an [ArgumentError], writing nothing, when the total would break
  /// S02-8's rules (wildlife acres more than total acres, PLN-14), and a
  /// [StateError] when there is no such property.
  Future<Property> setTotalAcres(String propertyId, double acres) =>
      db.transaction(() async {
        final row = await getById(propertyId);
        if (row == null) throw StateError('No property $propertyId');
        return update(
          propertyId,
          PropertyFields.of(row).copyWith(totalAcres: roundAcres(acres)),
        );
      });

  /// Removes property [propertyId]'s boundary and returns the property:
  /// every live boundary row is soft-deleted, with one `deleted_at` (S05-1
  /// AC9, D3), and `properties.boundary` becomes null ([deriveBoundary]).
  /// Throws a [StateError] when there is no such property.
  Future<Property> clearBoundary(String propertyId) async {
    final s = await stamp();
    return db.transaction(() async {
      await _requireProperty(propertyId);
      // Every live row, one that says nothing included.
      for (final row in await _boundaryRowsQuery(propertyId).get()) {
        await writer.softDelete(db.propertyBoundaries, row.id, s);
      }
      await deriveBoundary(propertyId);
      return (await getById(propertyId))!;
    });
  }

  /// The day property [propertyId]'s boundary was added (S05-8 AC9; D11,
  /// O49's plain case): the local calendar date (D2) of its first row's
  /// `created_at`, the row with [firstBoundaryId], deleted or not (the day
  /// the boundary was first drawn; on a property upgraded from v0.4.0, the
  /// day the property was added, S05-1 AC2). A property with no such row
  /// (a boundary written before its rows, or rows only another client
  /// wrote: observations 15 and 35, the sync design pass's) reads as the
  /// upgrade would have written that row, from the property's own
  /// `created_at`. Null when there is no such property (or it is deleted).
  ///
  /// The one function the boundary's writes ([BoundaryPlaceWrites.parent])
  /// and the Map tab's Save read it from, so the screen never asks what
  /// the write refuses.
  Future<DateTime?> boundaryAddedOn(String propertyId) async {
    final property = await getById(propertyId);
    if (property == null) return null;
    final first =
        await (db.select(db.propertyBoundaries)
              ..where((b) => b.id.equals(firstBoundaryId(propertyId))))
            .getSingleOrNull();
    return dateOnly((first?.createdAt ?? property.createdAt).toLocal());
  }

  /// Makes property [propertyId]'s stored outline [text] its first row
  /// ([firstBoundaryId]), from the beginning: inserted, or restored when it
  /// was deleted. For a boundary written before its rows, so a change asked
  /// about the place the map reads it as (`defaultBoundaryPlacement`) has
  /// a row to change, as a feature's default placement does (S05-8).
  Future<void> _holdStoredBoundary(String propertyId, String text, Stamp s) =>
      _putFirstBoundary(propertyId, from: null, text: text, s: s);

  /// The changes to a property's boundary rows (S05-9): the same writes
  /// as a feature's places ([PlaceWrites]), each taking the property's id,
  /// and the boundary's "Add to the 2023 map?"
  /// ([BoundaryPlaceWrites.addToYear]).
  late final BoundaryPlaceWrites boundaryPlaces = BoundaryPlaceWrites(this);

  /// Works out `properties.boundary` for property [propertyId] (S05-1 AC4;
  /// D7, D36): the outline of its latest live boundary row, null included,
  /// in date order ("from the beginning" first, then by date, then
  /// `created_at`, then id); null with no live row. A row with no date and
  /// no outline says nothing and is skipped. The one function that writes
  /// it, through `RowWriter.setDerived`, so the property isn't stamped and
  /// no change is recorded. Call it after any change to the property's
  /// boundary rows, in the same transaction; running it again changes
  /// nothing.
  Future<void> deriveBoundary(String propertyId) async {
    final latest = (await _liveBoundaryRows(propertyId)).lastOrNull;
    await writer.setDerived(
      db.properties,
      propertyId,
      PropertiesCompanion(boundary: Value(latest?.boundary)),
    );
  }

  /// Property [propertyId]'s live boundary rows that say something, in date
  /// order: "from the beginning" first (SQLite sorts NULL first), then by
  /// date, then `created_at`, then id.
  Future<List<PropertyBoundary>> _liveBoundaryRows(String propertyId) async => [
    for (final row in await _boundaryRowsQuery(propertyId).get())
      if (row.effectiveFrom != null || row.boundary != null) row,
  ];

  SimpleSelectStatement<$PropertyBoundariesTable, PropertyBoundary>
  _boundaryRowsQuery(String propertyId) => db.select(db.propertyBoundaries)
    ..where((b) => b.propertyId.equals(propertyId) & b.deletedAt.isNull())
    ..orderBy([
      (b) => OrderingTerm.asc(b.effectiveFrom),
      (b) => OrderingTerm.asc(b.createdAt),
      (b) => OrderingTerm.asc(b.id),
    ]);

  /// Property [propertyId]'s live boundary rows, in date order, read
  /// tolerantly (S05-1 AC8, D16): an outline this version can't read is
  /// handed out as stored, a date that isn't one keeps its text, and a row
  /// with no date and no outline is left out. Never throws on a row.
  Future<List<Placement>> getBoundaryRows(String propertyId) async =>
      _boundaryPlacements(await _boundaryRowsQuery(propertyId).get());

  /// [getBoundaryRows], emitted again whenever the property's boundary rows
  /// change.
  Stream<List<Placement>> watchBoundaryRows(String propertyId) =>
      _boundaryRowsQuery(propertyId).watch().map(_boundaryPlacements);

  static List<Placement> _boundaryPlacements(List<PropertyBoundary> rows) =>
      List.unmodifiable([
        for (final row in rows)
          if (row.toPlacement() case final place when !place.saysNothing) place,
      ]);

  Future<void> _requireProperty(String propertyId) async {
    if (await getById(propertyId) == null) {
      throw StateError('No property $propertyId');
    }
  }

  /// Stores [point] as property [propertyId]'s map point (S03-29 AC18): a
  /// GeoJSON `Point` in D15's written form, and returns the property, which
  /// is stamped. The boundary is never touched. Writing the same point
  /// again changes nothing.
  ///
  /// A [GeoPoint] holds only a latitude from −90 to 90 and a longitude from
  /// −180 to 180: making one outside them throws an [ArgumentError], so
  /// nothing is written. Throws a [StateError] when there is no such
  /// property (or it is deleted).
  Future<Property> setMapPoint(String propertyId, GeoPoint point) =>
      _writeColumn(
        propertyId,
        PropertiesCompanion(mapPoint: Value(toGeoJson(PointGeometry(point)))),
      );

  /// Removes property [propertyId]'s map point (sets it to null) and
  /// returns the property (S03-29 AC18). Throws a [StateError] when there
  /// is no such property.
  Future<Property> clearMapPoint(String propertyId) => _writeColumn(
    propertyId,
    const PropertiesCompanion(mapPoint: Value(null)),
  );

  /// Removes property [propertyId]'s address's point (sets it to null) and
  /// returns the property, which is stamped (S04-2 AC6, AC7: "Remove"). The
  /// address, the placed point and the boundary are kept. Throws a
  /// [StateError] when there is no such property.
  Future<Property> clearAddressPoint(String propertyId) => _writeColumn(
    propertyId,
    const PropertiesCompanion(addressPoint: Value(null)),
  );

  Future<Property> _writeColumn(
    String propertyId,
    PropertiesCompanion values,
  ) async {
    final s = await stamp();
    return db.transaction(() async {
      if (await getById(propertyId) == null) {
        throw StateError('No property $propertyId');
      }
      return (await writer.update(db.properties, propertyId, values, s))!;
    });
  }

  /// Property [propertyId]'s boundary, read tolerantly: none when it has
  /// none (or there is no such property), and no area with a reason when
  /// the stored text can't be read (D16). Never throws on the stored text.
  Future<BoundaryReading> getBoundary(String propertyId) async =>
      readBoundary((await getById(propertyId))?.boundary);

  /// [getBoundary], emitted again whenever the property changes.
  Stream<BoundaryReading> watchBoundary(String propertyId) =>
      watchById(propertyId).map((property) => readBoundary(property?.boundary));

  /// Whether [update] leaves [row]'s stored `address_point` as it is for
  /// [fields] (S04-2 AC6, D16): when [fields] holds the point it reads as,
  /// so a readable text in another form is never rewritten; and when the
  /// stored text can't be read, [fields] holds none and the four address
  /// parts are unchanged, so a newer app's point stays with its address.
  static bool _keepsAddressPoint(Property row, PropertyFields fields) {
    final text = row.addressPoint;
    if (text == null) return fields.addressPoint == null;
    final stored = readPointText(text).point;
    if (stored != null) return stored == fields.addressPoint;
    return fields.addressPoint == null &&
        row.addressStreet == fields.addressStreet &&
        row.addressCity == fields.addressCity &&
        row.addressState == fields.addressState &&
        row.addressZip == fields.addressZip;
  }

  /// The columns [fields] sets. `owners` and `account_numbers` aren't among
  /// them: they are derived from the owner and account rows (S03-29 AC6,
  /// AC24). With [withCounties] false, `additional_counties` is left out;
  /// with [withAddressPoint] false, `address_point`. The placed point and
  /// the boundary are never among them.
  static PropertiesCompanion _values(
    PropertyFields fields, {
    bool withCounties = true,
    bool withAddressPoint = true,
  }) => PropertiesCompanion(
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
    reportRequired: Value(fields.reportRequired),
    reportDueMonth: Value(fields.reportDue?.month),
    reportDueDay: Value(fields.reportDue?.day),
    additionalCounties: withCounties
        ? Value(writeAdditionalCounties(fields.additionalCounties))
        : const Value.absent(),
    locationDescription: Value(fields.locationDescription),
    legalDescription: Value(fields.legalDescription),
    highFence: Value(fields.highFence),
    highFenceNote: Value(fields.highFenceNote),
    addressStreet: Value(fields.addressStreet),
    addressCity: Value(fields.addressCity),
    addressState: Value(fields.addressState),
    addressZip: Value(fields.addressZip),
    addressPoint: withAddressPoint
        ? Value(switch (fields.addressPoint) {
            final point? => toGeoJson(PointGeometry(point)),
            null => null,
          })
        : const Value.absent(),
  );

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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

/// [PlaceWrites] on `property_boundaries` (S05-9; design 6.5): every
/// outline is an area. The boundary's added date is the day it was first
/// drawn ([PropertyRepository.boundaryAddedOn]), so its writes keep the
/// plain case as a feature's do (S05-8 AC9, D11): "The property changed"
/// on that day, or on the day the outline shown began, is refused as
/// invalid, and a fix is written.
class BoundaryPlaceWrites extends PlaceWrites {
  BoundaryPlaceWrites(this.properties) : super(properties);

  final PropertyRepository properties;

  AppDatabase get _db => properties.db;

  @override
  Future<PlaceParent?> parent(String parentId) async {
    final addedOn = await properties.boundaryAddedOn(parentId);
    return addedOn == null
        ? null
        : PlaceParent(kind: GeometryKind.area, addedOn: addedOn);
  }

  /// A property with a stored boundary and no live row reads as one row
  /// from the beginning holding it (`defaultBoundaryPlacement`). Asked
  /// about that place, the row is made first, so the change has a row to
  /// change, as a feature's default placement is (S05-8).
  @override
  Future<void> beforeChange(String parentId, ShownDates shown, Stamp s) async {
    if (shown.id != firstBoundaryId(parentId)) return;
    if ((await liveRows(parentId)).isNotEmpty) return;
    final stored = (await properties.getById(parentId))?.boundary;
    if (stored != null) {
      await properties._holdStoredBoundary(parentId, stored, s);
    }
  }

  @override
  Future<List<Placement>> liveRows(String parentId) =>
      properties.getBoundaryRows(parentId);

  /// A new row; the first row ([firstBoundaryId]) is restored when it is
  /// stored already (deleted, or live saying nothing), with [from] and
  /// [shape], keeping its `created_at` (S05-8 AC10).
  @override
  Future<void> insertRow(
    String parentId,
    String id,
    String? from,
    String? shape,
    Stamp s,
  ) => id == firstBoundaryId(parentId)
      ? properties._putFirstBoundary(parentId, from: from, text: shape, s: s)
      : properties.writer.insert(
          _db.propertyBoundaries,
          PropertyBoundariesCompanion(
            id: Value(id),
            propertyId: Value(parentId),
            effectiveFrom: Value(from),
            boundary: Value(shape),
          ),
          s,
        );

  @override
  Future<void> updateRow(
    String id,
    Stamp s, {
    Value<String?> from = const Value.absent(),
    Value<String?> shape = const Value.absent(),
  }) => properties.writer.update(
    _db.propertyBoundaries,
    id,
    PropertyBoundariesCompanion(effectiveFrom: from, boundary: shape),
    s,
  );

  @override
  Future<void> deleteRow(String id, Stamp s) =>
      properties.writer.softDelete(_db.propertyBoundaries, id, s);

  /// `deriveBoundary`, for a live property only: a deleted one keeps the
  /// outline it had (QA round 3, observation 14), which only
  /// [storeFromAnotherPhone] could reach; every other write refuses a
  /// deleted property.
  @override
  Future<void> derive(String parentId) async {
    if (await properties.getById(parentId) == null) return;
    await properties.deriveBoundary(parentId);
  }

  /// "Add to the 2023 map?" (design 6.5; S05-13 AC2): the boundary [shape]
  /// drawn on [year]'s map, which has none, as a new row from [shown]'s
  /// date (`applyYearAdd`). [shown] is the `offerYearAdd` the box showed.
  /// On a property with no live row, the row is the first row
  /// ([firstBoundaryId], D36), from the beginning: inserted, or restored
  /// with its `created_at` when it was deleted (S05-8 AC10), so its
  /// `created_at` is the boundary's added date.
  ///
  /// Refused, writing nothing, in the library's order: as `gone` when the
  /// property is gone; then as `changed` when the rows no longer give
  /// [shown] (D40): the year has a boundary now, or the new row's date
  /// would differ; then as `invalid` when [shape] fails today's rules or
  /// [year] isn't a past year (S05-25 AC4).
  Future<List<Placement>> addToYear(
    String propertyId,
    YearAdd shown, {
    required int year,
    required AreaGeometry shape,
  }) => change(propertyId, null, (c) {
    // `offerYearAdd`'s rows, compared before the shape and the year.
    final add = yearAddOn(c.history, year);
    if (add != shown) {
      throw WriteRefused(
        WriteRefusalReason.changed,
        'Shown $shown, stored $add',
      );
    }
    c.checkShape(shape);
    if (year >= c.today.year) {
      throw WriteRefused(WriteRefusalReason.invalid, '$year is not past');
    }
    return applyYearAdd(
      c.before,
      add!,
      shape: shape,
      // With no live row, the boundary drawn is the first (D36, D05-7).
      newId: c.before.isEmpty ? firstBoundaryId(propertyId) : newId(),
      now: c.now,
    );
  });
}
