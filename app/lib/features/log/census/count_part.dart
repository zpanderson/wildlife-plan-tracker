import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/census_providers.dart';
import '../../../core/app/route_visibility.dart';
import '../../../core/data/census_service.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_records.dart';
import '../../../core/domain/census/census_validation.dart';
import '../../../core/domain/census/count_runs.dart';
import '../../../core/domain/census/count_texts.dart';
import '../../../core/domain/census/route_rules.dart';
import '../../../core/domain/census/tally.dart' show TallyTexts;
import '../../../core/domain/map/geometry.dart' show GeometryKind;
import '../../../core/domain/map/map_feature.dart';
import '../../../core/domain/map/map_views.dart' show featureHistory;
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/count_banner.dart';
import '../../../core/widgets/form_session.dart' show FormInput;
import '../../../core/widgets/more_details.dart';
import '../entry_providers.dart';
import 'census_part.dart';
import 'count_times.dart';
import 'counts_table.dart';
import 'route_field.dart';
import 'weather_fields.dart';

/// What a new count proposes (S07-8 AC2; design 6.1): the property's last
/// count's observers, and its route: the line "Log work here" named, else
/// the last count's one line, with the route's measurements for its miles
/// (S07-3 AC15). Read from the records, never stored (gap 15).
final class CountProposals {
  const CountProposals({
    this.observers,
    this.route,
    this.measurements = const [],
    this.lineIds = const {},
  });

  /// The last count's observers.
  final String? observers;

  /// The route proposed, live; null for none.
  final MapFeatureInfo? route;

  /// [route]'s live measurements.
  final List<VisibilityMeasurement> measurements;

  /// The property's lines, deleted ones included: a form that already
  /// names one has its route, and [route] doesn't join it (D07-5).
  final Set<String> lineIds;
}

/// What a new count of a property proposes, given the feature "Log work
/// here" named ([CensusProposalsKey]): loaded before the count's form
/// shows, so the form opens with it (D42's snapshot holds it). An error
/// when the counts or the features can't be read; the form then proposes
/// nothing. A route's measurements that can't be read give no miles.
final countProposalsProvider = Provider.autoDispose
    .family<AsyncValue<CountProposals>, CensusProposalsKey>((ref, key) {
      final runs = ref.watch(spotlightRunsProvider(key.propertyId));
      final features = ref.watch(propertyMapFeaturesProvider(key.propertyId));
      for (final value in [runs, features]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!runs.hasValue || !features.hasValue) return const AsyncLoading();
      final lineIds = {
        for (final feature in features.requireValue)
          if (feature.info.kind == GeometryKind.line) feature.id,
      };
      final live = {
        for (final feature in features.requireValue)
          if (feature.deletedAt == null) feature.id: feature.info,
      };
      bool isLine(String id) => live[id]?.kind == GeometryKind.line;
      final last = lastLoggedRun(runs.requireValue);
      String? routeId;
      if (key.featureId case final id? when isLine(id)) {
        routeId = id;
      } else if (last != null) {
        final lines = [
          for (final id in last.featureIds)
            if (isLine(id)) id,
        ];
        if (lines.length == 1) routeId = lines.single;
      }
      if (routeId == null) {
        return AsyncData(
          CountProposals(observers: last?.observers, lineIds: lineIds),
        );
      }
      final rows = ref.watch(routeMeasurementsProvider(routeId));
      if (!rows.hasValue && !rows.hasError) return const AsyncLoading();
      return AsyncData(
        CountProposals(
          observers: last?.observers,
          route: live[routeId],
          measurements: routeRuleMeasurements(rows.value ?? const []),
          lineIds: lineIds,
        ),
      );
    });

