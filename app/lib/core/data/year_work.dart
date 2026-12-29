import '../catalog/catalog.dart';
import '../domain/dashboard.dart';
import '../domain/map/counted_once.dart';
import '../domain/map/plan_amount.dart';
import 'database.dart';
import 'mappers.dart';
import 'repositories/map_feature_repository.dart';

/// A property's entries of one year with the places of those whose amount is
/// their places (S13-1, D91), read together so that the two always match.
///
/// [places] is by entry id: the features the entry names, deleted ones
/// included. An entry with a typed amount isn't in it.
typedef YearWork = ({
  List<LogEntry> entries,
  Map<String, List<StoredMapFeature>> places,
});

/// What `countedOnce` reads of [work]. [plans] say what each entry's
/// practice is in [catalog], which says what it picks; without a catalog the
/// places are told apart but not measured. [chosen] and [today] are
/// [pickedPlacesOf]'s.
Map<String, PickedPlaces> pickedPlacesIn(
  YearWork work, {
  required PropertyPlans plans,
  required Catalog? catalog,
  required PropertyPlaces? chosen,
  required DateTime today,
}) => pickedPlacesOf(
  entries: [for (final entry in work.entries) entry.toInfo()],
  places: {
    for (final MapEntry(key: id, value: features) in work.places.entries)
      id: [
        for (final feature in features)
          (info: feature.info, deleted: feature.deletedAt != null),
      ],
  },
  plans: plans,
  picksOf: (key, unit) => catalog == null
      ? null
      : placesFor(key == null ? null : catalog.byKey(key), unit),
  chosen: chosen,
  today: today,
);

/// [work]'s entries as they count toward [year] (`countedOnce`).
CountedYear countedWork(
  YearWork work, {
  required int year,
  required PropertyPlans plans,
  required Catalog? catalog,
  required PropertyPlaces? chosen,
  required DateTime today,
}) => countedOnce(
  [for (final entry in work.entries) entry.toInfo()],
  pickedPlacesIn(
    work,
    plans: plans,
    catalog: catalog,
    chosen: chosen,
    today: today,
  ),
  year: year,
);
