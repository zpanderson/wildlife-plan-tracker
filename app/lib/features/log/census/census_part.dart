import 'package:material_ui/material_ui.dart';

import '../../../core/data/census_service.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/count_lines.dart';
import '../../../core/domain/map/map_feature.dart' show MapFeatureType;

/// What a census part starts from (S07-7; design 6.1): the form's property
/// and planned practice, and, on "Edit entry" of a census entry, the
/// detail row it has with its counts.
final class CensusPartSetup {
  CensusPartSetup({
    required this.propertyId,
    this.plannedDescription,
    this.survey,
    this.harvest,
    SurveyTotals? totals,
  }) : totals = totals ?? SurveyTotals.empty;

  final String propertyId;

  /// The planned practice's description; null for unplanned work. Another
  /// survey's name is proposed from it once (S07-7 AC5).
  final String? plannedDescription;

  /// The saved survey "Edit entry" opened with; null for a new part.
  final CensusSurveyInfo? survey;

  /// The saved harvest record "Edit entry" opened with; null for a new
  /// part.
  final HarvestInfo? harvest;

  /// The saved survey's counts: the sums of its live lines.
  final SurveyTotals totals;
}

/// One kind's fields in the Log work form (S07-7; design 6.1 and 6.12): a
/// census part. The form has one place for it, which shows the part first
/// and gives the part's inputs to the form's one session (D42); a form with
/// a part saves through `CensusService` (S07-4). Each kind is one file under
/// `features/log/census/`, and `census_parts.dart` maps a kind to its part.
///
/// The part notifies when what it shows changes other than through its
/// text fields (a species added to the counts table), so the form's session
/// reads its inputs again.
abstract class CensusPart extends ChangeNotifier {
  /// The kind this part saves.
  CensusKind get kind;

  /// The part's raw inputs (D42): texts as typed, selections and rows. The
  /// form adds them to its own, so leaving with any change asks.
  Object? get inputs;

  /// The detail row's fields as the form opened with them (D41); null when
  /// the part was added to the form (a new record, or the row "Add counts
  /// or a harvest record" on a saved plain entry).
  CensusDetailFields? get openedDetail;

  /// The detail row's fields now. Read only after the form's fields were
  /// checked, so every field holds a valid value.
  CensusDetailFields detailNow();

  /// The counts table's numbers by species and class as the form opened
  /// with them (a pair not in it is 0).
  Map<CountKey, int> get openedCounts => const {};

  /// The counts table's numbers now; read after the check, as
  /// [detailNow].
  Map<CountKey, int> countsNow() => const {};

  /// The number harvested, for the proposed amount (S07-3 AC15).
  int? get quantity => null;

  /// The run's miles, for the proposed amount (S07-3 AC15).
  double? get miles => null;

  /// The types of the features under "Location on map", given once the
  /// property's features are read and again whenever the chosen features
  /// change. A part may propose from them (S07-10 AC3: "Observed from").
  void featuresChanged(List<MapFeatureType> types) {}

  /// The part's fields, shown first in the form.
  Widget build(BuildContext context);
}