/// A spotlight count's part of the Log work form (S07-8; CEN-3; design
/// 6.1, "The count's form"): the date, "Route", "Start counting" and
/// "Observers" first, then the counts table, the start and end times, the
/// weather and TPWD's two counting rules (both folded, S08-5), the entry's
/// notes and photos, and "More details". Saved
/// as a `census_surveys` row of method `spotlight`; the route is the
/// entry's one linked line (D61), saved as a link added and one removed.
///
/// Under the route, "Start counting" (S07-9 AC1; S08-5, C2) saves the
/// count with its start time and puts the tally in the form's place; it
/// shows while the form's date is today and its end time is empty, and
/// reads "Continue counting" on a saved count that has a start time. A
/// past count is entered by typing the table and tapping "Save". A new
/// count's form shows the banner of a count in progress (S07-9 AC12), as
/// advice.
class CountPart extends CensusPart {
  CountPart(CensusPartSetup setup)
    : propertyId = setup.propertyId,
      _saved = setup.survey,
      _host = setup.host,
      _proposals = setup.proposals,
      _table = CountsTableController(
        opened: setup.survey == null ? null : setup.totals,
      ) {
    final saved = setup.survey;
    _start.value = saved?.startMinute;
    _end.value = saved?.endMinute;
    _temperature.text = _whole(saved?.temperatureF);
    _wind.text = _whole(saved?.windMph);
    _windDirection.value = saved?.windDirection;
    _cloud.text = _whole(saved?.cloudCoverPct);
    _weatherNotes.text = saved?.weatherNotes ?? '';
    _table.addListener(notifyListeners);
  }

  final String propertyId;
  final CensusSurveyInfo? _saved;
  final CensusFormHost? _host;
  final Object? _proposals;
  final CountsTableController _table;

  final _start = ValueNotifier<int?>(null);
  final _end = ValueNotifier<int?>(null);
  final _temperature = TextEditingController();
  final _wind = TextEditingController();
  final _windDirection = ValueNotifier<String?>(null);
  final _cloud = TextEditingController();
  final _weatherNotes = TextEditingController();

  /// The run's miles on its date with its route as last chosen, for the
  /// proposed amount (S07-3 AC15); null with no route or no miles.
  double? _miles;

  static String _whole(int? value) => value == null ? '' : '$value';

  @override
  CensusKind get kind => CensusKind.count;

  @override
  Object get inputs => [
    _start,
    _end,
    _temperature,
    _wind,
    _windDirection,
    _cloud,
    _weatherNotes,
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
    final notes = _weatherNotes.text;
    return SurveyFields(
      method: opened?.method ?? CensusMethods.spotlight,
      // A count has no name or place of its own; a stored one stays
      // (D41).
      methodName: opened?.methodName,
      observedFrom: opened?.observedFrom,
      startMinute: _start.value,
      endMinute: _end.value,
      temperatureF: readWholeNumber(_temperature.text, signed: true),
      windMph: readWholeNumber(_wind.text),
      windDirection: _windDirection.value,
      cloudCoverPct: readWholeNumber(_cloud.text),
      weatherNotes: notes.trim().isEmpty ? null : notes,
    );
  }

  @override
  Map<CountKey, int> get openedCounts => _table.opened;

  @override
  Map<CountKey, int> countsNow() => _table.countsNow();

  @override
  double? get miles => _miles;

  /// S07-8 AC2: the last count's observers when "Observers" is empty, and
  /// its route when the form names no line and the route is on the map on
  /// the count's date (the line "Log work here" named is already there). A
  /// line the form already names, from "Location on map" on unplanned
  /// work, is the count's route, and the last count's doesn't join it
  /// (D07-5); points and areas don't count as one.
  @override
  void propose() {
    final host = _host;
    final proposals = _proposals;
    if (host == null || proposals is! CountProposals) return;
    final observers = proposals.observers;
    if (host.performedBy.text.trim().isEmpty && observers != null) {
      host.performedBy.text = observers;
    }
    final route = proposals.route;
    if (route == null) return;
    final history = featureHistory(route);
    final date = host.date;
    if (!host.featureIds.contains(route.id)) {
      if (host.featureIds.any(proposals.lineIds.contains)) return;
      if (history.onDate(date) == null) return;
      host.setFeatureIds({...host.featureIds, route.id});
    }
    _miles = runAcres(
      measurementInEffect(proposals.measurements, date),
      mappedLengthMeters: mappedLengthMetersOn(history, date),
    ).miles;
  }

