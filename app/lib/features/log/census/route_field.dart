import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/app/route_visibility.dart';
import '../../../core/data/repositories/map_feature_repository.dart';
import '../../../core/domain/advice.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_records.dart'
    show RouteVisibilityInfo;
import '../../../core/domain/census/count_runs.dart';
import '../../../core/domain/census/count_texts.dart';
import '../../../core/domain/census/route_rules.dart';
import '../../../core/domain/map/feature_details.dart';
import '../../../core/domain/map/geometry.dart' show GeometryKind;
import '../../../core/domain/map/map_feature.dart';
import '../../../core/domain/map/map_views.dart' show featureHistory;
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/asked.dart';
import '../entry_providers.dart';
import '../map_location_picker.dart' show LocationOnMapTexts;
import 'census_part.dart';

/// Route [route]'s miles and visible acres on [date] (S07-3 rules 2 to 5)
/// from its measurements [rows]; none while they load.
RunAcres routeAcresOn(
  MapFeatureInfo route,
  List<RouteVisibilityInfo>? rows,
  DateTime date,
) {
  final history = featureHistory(route);
  final mapped = mappedLengthMetersOn(history, date);
  if (rows == null) return const RunAcres();
  return runAcres(
    measurementInEffect(routeRuleMeasurements(rows), date),
    mappedLengthMeters: mapped,
  );
}

/// The advice on a count's route (S07-8 AC6; design 6.6), in the order
/// shown: several routes; the acres it needs; two counts of the route on
/// the date; the route changed after its acres were measured. [acres] is
/// null while the one route's measurements load, and [rows] with them.
List<Advice> countRouteAdvice({
  required RunRoute route,
  required String? entryId,
  required DateTime date,
  MapFeatureInfo? oneRoute,
  RunAcres? acres,
  List<RouteVisibilityInfo>? rows,
  List<RunOnRoute>? runs,
}) => [
  ?severalRoutesAdvice(route),
  if (route is! OneRoute || acres != null)
    ?countAcresAdvice(route, visibleAcres: acres?.visibleAcres),
  if (oneRoute != null && runs != null)
    ?sameRouteSameDateAdvice(
      entryId: entryId,
      routeId: oneRoute.id,
      routeName: oneRoute.name,
      date: date,
      others: runs,
    ),
  if (oneRoute != null && rows != null)
    ?countRouteChangedAdvice(
      shapeChangedOn: routeShapeChangedOn(featureHistory(oneRoute)),
      measurements: routeRuleMeasurements(rows),
      runDate: date,
    ),
];

/// "Add visible acres" (S07-8 AC6): opens route [featureId]'s "Visible
/// acres" screen (S07-6), over the screen it is on.
class AddVisibleAcresButton extends StatelessWidget {
  const AddVisibleAcresButton({super.key, required this.featureId});

  final String featureId;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: const ValueKey('count-add-visible-acres'),
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: () =>
          context.push<Object?>(AppRoutes.routeVisibility(featureId)),
      child: const Text(CountTexts.addVisibleAcres),
    ),
  );
}

/// A count's "Route" (S07-8 AC3, AC6; D61): the entry's one linked line,
/// "North Loop · 7.70 miles · 420.00 visible acres" on the count's date,
/// "No route", or the names of several. Tapping it opens the picker;
/// choosing changes only the entry's lines, its points and areas staying
/// (D41). Under it, the route's advice, with "Add visible acres" when the
/// count has one route without acres.
class RouteField extends ConsumerStatefulWidget {
  const RouteField({
    super.key,
    required this.propertyId,
    required this.host,
    required this.onChosen,
    this.onDateMoved,
  });

  final String propertyId;
  final CensusFormHost host;

  /// A route was chosen: its miles on the count's date, or null.
  final ValueChanged<double?> onChosen;

  /// The count's date moved: the route's miles on the new date, or null
  /// with no route, several, or no miles that day (S07-23 AC2). Called
  /// after the frame, once the route's measurements are read.
  final ValueChanged<double?>? onDateMoved;

  @override
  ConsumerState<RouteField> createState() => _RouteFieldState();
}

