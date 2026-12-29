import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog_provider.dart';
import '../data/mappers.dart';
import '../data/watch_providers.dart';
import '../data/year_work.dart';
import '../domain/dashboard.dart';
import '../domain/entry_list.dart';
import '../domain/map/counted_once.dart';
import '../domain/plan_rules.dart';
import 'census_providers.dart';
import 'current_property.dart';
import 'today.dart';

/// The first error in [values], else a loading value while any of them has
/// no value yet; null when all have values.
AsyncValue<Never>? _pending(List<AsyncValue<Object?>> values) {
  for (final value in values) {
    if (value case AsyncError(:final error, :final stackTrace)) {
      return AsyncError(error, stackTrace);
    }
  }
  if (values.any((value) => !value.hasValue)) return const AsyncLoading();
  return null;
}

/// The saved plan versions and their practices of the property with this
/// id.
final propertyPlansProvider = Provider.autoDispose
    .family<AsyncValue<PropertyPlans>, String>((ref, propertyId) {
      final versions = ref.watch(planVersionsProvider(propertyId));
      final practices = ref.watch(savedPracticesProvider(propertyId));
      final pending = _pending([versions, practices]);
      if (pending != null) return pending;
      // What each practice counts (S08-9): its catalog word, once the
      // catalog has loaded; until then, or if it fails, "done".
      final catalog = ref.watch(catalogProvider).value;
      final byVersion = <String, List<PlannedPracticeInfo>>{};
      for (final practice in practices.requireValue) {
        byVersion
            .putIfAbsent(practice.planVersionId, () => [])
            .add(
              practice.toInfo(
                countWord: catalog?.countWordOf(practice.catalogKey),
              ),
            );
      }
      return AsyncData(
        PropertyPlans(
          versions: [for (final v in versions.requireValue) v.toInfo()],
          practicesByVersion: byVersion,
        ),
      );
    });

/// Whether the property with this id has an active plan; false while
/// loading.
final hasActivePlanProvider = Provider.autoDispose.family<bool, String>(
  (ref, propertyId) =>
      ref
          .watch(planVersionsProvider(propertyId))
          .value
          ?.any((v) => v.status == PlanVersionStatus.active) ??
      false,
);

/// The year the user picked with the year button (LOG-8). Shared by Home
/// and Entries; kept in memory only, so it is the current year again after
/// a restart (S01-10 AC1).
///
/// While it is the current year, it follows [todayProvider] into the new
/// year at New Year; a past year the user picked stays picked (S03-24 AC2).
class SelectedYear extends Notifier<int> {
  @override
  int build() {
    ref.listen(todayProvider, (previous, next) {
      if (previous != null && state == previous.year) state = next.year;
    });
    return ref.read(todayProvider).year;
  }

  void select(int year) => state = year;
}

final selectedYearProvider = NotifierProvider<SelectedYear, int>(
  SelectedYear.new,
);

/// The years the year button offers for the current property, newest
/// first (`selectableYears`, from the earliest plan start year); null while
/// its plans load.
final selectableYearsProvider = Provider.autoDispose<List<int>?>((ref) {
  final propertyId = ref.watch(currentPropertyIdProvider);
  if (propertyId == null) {
    return selectableYears(null, ref.watch(todayProvider));
  }
  return ref.watch(propertyYearsProvider(propertyId));
});

/// The years the year selector offers for the property with this id,
/// newest first (`selectableYears`), whichever property is current: the
/// report screen's year choice (S06-7 AC1). Null while its plans load.
final propertyYearsProvider = Provider.autoDispose.family<List<int>?, String>((
  ref,
  propertyId,
) {
  final today = ref.watch(todayProvider);
  final plans = ref.watch(propertyPlansProvider(propertyId));
  if (!plans.hasValue) return null;
  return selectableYears(plans.requireValue.oldestStartYear, today);
});

/// The year [years] offers for [wanted]: [wanted] when they offer it, else
/// the latest they do (S06-7 AC1; the shown year's rule).
int offeredYear(List<int> years, int wanted) =>
    years.contains(wanted) ? wanted : years.first;

/// The year the selector's choice gives for the property with this id
/// (S06-7 AC1, Property details' "2026 annual report"): the selected year
/// when the property's years offer it, else the latest they do. Null while
/// its plans load.
final propertyShownYearProvider = Provider.autoDispose.family<int?, String>((
  ref,
  propertyId,
) {
  final years = ref.watch(propertyYearsProvider(propertyId));
  if (years == null) return null;
  return offeredYear(years, ref.watch(selectedYearProvider));
});