  /// A route chosen in "Route": its miles, for "Counts as" when it is
  /// empty or still holds the form's proposal (S07-8 AC9; S07-23 AC1, AC3).
  void _routeChosen(double? miles) {
    _miles = miles;
    _host?.proposeAmount();
  }

  /// The count's date moved: the route's miles that day, which "Counts as"
  /// follows only while it still holds the form's proposal (S07-23 AC2).
  void _dateMoved(double? miles) {
    _miles = miles;
    _host?.proposeAmount(whenEmpty: false);
  }

  @override
  List<Widget> layout(BuildContext context, CensusFormSlots slots) => [
    // S07-9 AC12: another count in progress, so "Log work" doesn't quietly
    // start a second count for the night; advice, never a block.
    if (_saved == null) const CountBanner(padding: EdgeInsets.only(bottom: 16)),
    slots.date,
    if (_host case final host?)
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: RouteField(
          propertyId: propertyId,
          host: host,
          onChosen: _routeChosen,
          onDateMoved: _dateMoved,
        ),
      ),
    // S08-5 (C2): "Start counting" right under the route, before anything
    // to read.
    if (_host case final host?)
      ValueListenableBuilder<int?>(
        valueListenable: _end,
        builder: (context, end, _) => _StartCounting(
          host: host,
          shows: end == null && _sameDay(host.date, host.today),
          continues: _saved?.startMinute != null,
        ),
      ),
    slots.performedBy,
    Padding(padding: const EdgeInsets.only(bottom: 16), child: build(context)),
    slots.details,
    slots.notes,
    slots.photos,
    slots.moreDetails,
  ];

  /// The count's own fields: the counts table, the times, the weather
  /// and TPWD's counting rules, the last two folded (S08-5, C2, C5).
  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('census-part-count'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      CountsTable(propertyId: propertyId, controller: _table),
      const SizedBox(height: 16),
      CountTimes(start: _start, end: _end),
      const SizedBox(height: 8),
      WeatherFields(
        temperature: _temperature,
        wind: _wind,
        windDirection: _windDirection,
        cloudCover: _cloud,
        weatherNotes: _weatherNotes,
      ),
      // TPWD's two rules in one closed row (S08-5, C2), remembered on the
      // phone like the other folds.
      RememberedMoreDetails(
        form: countingRulesForm,
        label: CountTexts.countingRules,
        toggleKey: const ValueKey('count-rules-toggle'),
        fieldsKey: const ValueKey('count-rules'),
        children: [
          for (final advice in countingRulesAdvice)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: AdviceView(advice),
            ),
        ],
      ),
    ],
  );

  /// The counting rules' fold on the phone (`moreDetails.countRules`).
  static const countingRulesForm = 'countRules';

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void dispose() {
    for (final controller in [_temperature, _wind, _cloud, _weatherNotes]) {
      controller.dispose();
    }
    _start.dispose();
    _end.dispose();
    _windDirection.dispose();
    _table
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}

/// "Start counting", or "Continue counting" on a saved count with a start
/// time (S07-9 AC1): shown while [shows], enabled while the form can save.
class _StartCounting extends StatelessWidget {
  const _StartCounting({
    required this.host,
    required this.shows,
    required this.continues,
  });

  final CensusFormHost host;
  final bool shows;
  final bool continues;

  @override
  Widget build(BuildContext context) {
    if (!shows) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: FilledButton.icon(
        key: const ValueKey('count-start-counting'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        onPressed: host.canSave ? host.startCounting : null,
        icon: const Icon(Icons.play_arrow),
        label: Text(
          continues ? TallyTexts.continueCounting : TallyTexts.startCounting,
        ),
      ),
    );
  }
}
