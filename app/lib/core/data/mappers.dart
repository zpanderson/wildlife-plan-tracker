import '../catalog/property_location.dart';
import '../domain/entry_rules.dart';
import '../domain/frequency.dart';
import '../domain/plan_document.dart';
import '../domain/plan_rules.dart';
import '../domain/practice_progress.dart';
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

  PlannedPracticeInfo toInfo() => PlannedPracticeInfo(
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

  PlanFileSummary get summary => (fileName: fileName, kind: fileKind);
}
