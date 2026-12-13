/// The amount a census form proposes once (S07-3 AC15; design 6.4, "The
/// amount"). It is the entry's own field, a person's statement under
/// "Counts as", and is never worked out again.
library;

import '../practice_unit.dart';
import 'census_kinds.dart';
import 'herd_figures.dart';

/// The proposed amount of a [kind] of census work under a practice whose
/// unit is [unit]: 1 for a count, an observation or another survey when
/// the unit is `each`; the number harvested ([quantity]) when the unit is
/// `head` or `each`; the run's [miles], rounded half up to two decimals,
/// for a count when the unit is `miles`; otherwise null (left blank).
double? proposedCensusAmount({
  required CensusKind kind,
  required PracticeUnit? unit,
  int? quantity,
  double? miles,
}) => switch ((kind, unit)) {
  (CensusKind.harvest, PracticeUnit.head || PracticeUnit.each) =>
    quantity?.toDouble(),
  (CensusKind.harvest, _) => null,
  (_, PracticeUnit.each) => 1,
  (CensusKind.count, PracticeUnit.miles) =>
    miles == null || !miles.isFinite || miles < 0
        ? null
        : hundredthsHalfUp(miles) / 100,
  _ => null,
};
