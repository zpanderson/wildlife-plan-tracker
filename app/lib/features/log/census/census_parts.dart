import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart' show Widget;

import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_texts.dart';
import 'census_part.dart';
import 'count_part.dart';
import 'count_view.dart';
import 'harvest_part.dart';
import 'nest_box_part.dart';
import 'nest_box_view.dart';
import 'observation_part.dart';
import 'other_survey_part.dart';

/// Makes a kind's part for a form.
typedef CensusPartMaker = CensusPart Function(CensusPartSetup setup);

/// The census kinds whose part is built, each with its maker (S07-7 AC1;
/// design 6.12). A kind not here opens the Log work form with the row "Add
/// counts or a harvest record", and the row doesn't offer it. S07-8, S07-10
/// and S07-11 each add a line.
final Map<CensusKind, CensusPartMaker> builtCensusParts = {
  CensusKind.count: CountPart.new,
  CensusKind.observation: ObservationPart.new,
  CensusKind.otherSurvey: OtherSurveyPart.new,
  CensusKind.harvest: HarvestPart.new,
  CensusKind.nestBoxCheck: NestBoxPart.new,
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

/// Reads what a new record of a kind proposes.
typedef CensusProposalsReader =
    ProviderListenable<AsyncValue<Object?>> Function(CensusProposalsKey key);

/// What a new record of each kind proposes, by kind (S07-8 AC2): the form
/// waits for it before it shows, so the proposals are in place when the
/// discard question's snapshot is taken (D42). A kind not here proposes
/// nothing but its amount.
final Map<CensusKind, CensusProposalsReader> censusProposals = {
  CensusKind.count: (key) => countProposalsProvider(key),
  CensusKind.harvest: (key) => harvestProposalsProvider(key),
};

/// Builds a kind's own part of the Entry screen for entry [entryId] of
/// property [propertyId].
typedef CensusViewMaker = Widget Function({
  required String entryId,
  required String propertyId,
});

/// The kinds with a part of their own on the Entry screen (S07-8 AC7,
/// S17-5); a
/// kind not here shows S07-7's census part (its heading and counts).
final Map<CensusKind, CensusViewMaker> censusEntryViews = {
  CensusKind.count: CountView.new,
  CensusKind.nestBoxCheck: NestBoxCheckView.new,
};
