import 'package:material_ui/material_ui.dart';

import '../../../core/data/census_service.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/count_lines.dart';
import '../../../core/domain/entry_validation.dart' show EntryField;
import '../../../core/domain/map/map_feature.dart' show MapFeatureType;
import '../../../core/domain/map/practice_places.dart' show PracticePlaces;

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
    this.host,
    this.proposals,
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

  /// The form's own values the part reads and changes (S07-8); null when
  /// the part is made outside a form (a test).
  final CensusFormHost? host;

  /// What a new record of the kind proposes, loaded before the form shows
  /// (`census_parts.dart`'s `censusProposals`; S07-8's `CountProposals`);
  /// null for a saved record, or when there is nothing to propose.
  final Object? proposals;
}

/// What a new record's proposals are read for (S07-8 AC2): the form's
/// property, and the feature "Log work here" named, if any.
typedef CensusProposalsKey = ({String propertyId, String? featureId});

/// The Log work form's own values a census part reads and changes (S07-8;
/// design 6.1): a count's date, its route among the entry's features
/// (D61), its observers and its amount. The form's fields stay the form's;
/// a part reads them while it builds and changes them only through these.
abstract interface class CensusFormHost {
  /// The entry's date as the form has it now.
  DateTime get date;

  /// The edited entry's id; null for new work.
  String? get entryId;

  /// The entry's features as the form has them now.
  Set<String> get featureIds;

  /// Sets the entry's features; Save writes the links added and removed
  /// (D41).
  void setFeatureIds(Set<String> ids);

  /// "Performed by" ("Observers", "Hunter") as typed.
  TextEditingController get performedBy;

  /// Proposes the amount (S07-3 AC15) from the part as it is now, when
  /// "Counts as" still holds what the form proposed or, with [whenEmpty],
  /// is empty: a count's miles once its route is chosen (S07-8 AC9) or its
  /// date moved (S07-23 AC2, without [whenEmpty]).
  void proposeAmount({bool whenEmpty = true});

  /// Today's date, as the form's date is checked against it (S07-9 AC1).
  DateTime get today;

  /// "Start counting" (S07-9 AC1): the form's Save, which saves the count
  /// with its start time and puts the tally in the form's place.
  void startCounting();

  /// "Check boxes" (S17-5): the form's Save, which saves the round and puts
  /// the box screen in the form's place.
  void checkBoxes();

  /// Whether the form can start a Save now: none runs, and it isn't
  /// discarding or closing.
  bool get canSave;
}

/// The entry's own fields as the form built them, each with its gap, for
/// a part that places them among its own (S07-8 AC2).
final class CensusFormSlots {
  const CensusFormSlots({
    required this.date,
    required this.details,
    required this.performedBy,
    required this.notes,
    required this.locationOnMap,
    required this.photos,
    required this.moreDetails,
    required this.moreDetailsWith,
    required this.takePhoto,
  });

  final Widget date;

  /// The first questions about the job (S10-4), after the part's own
  /// fields; nothing for a practice with none.
  final Widget details;
  final Widget performedBy;
  final Widget notes;
  final Widget locationOnMap;
  final Widget photos;

  /// "More details": the folded questions (S10-4), the amount, hours, cost
  /// and receipts (S07-7 AC6).
  final Widget moreDetails;

  /// "More details" with [leading] after the questions and before the amount (S07-11 AC3: a
  /// harvest's own fields, "Hunter", "Location on map" and "Notes"). The
  /// part names the entry's fields it puts there
  /// ([CensusPart.entryFieldsInMoreDetails]), so an error in one opens it.
  final Widget Function(List<Widget> leading) moreDetailsWith;

  /// "Take photo" (S07-11 AC6): the camera at once, through the form's
  /// photo path, the photo the entry's with "Include in report" on.
  final VoidCallback takePhoto;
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
  /// checked, so every field holds a valid value. Null for a kind with no
  /// detail row (a round of the boxes, S17-5).
  CensusDetailFields? detailNow();

  /// The counts table's numbers by species and class as the form opened
  /// with them (a pair not in it is 0).
  Map<CountKey, int> get openedCounts => const {};

  /// The counts table's numbers now; read after the check, as
  /// [detailNow].
  Map<CountKey, int> countsNow() => const {};

  /// What the entry's places field picks, in place of "Location on map"
  /// (S17-5); null for a kind that keeps "Location on map".
  PracticePlaces? get places => null;

  /// The number harvested, for the proposed amount (S07-3 AC15).
  int? get quantity => null;

  /// The run's miles, for the proposed amount (S07-3 AC15).
  double? get miles => null;

  /// The entry's fields the part's layout puts under "More details"
  /// ([CensusFormSlots.moreDetailsWith]); none by default.
  Set<EntryField> get entryFieldsInMoreDetails => const {};

  /// Whether one of the part's own fields under "More details" has an
  /// error: Save then opens it first (S07-7 AC6). None by default.
  bool get moreDetailsHaveError => false;

  /// Whether the part's own fields under "More details" hold a value of
  /// the user's, so it opens with them shown (S07-7 AC6). None by default.
  bool get moreDetailsHaveValue => false;

  /// The types of the features under "Location on map", given once the
  /// property's features are read and again whenever the chosen features
  /// change. A part may propose from them (S07-10 AC3: "Observed from").
  void featuresChanged(List<MapFeatureType> types) {}

  /// The part's fields, shown first in the form.
  Widget build(BuildContext context);

  /// Proposes the part's values from what [CensusPartSetup.proposals]
  /// holds, once, when the part is added to the form for a new record
  /// (S07-8 AC2), before the amount is proposed. By default nothing.
  void propose() {}

  /// The form's fields with the part's, top to bottom (S07-7 AC6): by
  /// default the part first, then the questions about the job, the date, "Performed by", notes,
  /// "Location on map", photos and "More details". A count places them
  /// its own way (S07-8 AC2).
  List<Widget> layout(BuildContext context, CensusFormSlots slots) => [
    Padding(padding: const EdgeInsets.only(bottom: 16), child: build(context)),
    slots.details,
    slots.date,
    slots.performedBy,
    slots.notes,
    slots.locationOnMap,
    slots.photos,
    slots.moreDetails,
  ];
}
