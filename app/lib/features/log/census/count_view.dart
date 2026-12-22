import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_routes.dart';
import '../../../core/app/census_providers.dart';
import '../../../core/app/route_visibility.dart';
import '../../../core/data/repositories/map_feature_repository.dart';
import '../../../core/domain/census/census_advice.dart';
import '../../../core/domain/census/census_kinds.dart';
import '../../../core/domain/census/census_line.dart';
import '../../../core/domain/census/census_texts.dart';
import '../../../core/domain/census/count_runs.dart';
import '../../../core/domain/census/count_texts.dart';
import '../../../core/domain/census/route_rules.dart';
import '../../../core/domain/census/species_list.dart';
import '../../../core/domain/map/feature_details.dart';
import '../../../core/domain/map/geometry.dart' show GeometryKind;
import '../../../core/domain/map/map_feature.dart';
import '../../../core/widgets/advice_view.dart';
import '../../../core/widgets/entry_texts.dart';
import '../entry_providers.dart';
import 'herd_figures_view.dart';
import 'route_field.dart';
import 'season_view.dart';

/// A spotlight count's part of the Entry screen (S07-8 AC6, AC7; design
/// 6.1): its heading, its times ("10:40 PM to 12:50 AM (2 h 10 min)"), its
/// route ("North Loop · 7.70 miles", which opens the map on the count's
/// date) or "No route", its weather line and notes, its counts, and its
/// advice, with "Add visible acres" when it has one route without acres.
class CountView extends ConsumerWidget {
  const CountView({super.key, required this.entryId, required this.propertyId});