/// The year Home and Entries show: the selected year, or the current year
/// when the current property's selector doesn't offer it (after switching
/// to a property with a later plan).
final shownYearProvider = Provider.autoDispose<int>((ref) {
  final selected = ref.watch(selectedYearProvider);
  final years = ref.watch(selectableYearsProvider);
  if (years == null) return selected;
  return offeredYear(years, selected);
});

/// A property's entries of a year as they count toward it, each place once
/// for a practice (S13-1, D91). It waits for the catalog, which says what a
/// practice picks, and for the places chosen for each (S16-1), only when an
/// entry's amount is its places.
final countedYearProvider = Provider.autoDispose
    .family<AsyncValue<CountedYear>, PropertyYear>((ref, key) {
      final plans = ref.watch(propertyPlansProvider(key.propertyId));
      final work = ref.watch(yearWorkProvider(key));
      final pending = _pending([plans, work]);
      if (pending != null) return pending;
      final hasPlaces = work.requireValue.places.isNotEmpty;
      final catalog = hasPlaces ? ref.watch(catalogProvider) : null;
      if (catalog != null && !catalog.hasValue && !catalog.hasError) {
        return const AsyncLoading();
      }
      if (hasPlaces) {
        for (final read in [
          ref.watch(placeUsesProvider(key.propertyId)),
          ref.watch(livePlacesProvider(key.propertyId)),
        ]) {
          if (!read.hasValue && !read.hasError) return const AsyncLoading();
        }
      }
      return AsyncData(
        countedWork(
          work.requireValue,
          year: key.year,
          plans: plans.requireValue,
          catalog: catalog?.value,
          chosen: hasPlaces
              ? ref.watch(propertyPlacesProvider(key.propertyId))
              : null,
          today: ref.watch(todayProvider),
        ),
      );
    });

/// Home's dashboard for a property and year (S01-10): the year's plan,
/// entries and done marks, through the S01-4 and S01-5 rules.
final yearDashboardProvider = Provider.autoDispose
    .family<AsyncValue<YearDashboard>, PropertyYear>((ref, key) {
      final plans = ref.watch(propertyPlansProvider(key.propertyId));
      final counted = ref.watch(countedYearProvider(key));
      final completions = ref.watch(completionsForYearProvider(key));
      final today = ref.watch(todayProvider);
      final pending = _pending([plans, counted, completions]);
      if (pending != null) return pending;
      return AsyncData(
        buildYearDashboard(
          year: key.year,
          today: today,
          plan: plans.requireValue.forYear(key.year, today),
          entries: counted.requireValue.entries,
          completions: [for (final c in completions.requireValue) c.toInfo()],
          savedPractice: plans.requireValue.latestPractice,
          retired: plans.requireValue.retiredIn(key.year, today),
        ),
      );
    });

/// A property's saved plans and the plan that counts for one year (null
/// when none is in effect).
typedef YearPlanView = ({PropertyPlans plans, YearPlan? plan});

/// The year's plan of a property, with all its saved plans, for the
/// picker, the entry form and the entry list.
final yearPlanProvider = Provider.autoDispose
    .family<AsyncValue<YearPlanView>, PropertyYear>((ref, key) {
      final plans = ref.watch(propertyPlansProvider(key.propertyId));
      final today = ref.watch(todayProvider);
      final pending = _pending([plans]);
      if (pending != null) return pending;
      final all = plans.requireValue;
      return AsyncData((plans: all, plan: all.forYear(key.year, today)));
    });

/// The Entries tab's rows for a property and year (S01-11 AC12), in the
/// repository's order: newest start date first, then newest `createdAt`.
final entryRowsProvider = Provider.autoDispose
    .family<AsyncValue<List<EntryRow>>, PropertyYear>((ref, key) {
      final yearPlan = ref.watch(yearPlanProvider(key));
      final work = ref.watch(yearWorkProvider(key));
      final today = ref.watch(todayProvider);
      final pending = _pending([yearPlan, work]);
      if (pending != null) return pending;
      final (:plans, :plan) = yearPlan.requireValue;
      final infos = [for (final e in work.requireValue.entries) e.toInfo()];
      // S07-7 AC10: the census entries' lines, in one query for the list.
      final lines = watchCensusLines(ref, key.propertyId, infos);
      if (!lines.hasValue) return const AsyncLoading();
      final kinds = watchCensusKinds(ref, key.propertyId, infos);
      return AsyncData(
        entryRows(
          year: key.year,
          plan: plan,
          plans: plans,
          entries: infos,
          localTime: (utc) => utc.toLocal(),
          retired: plans.retiredIn(key.year, today),
          censusLines: lines.requireValue,
          censusKinds: kinds,
        ),
      );
    });