class _RouteFieldState extends ConsumerState<RouteField>
    with SheetAsking<RouteField> {
  /// The date the route's miles were last read for; null before the
  /// first read.
  DateTime? _milesDate;

  /// Tells [RouteField.onDateMoved] the route's miles on [date] when the
  /// date has moved since they were last read: [ready] once the one
  /// route's measurements are read (or there is no single route).
  void _followDate(DateTime date, {required bool ready, double? miles}) {
    if (!ready) return;
    final last = _milesDate;
    _milesDate = date;
    if (last == null || last == date) return;
    final moved = widget.onDateMoved;
    if (moved == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) moved(miles);
    });
  }

  /// The property's features, deleted ones included, by id; null while
  /// they load.
  Map<String, StoredMapFeature>? _features() {
    final features = ref
        .watch(propertyMapFeaturesProvider(widget.propertyId))
        .value;
    if (features == null) return null;
    return {for (final feature in features) feature.id: feature};
  }

  static Map<String, GeometryKind> _kinds(
    Map<String, StoredMapFeature> features,
  ) => {for (final feature in features.values) feature.id: feature.info.kind};

  Future<void> _choose(Map<String, StoredMapFeature> features) async {
    final host = widget.host;
    final asked = ask();
    final choice = await showRoutePicker(
      context,
      propertyId: widget.propertyId,
      date: host.date,
      chosen: host.featureIds,
    );
    if (!asked.still || choice == null) return;
    host.setFeatureIds(
      withRoute(host.featureIds, choice.routeId, _kinds(features)),
    );
    widget.onChosen(choice.miles);
  }

  @override
  Widget build(BuildContext context) {
    final host = widget.host;
    final features = _features();
    final date = host.date;
    final kinds = features == null
        ? const <String, GeometryKind>{}
        : _kinds(features);
    final route = runRouteOf(linkedShapes(host.featureIds, kinds));
    final MapFeatureInfo? one = switch (route) {
      OneRoute(:final featureId) => features?[featureId]?.info,
      _ => null,
    };
    final rows = one == null
        ? null
        : ref.watch(routeMeasurementsProvider(one.id)).value;
    final acres = one == null || rows == null
        ? null
        : routeAcresOn(one, rows, date);
    final runs = ref.watch(spotlightRunsProvider(widget.propertyId)).value;
    _followDate(
      date,
      ready: features != null && (route is! OneRoute || acres != null),
      miles: acres?.miles,
    );
    final String text;
    switch (route) {
      case NoRoute():
        text = CountTexts.noRoute;
      case OneRoute(:final featureId):
        final feature = features?[featureId];
        final name = feature == null
            ? ''
            : featureNameWithState(
                feature.info.name,
                deleted: feature.deletedAt != null,
              );
        text = feature == null
            ? ''
            : routeChoiceText(name, acres ?? const RunAcres());
      case SeveralRoutes(:final featureIds):
        text = [
          for (final id in featureIds)
            if (features?[id] case final feature?)
              featureNameWithState(
                feature.info.name,
                deleted: feature.deletedAt != null,
              ),
        ].join(', ');
    }
    final advice = features == null
        ? const <Advice>[]
        : [
            ...countRouteAdvice(
              route: route,
              entryId: host.entryId,
              date: date,
              oneRoute: one,
              acres: acres,
              rows: rows,
              runs: runs == null ? null : runsOnRoutes(runs, kinds),
            ),
            // A line not on the map on the count's date (S05-7 AC3).
            ...entryFeaturesAdvice([
              for (final id in host.featureIds)
                if (features[id] case final feature?
                    when feature.info.kind == GeometryKind.line)
                  namedFeatureOf(feature),
            ], date: date),
          ];
    // S07-24: a deleted route keeps the advice and offers no button.
    final needsAcres =
        one != null &&
        offersAddVisibleAcres(
          route,
          routeDeleted: features?[one.id]?.deletedAt != null,
          acres: acres,
        );
    // S08-5 (C7): a route with no visible acres says so in one line right
    // under the field, its link opening "Visible acres", in the place of
    // the acres advice and a button lines lower.
    final shown = needsAcres
        ? [
            for (final a in advice)
              if (a.text != countAcresAdvice(route, visibleAcres: null)?.text)
                a,
          ]
        : advice;
    return Column(
      key: const ValueKey('count-route'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const ValueKey('count-route-field'),
          onTap: features == null ? null : () => _choose(features),
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: CountTexts.route,
              border: OutlineInputBorder(),
              suffixIcon: Icon(Icons.chevron_right),
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            child: Text(text, key: const ValueKey('count-route-text')),
          ),
        ),
        if (shown.isNotEmpty || needsAcres)
          Padding(
            key: const ValueKey('count-route-advice'),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (needsAcres) _NoAcresLine(featureId: one.id),
                for (final a in shown) AdviceView(a),
              ],
            ),
          ),
      ],
    );
  }
}

