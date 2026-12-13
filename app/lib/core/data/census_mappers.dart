/// Maps the census tables' rows to the plain values of
/// `core/domain/census/census_records.dart` (S07-1; D10, D16), so the rules
/// and the screens never see a Drift type, and those values to what the
/// rules of S07-3 take (S07-4): the one place a stored row becomes a
/// rule's input. Every value is copied as stored; nothing here throws on a
/// stored word, key or JSON text this build doesn't know.
library;

import '../domain/census/census_kinds.dart' show HarvestDetail, SurveyDetail;
import '../domain/census/census_records.dart';
import '../domain/census/count_lines.dart' show CountLine;
import '../domain/census/route_rules.dart' show VisibilityMeasurement;
import '../domain/census/species.dart' show PropertySpeciesChoice;
import 'database.dart';

/// A stored yes-or-no (`0`, `1` or null; the CHECK allows nothing else).
bool? _yesNo(int? stored) => stored == null ? null : stored != 0;

extension CensusSurveyMapping on CensusSurvey {
  CensusSurveyInfo toInfo() => CensusSurveyInfo(
    stamps: CensusRowStamps(
      id: id,
      createdAt: createdAt,
      createdBy: createdBy,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
      deletedAt: deletedAt,
    ),
    propertyId: propertyId,
    logEntryId: logEntryId,
    method: method,
    methodName: methodName,
    startMinute: startMinute,
    endMinute: endMinute,
    observedFrom: observedFrom,
    temperatureF: temperatureF,
    windMph: windMph,
    windDirection: windDirection,
    cloudCoverPct: cloudCoverPct,
    weatherNotes: weatherNotes,
  );
}

extension CensusCountMapping on CensusCount {
  CensusCountLine toLine() => CensusCountLine(
    stamps: CensusRowStamps(
      id: id,
      createdAt: createdAt,
      createdBy: createdBy,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
      deletedAt: deletedAt,
    ),
    propertyId: propertyId,
    surveyId: surveyId,
    speciesKey: speciesKey,
    classKey: classKey,
    count: count,
  );
}

extension HarvestRecordMapping on HarvestRecord {
  HarvestInfo toInfo() => HarvestInfo(
    stamps: CensusRowStamps(
      id: id,
      createdAt: createdAt,
      createdBy: createdBy,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
      deletedAt: deletedAt,
    ),
    propertyId: propertyId,
    logEntryId: logEntryId,
    speciesKey: speciesKey,
    quantity: quantity,
    sex: sex,
    ageYears: ageYears,
    ageClass: ageClass,
    weightLb: weightLb,
    weightKind: weightKind,
    lactating: _yesNo(lactating),
    measurements: HarvestMeasurements.read(measurements),
  );
}

extension RouteVisibilityMapping on RouteVisibilityRow {
  RouteVisibilityInfo toInfo() => RouteVisibilityInfo(
    stamps: CensusRowStamps(
      id: id,
      createdAt: createdAt,
      createdBy: createdBy,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
      deletedAt: deletedAt,
    ),
    propertyId: propertyId,
    mapFeatureId: mapFeatureId,
    effectiveFromText: effectiveFrom,
    visibleAcres: visibleAcres,
    readingsText: readings,
    routeMiles: routeMiles,
    notes: notes,
  );
}

extension PropertySpeciesMapping on PropertySpeciesRow {
  PropertySpeciesInfo toInfo() => PropertySpeciesInfo(
    stamps: CensusRowStamps(
      id: id,
      createdAt: createdAt,
      createdBy: createdBy,
      updatedAt: updatedAt,
      updatedBy: updatedBy,
      deletedAt: deletedAt,
    ),
    propertyId: propertyId,
    speciesKey: speciesKey,
    name: name,
    speciesGroup: speciesGroup,
    listed: _yesNo(listed),
  );
}

// ---------------------------------------------------------------------------
// The rows as the rules read them (S07-3's inputs; S07-4)

extension CensusSurveyRuleInput on CensusSurveyInfo {
  /// What the rules need of the survey: its method, end and deletion.
  SurveyDetail toDetail() =>
      SurveyDetail(method: method, endMinute: endMinute, deleted: isDeleted);
}

extension CensusCountRuleInput on CensusCountLine {
  /// The line as the count rules read it (`countTotals`, `countLineWrites`).
  CountLine toCountLine() => CountLine(
    id: id,
    speciesKey: speciesKey,
    classKey: classKey,
    count: count,
    createdAt: stamps.createdAt,
    deleted: isDeleted,
  );
}

extension HarvestRuleInput on HarvestInfo {
  /// What the rules need of the harvest record: whether it is deleted.
  HarvestDetail toDetail() => HarvestDetail(deleted: isDeleted);
}

extension RouteVisibilityRuleInput on RouteVisibilityInfo {
  /// The measurement as the route rules read it (rule 3), its date as
  /// stored.
  VisibilityMeasurement toMeasurement() => VisibilityMeasurement(
    id: id,
    effectiveFrom: effectiveFromText,
    visibleAcres: visibleAcres,
    readingsText: readingsText,
    routeMiles: routeMiles,
    createdAt: stamps.createdAt,
    deleted: isDeleted,
  );
}

extension PropertySpeciesRuleInput on PropertySpeciesInfo {
  /// The row as the species rules read it (`resolveSpecies`,
  /// `listedSpecies`).
  PropertySpeciesChoice toPropertySpeciesChoice() => PropertySpeciesChoice(
    key: speciesKey,
    name: name,
    group: speciesGroup,
    listed: listed,
  );
}
