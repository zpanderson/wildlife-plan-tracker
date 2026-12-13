/// Maps the census tables' rows to the plain values of
/// `core/domain/census/census_records.dart` (S07-1; D10, D16), so the rules
/// and the screens never see a Drift type. Every value is copied as
/// stored; nothing here throws on a stored word, key or JSON text this
/// build doesn't know.
library;

import '../domain/census/census_records.dart';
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