/// "No visible acres yet. Add them" (S08-5, C7): one line, "Add them"
/// opening route [featureId]'s "Visible acres" (S07-6) over the form.
class _NoAcresLine extends StatelessWidget {
  const _NoAcresLine({required this.featureId});

  final String featureId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      key: const ValueKey('count-no-acres'),
      children: [
        Icon(Icons.info_outline, size: 18, color: color),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            CountTexts.noVisibleAcresYet,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
        TextButton(
          key: const ValueKey('count-add-visible-acres'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () =>
              context.push<Object?>(AppRoutes.routeVisibility(featureId)),
          child: const Text(CountTexts.addThem),
        ),
      ],
    );
  }
}

/// What the route picker gives back: the line chosen, or none ("No
/// route"), with its miles on the count's date.
typedef RouteChoice = ({String? routeId, double? miles});

/// Opens the route picker for a count of property [propertyId] on [date]
/// (S07-8 AC3), the entry's [chosen] features marked. Returns the choice,
/// or null when it was closed without one.
Future<RouteChoice?> showRoutePicker(
  BuildContext context, {
  required String propertyId,
  required DateTime date,
  required Set<String> chosen,
}) => showModalBottomSheet<RouteChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      RoutePickerSheet(propertyId: propertyId, date: date, chosen: chosen),
);

/// The lines a count on [date] can take as its route (S07-8 AC3): the live
/// lines of [features] on the map that day, spotlight routes first, each
/// group by name.
List<MapFeatureInfo> routeChoices(
  Iterable<StoredMapFeature> features,
  DateTime date,
) {
  final lines = [
    for (final feature in features)
      if (feature.deletedAt == null &&
          feature.info.kind == GeometryKind.line &&
          featureHistory(feature.info).onDate(date) != null)
        feature.info,
  ];
  int rank(MapFeatureInfo line) =>
      line.type == MapFeatureType.spotlightRoute ? 0 : 1;
  return lines..sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    if (byRank != 0) return byRank;
    final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });
}

/// The route picker (S07-8 AC3): "No route", then the property's lines on
/// the count's date, spotlight routes first, each "North Loop · 7.70 miles
/// · 420.00 visible acres" (or "· No visible acres").
class RoutePickerSheet extends ConsumerWidget {
  const RoutePickerSheet({
    super.key,
    required this.propertyId,
    required this.date,
    required this.chosen,
  });

  final String propertyId;
  final DateTime date;
  final Set<String> chosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final features = ref.watch(propertyMapFeaturesProvider(propertyId));
    final lines = features.hasValue
        ? routeChoices(features.requireValue, date)
        : const <MapFeatureInfo>[];
    final noneChosen = !(features.value ?? const <StoredMapFeature>[]).any(
      (feature) =>
          feature.info.kind == GeometryKind.line && chosen.contains(feature.id),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          key: const ValueKey('count-route-picker'),
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                CountTexts.chooseRoute,
                style: theme.textTheme.titleLarge,
              ),
            ),
            ListTile(
              key: const ValueKey('route-choice-none'),
              minTileHeight: 56,
              title: const Text(CountTexts.noRoute),
              trailing: noneChosen ? const Icon(Icons.check) : null,
              onTap: () =>
                  Navigator.of(context)
                      .pop<RouteChoice>((routeId: null, miles: null)),
            ),
            if (features.hasError)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(LocationOnMapTexts.loadFailed),
              )
            else if (!features.hasValue)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
            for (final line in lines)
              _RouteRow(
                line: line,
                date: date,
                chosen: chosen.contains(line.id),
              ),
          ],
        ),
      ),
    );
  }
}

/// One line of the picker, with its miles and visible acres on the date.
class _RouteRow extends ConsumerWidget {
  const _RouteRow({
    required this.line,
    required this.date,
    required this.chosen,
  });

  final MapFeatureInfo line;
  final DateTime date;
  final bool chosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(routeMeasurementsProvider(line.id)).value;
    final acres = routeAcresOn(line, rows, date);
    return ListTile(
      key: ValueKey('route-choice-${line.id}'),
      minTileHeight: 56,
      title: Text(rows == null ? line.name : routeChoiceText(line.name, acres)),
      trailing: chosen ? const Icon(Icons.check) : null,
      onTap: () =>
          Navigator.of(context)
              .pop<RouteChoice>((routeId: line.id, miles: acres.miles)),
    );
  }
}
