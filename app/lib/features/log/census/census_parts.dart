import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_texts.dart';
import 'census_part.dart';
import 'observation_part.dart';
import 'other_survey_part.dart';

/// Makes a kind's part for a form.
typedef CensusPartMaker = CensusPart Function(CensusPartSetup setup);

/// The census kinds whose part is built, each with its maker (S07-7 AC1;
/// design 6.12). A kind not here opens the Log work form with the row "Add
/// counts or a harvest record", and the row doesn't offer it. S07-8, S07-10
/// and S07-11 each add a line.
final Map<CensusKind, CensusPartMaker> builtCensusParts = {
  CensusKind.observation: ObservationPart.new,
  CensusKind.otherSurvey: OtherSurveyPart.new,
};

/// The parts the forms use: [builtCensusParts]; a test may give its own
/// map (S07-7 AC2).
final censusPartsProvider = Provider<Map<CensusKind, CensusPartMaker>>(
  (ref) => builtCensusParts,
);

/// The kinds of [parts], in the order the row offers them.
List<CensusKind> builtKinds(Map<CensusKind, CensusPartMaker> parts) => [
  for (final kind in censusKindsInOrder)
    if (parts.containsKey(kind)) kind,
];
