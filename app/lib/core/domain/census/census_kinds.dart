/// Which census form an entry has, a count in progress, and a run's length
/// in time (S07-3 AC9, AC13, AC14; design 6.1, 6.3 and 6.10).
library;

import 'census_records.dart';

/// The census kinds of design 6.1: what a census entry's detail row makes
/// it.
enum CensusKind {
  /// A spotlight count (`census_surveys.method` `spotlight`).
  count,

  /// An incidental observation (`incidental`).
  observation,

  /// Another survey (`custom`, or a method this build doesn't know).
  otherSurvey,

  /// A harvest record (a `harvest_records` row).
  harvest,

  /// A nest box check (S17-5; D78): a round of the boxes. It has no row of
  /// its own, only a check for each box.
  nestBoxCheck,
}

/// The catalog practices whose `catalogKey` says which form a new entry
/// opens with (design 6.1, rule 1).
abstract final class CensusPracticeKeys {
  static const spotlightCounts = 'spotlight_counts';
  static const incidentalObservations = 'incidental_observations';
  static const harvestRecords = 'harvest_records';
  static const nestBoxChecks = 'nest_box_checks';
}

/// The form a new entry under a practice with [catalogKey] opens with
/// (AC13; design 6.1, rule 1): the count for "Spotlight counts", the
/// observation for "Incidental observations", the harvest for "Harvest
/// records", the round for "Nest box checks" (S17-5); null for any other key or none (the Log work form, with the
/// "Add counts or a harvest record" row).
CensusKind? censusFormFor(String? catalogKey) => switch (catalogKey) {
  CensusPracticeKeys.spotlightCounts => CensusKind.count,
  CensusPracticeKeys.incidentalObservations => CensusKind.observation,
  CensusPracticeKeys.harvestRecords => CensusKind.harvest,
  CensusPracticeKeys.nestBoxChecks => CensusKind.nestBoxCheck,
  _ => null,
};

/// The kind a survey's stored [method] reads as: a method this build
/// doesn't know is another survey (design 6.2, "Reading tolerantly").
CensusKind surveyKindOf(String method) => switch (method) {
  CensusMethods.spotlight => CensusKind.count,
  CensusMethods.incidental => CensusKind.observation,
  _ => CensusKind.otherSurvey,
};

/// What the rules need of an entry's `census_surveys` row.
final class SurveyDetail {
  const SurveyDetail({
    required this.method,
    this.endMinute,
    this.deleted = false,
  });

  /// `method` as stored.
  final String method;

  /// `end_minute`, or null: no end time yet.
  final int? endMinute;

  /// Whether the row is soft-deleted.
  final bool deleted;
}

/// What the rules need of an entry's `harvest_records` row.
final class HarvestDetail {
  const HarvestDetail({this.deleted = false});

  /// Whether the row is soft-deleted.
  final bool deleted;
}

/// A saved entry's kind, from its detail rows (AC13; design 6.1): the
/// survey's kind, or the harvest; null for a plain entry (neither row, or
/// only deleted ones). An entry has at most one of the two (design 6.2's
/// registry rules); were both live, the survey reads first.
///
/// An entry with live nest box checks ([hasBoxChecks]) is a round (S17-5),
/// and so is one with no detail row whose practice in the plan has the
/// catalog key [catalogKey] of "Nest box checks": its boxes aren't checked
/// yet.
CensusKind? censusKindOf({
  SurveyDetail? survey,
  HarvestDetail? harvest,
  bool hasBoxChecks = false,
  String? catalogKey,
}) {
  if (hasBoxChecks) return CensusKind.nestBoxCheck;
  if (survey != null && !survey.deleted) return surveyKindOf(survey.method);
  if (harvest != null && !harvest.deleted) return CensusKind.harvest;
  return catalogKey == CensusPracticeKeys.nestBoxChecks
      ? CensusKind.nestBoxCheck
      : null;
}

// ---------------------------------------------------------------------------
// A count in progress (AC14; D62; design 6.1 and 6.10)

/// What `census.activeRun`'s value means.
enum ActiveRunState {
  /// No value: no count is in progress.
  none,

  /// The value names a live spotlight count with no end time.
  inProgress,

  /// The value names anything else: clear it.
  clear,
}

/// The entry `census.activeRun` names, as read: whether it is deleted, and
/// its survey row, if any.
final class ActiveRunEntry {
  const ActiveRunEntry({this.deleted = false, this.survey});

  final bool deleted;
  final SurveyDetail? survey;
}

/// Whether `census.activeRun`'s [value] names a count in progress (AC14):
/// a live entry ([entry], null when no entry has that id) with a live
/// spotlight survey and no end minute. Any other entry says
/// [ActiveRunState.clear]; no value says [ActiveRunState.none].
ActiveRunState activeRunState(String? value, ActiveRunEntry? entry) {
  if (value == null || value.isEmpty) return ActiveRunState.none;
  final survey = entry?.survey;
  final inProgress =
      entry != null &&
      !entry.deleted &&
      survey != null &&
      !survey.deleted &&
      survey.method == CensusMethods.spotlight &&
      survey.endMinute == null;
  return inProgress ? ActiveRunState.inProgress : ActiveRunState.clear;
}

// ---------------------------------------------------------------------------
// A run's length in time (AC9; O78)

/// Minutes in a day.
const minutesPerDay = 24 * 60;

/// A run's length in minutes: `(end − start)` modulo 24 hours, so 22:40
/// to 00:50 is 130 and 21:00 to 21:00 is 0; null without both times. An
/// end earlier than the start is the next morning (O78).
int? runLengthMinutes(int? startMinute, int? endMinute) {
  if (startMinute == null || endMinute == null) return null;
  return (endMinute - startMinute) % minutesPerDay;
}