  final String entryId;
  final String propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heading = censusKindLabel(CensusKind.count);
    final entry = ref.watch(entryProvider(entryId));
    final census = ref.watch(entryCensusProvider(entryId));
    final linked = ref.watch(entryLinkedFeaturesProvider(entryId));
    final species = ref.watch(propertySpeciesListProvider(propertyId));
    if (entry.hasError || census.hasError || linked.hasError) {
      return _CountPart(
        heading: heading,
        children: [_line(context, EntryTexts.loadFailed)],
      );
    }
    final row = entry.value;
    final record = census.value;
    final features = linked.value;
    final survey = record?.survey;
    if (row == null || record == null || features == null || survey == null) {
      return _CountPart(heading: heading, children: const []);
    }
    final date = row.startDate;
    final kinds = {
      for (final feature in features) feature.id: feature.info.kind,
    };
    final lines = [
      for (final feature in features)
        if (feature.info.kind == GeometryKind.line) feature,
    ];
    final route = runRouteOf(linkedShapes(kinds.keys, kinds));
    final MapFeatureInfo? one = switch (route) {
      OneRoute() => lines.single.info,
      _ => null,
    };
    final rows = one == null
        ? null
        : ref.watch(routeMeasurementsProvider(one.id)).value;
    final acres = one == null || rows == null
        ? null
        : routeAcresOn(one, rows, date);
    final runs = ref.watch(spotlightRunsProvider(propertyId)).value;
    // Every count's route, read with the property's features' kinds.
    final property = ref.watch(propertyMapFeaturesProvider(propertyId)).value;
    final allKinds = {
      ...kinds,
      for (final feature in property ?? const <StoredMapFeature>[])
        feature.id: feature.info.kind,
    };
    final time = countTimeLine(survey.startMinute, survey.endMinute);
    final weather = countWeatherLine(
      temperatureF: survey.temperatureF,
      windMph: survey.windMph,
      windDirection: survey.windDirection,
      cloudCoverPct: survey.cloudCoverPct,
    );
    final notes = survey.weatherNotes;
    final advice = [
      ...countRouteAdvice(
        route: route,
        entryId: entryId,
        date: date,
        oneRoute: one,
        acres: acres,
        rows: rows,
        runs: runs == null || property == null
            ? null
            : [
                for (final run in runsOnRoutes(runs, allKinds))
                  if (run.entryId != entryId) run,
              ],
      ),
      ?countWindAdvice(survey.windMph),
      ?countCloudAdvice(survey.cloudCoverPct),
      ?countLengthAdvice(survey.startMinute, survey.endMinute),
    ];
    // S09-6 (E2): the visible acres it lacks, said once at the top with
    // "Add visible acres"; the herd figures show a dash.
    final acresAdvice = countAcresAdvice(
      route,
      visibleAcres: acres?.visibleAcres,
    );
    final addAcres =
        one != null &&
        offersAddVisibleAcres(
          route,
          routeDeleted: lines.single.deletedAt != null,
          acres: acres,
        );
    final rest = [
      for (final a in advice)
        if (a != acresAdvice) a,
    ];
    final list = species.value;
    final counts = list == null
        ? const <String>[]
        : surveyCountLines(record.totals, list.catalog, custom: list.rows);
    return _CountPart(
      heading: heading,
      children: [
        if (acresAdvice != null && advice.contains(acresAdvice))
          Padding(
            key: const ValueKey('count-view-acres'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AdviceView(acresAdvice),
                // S07-24: a deleted route offers no button.
                if (addAcres) AddVisibleAcresButton(featureId: one.id),
              ],
            ),
          ),
        if (time != null)
          _line(context, time, key: const ValueKey('count-view-time')),
        if (lines.isEmpty)
          _line(
            context,
            CountTexts.noRoute,
            key: const ValueKey('count-view-no-route'),
          )
        else
          for (final line in lines)
            _RouteLine(
              propertyId: propertyId,
              route: line,
              date: date,
              miles: line.info.id == one?.id
                  ? acres?.miles
                  : routeAcresOn(line.info, const [], date).miles,
            ),
        if (weather != null)
          _line(context, weather, key: const ValueKey('count-view-weather')),
        if (notes != null && notes.trim().isNotEmpty)
          _line(
            context,
            notes,
            key: const ValueKey('count-view-weather-notes'),
          ),
        const SizedBox(height: 8),
        if (species.hasError)
          _line(context, SpeciesTexts.loadFailed)
        else if (list != null)
          for (final (i, line)
              in (counts.isEmpty ? const [nothingCountedText] : counts).indexed)
            _line(context, line, key: ValueKey('entry-census-line-$i')),
        if (rest.isNotEmpty)
          Padding(
            key: const ValueKey('count-view-advice'),
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final a in rest) AdviceView(a)],
            ),
          ),
        // S07-12 AC1, AC2: the count's herd figures, then its season's.
        HerdFiguresView(entryId: entryId, propertyId: propertyId, date: date),
        SeasonView(entryId: entryId, propertyId: propertyId, date: date),
      ],
    );
  }
}

/// The part's frame: the heading, then its lines.
class _CountPart extends StatelessWidget {
  const _CountPart({required this.heading, required this.children});

  final String heading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('entry-census'),
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            heading,
            key: const ValueKey('entry-census-heading'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// A line of the part: [text] in the body's large style.
Text _line(BuildContext context, String text, {Key? key}) =>
    Text(text, key: key, style: Theme.of(context).textTheme.bodyLarge);

/// The count's route: "North Loop · 7.70 miles", which opens the Map tab
/// on the count's date with the route's sheet (`AppRoutes.mapFeature(on:)`,
/// design 6.5); a deleted route reads "North Loop (deleted)" and opens
/// nothing.
class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.propertyId,
    required this.route,
    required this.date,
    required this.miles,
  });

  final String propertyId;
  final StoredMapFeature route;
  final DateTime date;
  final double? miles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final deleted = route.deletedAt != null;
    final text = countRouteLine(
      featureNameWithState(route.info.name, deleted: deleted),
      miles,
    );
    return InkWell(
      key: ValueKey('count-view-route-${route.id}'),
      onTap: deleted
          ? null
          : () =>
                GoRouter.of(context)
                    .go(AppRoutes.mapFeature(propertyId, route.id, on: date)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(
              Icons.route_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(text, style: theme.textTheme.bodyLarge),
              ),
            ),
            if (!deleted) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
