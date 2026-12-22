import 'package:material_ui/material_ui.dart';

import '../../../core/data/census_service.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/observation.dart';
import '../../../core/domain/map/map_feature.dart' show MapFeatureType;
import '../../../core/widgets/form_session.dart' show FormInput;
import 'census_part.dart';
import 'counts_table.dart';

/// "Observation" (S07-10; CEN-1; design 6.1, "An observation"): "Observed
/// from" and the counts table, saved as a `census_surveys` row of method
/// `incidental`. Where it was seen is the entry's "Location on map" (O79).
///
/// "Observed from" is the user's choice. A new observation proposes it
/// once from the features under "Location on map" (a feeder, a food plot,
/// a blind or stand) while the user hasn't chosen (AC3); the proposal isn't
/// a change of the user's, as the proposed amount isn't (S07-7's reading
/// 2). A stored word this build doesn't know reads as not recorded, and a
/// Save that doesn't change it leaves it as stored (AC4, D41).
class ObservationPart extends CensusPart {
  ObservationPart(CensusPartSetup setup)
    : propertyId = setup.propertyId,
      _saved = setup.survey,
      _opened = setup.survey?.knownObservedFrom,
      _table = CountsTableController(
        opened: setup.survey == null ? null : setup.totals,
      ) {
    _place.value = _opened;
    _table.addListener(notifyListeners);
  }

  final String propertyId;
  final CensusSurveyInfo? _saved;

  /// "Observed from" as the form opened: the stored word when this build
  /// knows it, else null (not recorded).
  final String? _opened;

  /// "Observed from" now: the chip selected, or none.
  final _place = ValueNotifier<String?>(null);

  /// Whether the user has tapped a chip.
  var _chosen = false;

  /// Whether "Observed from" was proposed: it is, once at most.
  var _proposed = false;

  final CountsTableController _table;

  @override
  CensusKind get kind => CensusKind.observation;

  /// "Observed from" as the user left it (a proposal isn't the user's), and
  /// the counts table's (D42).
  @override
  Object get inputs => [
    _chosen ? _place.value : _opened,
    FormInput(_table.inputs),
  ];

  @override
  SurveyFields? get openedDetail => switch (_saved) {
    null => null,
    final saved => SurveyFields(
      method: saved.method,
      methodName: saved.methodName,
      startMinute: saved.startMinute,
      endMinute: saved.endMinute,
      observedFrom: saved.observedFrom,
      temperatureF: saved.temperatureF,
      windMph: saved.windMph,
      windDirection: saved.windDirection,
      cloudCoverPct: saved.cloudCoverPct,
      weatherNotes: saved.weatherNotes,
    ),
  };

  @override
  SurveyFields detailNow() {
    final opened = openedDetail;
    if (opened == null) {
      return SurveyFields(
        method: CensusMethods.incidental,
        observedFrom: _place.value,
      );
    }
    // "Observed from" is this part's only column: unchanged, it is the word
    // as stored, a word this build doesn't know included; the others stay
    // as opened, so a Save writes none of them (D41).
    final place = _place.value;
    return SurveyFields(
      method: opened.method,
      methodName: opened.methodName,
      startMinute: opened.startMinute,
      endMinute: opened.endMinute,
      observedFrom: place == _opened ? opened.observedFrom : place,
      temperatureF: opened.temperatureF,
      windMph: opened.windMph,
      windDirection: opened.windDirection,
      cloudCoverPct: opened.cloudCoverPct,
      weatherNotes: opened.weatherNotes,
    );
  }

  @override
  Map<CountKey, int> get openedCounts => _table.opened;

  @override
  Map<CountKey, int> countsNow() => _table.countsNow();

  /// AC3: proposes "Observed from" from the features' types, once, on a new
  /// observation the user hasn't chosen a place for.
  @override
  void featuresChanged(List<MapFeatureType> types) {
    if (_saved != null || _chosen || _proposed) return;
    final proposed = proposedObservedFrom(types);
    if (proposed == null) return;
    _proposed = true;
    _place.value = proposed;
    notifyListeners();
  }

  /// A chip tapped: its place, or none when it was the one selected.
  void _choose(String word, bool selected) {
    _chosen = true;
    _place.value = selected ? word : null;
    notifyListeners();
  }

  @override
  Widget build(BuildContext context) => _part(context);

  /// "Observed from", then [locationOnMap] when given (S07-29, O84: the
  /// two places together), then the counts table.
  Widget _part(BuildContext context, {Widget? locationOnMap}) => Column(
    key: const ValueKey('census-part-observation'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ValueListenableBuilder<String?>(
          valueListenable: _place,
          builder: (context, place, _) =>
              _ObservedFrom(place: place, onChanged: _choose),
        ),
      ),
      ?locationOnMap,
      CountsTable(propertyId: propertyId, controller: _table),
    ],
  );

  /// S07-29 (O84): "Location on map" directly under "Observed from"; the
  /// other fields in S07-7's order.
  @override
  List<Widget> layout(BuildContext context, CensusFormSlots slots) => [
    Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _part(context, locationOnMap: slots.locationOnMap),
    ),
    slots.details,
    slots.date,
    slots.performedBy,
    slots.notes,
    slots.photos,
    slots.moreDetails,
  ];

  @override
  void dispose() {
    _place.dispose();
    _table
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}

/// "Observed from": a chip a place ("Feeder", "Food plot", "Blind",
/// "Vehicle", "Other"), one selected at most. Tapping the selected chip
/// leaves none (not recorded).
class _ObservedFrom extends StatelessWidget {
  const _ObservedFrom({required this.place, required this.onChanged});

  final String? place;
  final void Function(String word, bool selected) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('observed-from'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            ObservationTexts.observedFrom,
            style: theme.textTheme.titleSmall,
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final word in ObservedFromWords.all)
              ChoiceChip(
                key: ValueKey('observed-from-$word'),
                label: Text(observedFromLabel(word)),
                selected: place == word,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (selected) => onChanged(word, selected),
              ),
          ],
        ),
      ],
    );
  }
}
