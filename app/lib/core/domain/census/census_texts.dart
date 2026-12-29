/// The census texts of "Log work" and the entry screens (S07-7; design 6.1
/// and 6.4; the backlog's "Texts and labels"). Pure Dart, so the form, the
/// Entry screen, the entry tile and their tests share one spelling.
library;

import 'census_kinds.dart';
import 'nest_box_texts.dart' show nestBoxCheckLabel;

abstract final class CensusTexts {
  /// The row at the top of the Log work form (rule 2), and the title of the
  /// choice it opens.
  static const addRow = 'Add counts or a harvest record';

  /// The choice's way out.
  static const cancel = 'Cancel';

  /// "Performed by" on a count, an observation or another survey.
  static const observers = 'Observers';

  /// "Performed by" on a harvest record.
  static const hunter = 'Hunter';

  /// The fold for the entry's own fields.
  static const moreDetails = 'More details';

  /// The entry's amount, under "More details" (design 6.4).
  static const countsAs = 'Counts as';

  /// Another survey's name.
  static const surveyName = 'Survey name';

  /// The counts table's heading.
  static const counts = 'Counts';

  /// The counts table's button that adds a species.
  static const countAnotherSpecies = 'Count another species';

  /// A refused or failed Save of a census form (the existing text).
  static const saveFailed = "The entry couldn't be saved.";

  /// What a survey's delete takes with it, in "Delete entry"'s question.
  static const deletedCounts = 'counts';

  /// What a harvest record's delete takes with it.
  static const deletedHarvestDetails = 'harvest details';

  /// What a round's delete takes with it (S17-5).
  static const deletedBoxChecks = 'box checks';
}

/// The row's words for [kind]: the choice's options and the heading of the
/// census part on the Entry screen ("Spotlight count", "Observation",
/// "Other survey", "Harvest record").
String censusKindLabel(CensusKind kind) => switch (kind) {
  CensusKind.count => 'Spotlight count',
  CensusKind.observation => 'Observation',
  CensusKind.otherSurvey => 'Other survey',
  CensusKind.harvest => 'Harvest record',
  CensusKind.nestBoxCheck => nestBoxCheckLabel,
};

/// "What was done" proposed for unplanned census work of [kind] when it is
/// empty (design 6.4): the kind's fixed words.
String censusUnplannedDescription(CensusKind kind) => switch (kind) {
  CensusKind.count => 'Spotlight count',
  CensusKind.observation => 'Incidental observation',
  CensusKind.otherSurvey => 'Census survey',
  CensusKind.harvest => 'Harvest record',
  CensusKind.nestBoxCheck => 'Nest box checks',
};

/// "Performed by"'s label on a form of [kind]: "Observers", or "Hunter" on
/// a harvest record (design 6.1).
String censusPerformedByLabel(CensusKind kind) =>
    kind == CensusKind.harvest ? CensusTexts.hunter : CensusTexts.observers;

/// What "Delete entry" says is deleted with an entry of [kind] (the
/// backlog's "Texts and labels"): its counts, its harvest details, or its
/// box checks; null for a plain entry.
String? censusDeletedWith(CensusKind? kind) => switch (kind) {
  null => null,
  CensusKind.harvest => CensusTexts.deletedHarvestDetails,
  CensusKind.nestBoxCheck => CensusTexts.deletedBoxChecks,
  _ => CensusTexts.deletedCounts,
};

/// The kinds in the order the row offers them (design 6.1): Spotlight
/// count, Observation, Other survey, Harvest record, Nest box check.
const censusKindsInOrder = [
  CensusKind.count,
  CensusKind.observation,
  CensusKind.otherSurvey,
  CensusKind.harvest,
  CensusKind.nestBoxCheck,
];
