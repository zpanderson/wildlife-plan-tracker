import '../catalog/property_location.dart';
import '../domain/count_word.dart';
import '../domain/document_kind.dart';
import '../domain/entry_rules.dart';
import '../domain/frequency.dart';
import '../domain/map/boundary.dart';
import '../domain/map/geojson.dart';
import '../domain/map/geometry.dart';
import '../domain/map/map_feature.dart';
import '../domain/map/placement.dart';
import '../domain/plan_document.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_progress.dart';
import '../domain/stored_files.dart';
import '../domain/timing_window.dart';
import 'database.dart';

/// Maps database rows to the domain models the rules work on, so the rules
/// never import Drift.
extension PlanVersionMapping on PlanVersion {
  PlanVersionInfo toInfo() => PlanVersionInfo(
    id: id,
    versionNumber: versionNumber,
    status: status,
    effectiveFrom: effectiveFrom,
    effectiveTo: effectiveTo,
    startYear: startYear,
    endYear: endYear,
  );
}

extension PlannedPracticeMapping on PlannedPractice {
  TimingWindow get window => TimingWindow(windowStartMonth, windowEndMonth);

  Frequency get frequency => Frequency.of(frequencyKind, frequencyCount);

  /// The practice's info; [countWord] is what its catalog entry counts
  /// (S08-9), for whoever has the catalog.
  PlannedPracticeInfo toInfo({CountWord? countWord}) => PlannedPracticeInfo(
    practiceKey: practiceKey,
    activity: activity,
    description: description,
    unit: unit,
    targetAmount: targetAmount,
    years: years,
    window: window,
    frequency: frequency,
    location: location,
    catalogKey: catalogKey,
    sortOrder: sortOrder,
    countWord: countWord,
  );
}

extension LogEntryMapping on LogEntry {
  EntryInfo toInfo() => EntryInfo(
    id: id,
    practiceKey: practiceKey,
    activity: activity,
    startDate: startDate,
    endDate: endDate,
    amount: amount,
    unit: unit,
    description: description,
    createdAt: createdAt,
    deletedAt: deletedAt,
  );
}

extension PracticeCompletionMapping on PracticeCompletion {
  CompletionInfo toInfo() => CompletionInfo(
    practiceKey: practiceKey,
    year: year,
    deletedAt: deletedAt,
  );
}

/// A property's county, district and ecoregion, as the property form and
/// the wizard's property step edit them (S02-6).
extension PropertyLocationOf on Property {
  PropertyLocation get location => PropertyLocation(
    county: county,
    countyFips: countyFips,
    district: appraisalDistrict,
    districtWebsite: appraisalDistrictWebsite,
    districtPhone: appraisalDistrictPhone,
    districtAddress: appraisalDistrictAddress,
    ecoregion: ecoregion,
    ecoregionKey: ecoregionKey,
  );
}

/// A stored file's type and kind (S02-10 AC1), read from its name or its
/// MIME type.
extension DocumentFileType on Document {
  PlanFileType? get fileType => storedFileType(fileName, mimeType);

  PlanFileKind get fileKind => storedFileKind(fileName, mimeType);

  /// Its name as the file lists show it: "B.pdf (deleted)" once its row is
  /// deleted (S03-31 AC5).
  String get title => planFileTitle(fileName, deleted: deletedAt != null);

  PlanFileSummary get summary => (fileName: title, kind: fileKind);

  /// Where this document's copy is, built from its checked ids (S03-23,
  /// D12): a plan file for a `planSource` row, else a document, with the
  /// extension it was saved with ([storedDocumentExtension]). Its stored
  /// `local_path` is never read. Null when the row's ids aren't UUIDs or
  /// its extension isn't known, so it names no file the store can reach.
  FileKey? get fileKey {
    final extension = storedDocumentExtension(fileName, mimeType);
    if (extension == null || !isUuid(id) || !isUuid(propertyId)) return null;
    final kind = this.kind == DocumentKind.planSource
        ? FileKind.planFile
        : FileKind.document;
    if (!kind.extensions.contains(extension)) return null;
    return FileKey(
      kind: kind,
      propertyId: propertyId,
      rowId: id,
      extension: extension,
    );
  }
}

/// A map feature row as the map's rules see it, read tolerantly (S03-7 AC4,
/// D16): a shape this version can't read gives no geometry and a reason,
/// and a type it doesn't know reads as its kind's "other" type. Never
/// throws. With no readable shape, a type this version doesn't know reads
/// as `otherPoint`; such a feature is listed and not drawn.
///
/// [placements] are the feature's live placements in date order (S05-1
/// AC8); without them, the info holds one placement from the beginning.
extension MapFeatureMapping on MapFeature {
  MapFeatureInfo toInfo({List<Placement>? placements}) {
    final reading = readGeometry(geometry);
    final shape = reading.geometry;
    return MapFeatureInfo(
      id: id,
      type: shape == null
          ? MapFeatureType.values.asNameMap()[type] ?? MapFeatureType.otherPoint
          : MapFeatureType.fromName(type, shape.kind),
      name: name,
      geometry: shape,
      activity: activity,
      practiceKey: practiceKey,
      notes: notes,
      unreadableReason: reading.reason,
      placements: placements,
      addedOn: dateOnly(createdAt.toLocal()),
    );
  }
}

/// A `map_feature_placements` row as the rules see it (S05-1 AC8, D16):
/// its date and shape read tolerantly, each kept as stored when it can't
/// be read. Never throws.
extension MapFeaturePlacementMapping on MapFeaturePlacement {
  Placement toPlacement() => Placement.read(
    id: id,
    effectiveFromText: effectiveFrom,
    shapeText: geometry,
    readShape: _readFeatureShape,
    createdAt: createdAt,
  );
}

/// A `property_boundaries` row as the rules see it (S05-1 AC8, D16): an
/// outline that isn't an area reads as one this version can't read, as
/// [readBoundary] reads `properties.boundary`. Never throws.
extension PropertyBoundaryMapping on PropertyBoundary {
  Placement toPlacement() => Placement.read(
    id: id,
    effectiveFromText: effectiveFrom,
    shapeText: boundary,
    readShape: _readBoundaryShape,
    createdAt: createdAt,
  );
}

({Geometry? geometry, String? reason}) _readFeatureShape(String text) {
  final reading = readGeometry(text);
  return (geometry: reading.geometry, reason: reading.reason);
}

({Geometry? geometry, String? reason}) _readBoundaryShape(String text) {
  final reading = readBoundary(text);
  return (geometry: reading.area, reason: reading.reason);
}
