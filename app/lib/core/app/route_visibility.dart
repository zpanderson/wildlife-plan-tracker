import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/census_mappers.dart';
import '../data/providers.dart';
import '../data/repositories/map_feature_repository.dart';
import '../data/watch_providers.dart' show noRetry;
import '../domain/census/census_records.dart' show RouteVisibilityInfo;
import '../domain/census/route_rules.dart';

/// Route [featureId]'s live measurements, oldest first, as they change
/// (S07-6; D61): the feature sheet's line, the "Visible acres" screen and,
/// later, the count's route picker (S07-8) read them here. The rules read
/// each with `toMeasurement` ([routeRuleMeasurements]).
final routeMeasurementsProvider = StreamProvider.autoDispose
    .family<List<RouteVisibilityInfo>, String>(
      (ref, featureId) => ref
          .watch(routeVisibilityRepositoryProvider)
          .watchMeasurementsFor(featureId),
      retry: noRetry,
    );

/// [rows] as the route rules read them (rule 3).
List<VisibilityMeasurement> routeRuleMeasurements(
  Iterable<RouteVisibilityInfo> rows,
) => [for (final row in rows) row.toMeasurement()];

/// Feature [featureId], deleted or not, with its placements, as it changes
/// (S07-6): the "Visible acres" screen and its editor follow the route,
/// and say so once it is deleted.
final routeFeatureProvider = StreamProvider.autoDispose
    .family<StoredMapFeature?, String>(
      (ref, featureId) =>
          ref.watch(mapFeatureRepositoryProvider).watchFeature(featureId),
      retry: noRetry,
    );
