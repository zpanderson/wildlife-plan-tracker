import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/mappers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/stamped_repository.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_list.dart';
import '../../core/domain/plan_rules.dart';
import '../properties/current_property.dart';

/// Today's local calendar date, as a date-only UTC value, from [clock]
/// (which returns UTC).
DateTime localToday(Clock clock) => dateOnly(clock().toLocal());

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
      final byVersion = <String, List<PlannedPracticeInfo>>{};
      for (final practice in practices.requireValue) {
        byVersion
            .putIfAbsent(practice.planVersionId, () => [])
            .add(practice.toInfo());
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
class SelectedYear extends Notifier<int> {
  @override
  int build() => localToday(ref.watch(clockProvider)).year;

  void select(int year) => state = year;
}

final selectedYearProvider = NotifierProvider<SelectedYear, int>(
  SelectedYear.new,
);

/// The years the year button offers for the current property, newest
/// first (`selectableYears`, from the earliest plan start year); null while
/// its plans load.
final selectableYearsProvider = Provider.autoDispose<List<int>?>((ref) {
  final today = localToday(ref.watch(clockProvider));
  final propertyId = ref.watch(currentPropertyIdProvider);
  if (propertyId == null) return selectableYears(null, today);
  final plans = ref.watch(propertyPlansProvider(propertyId));
  if (!plans.hasValue) return null;
  return selectableYears(plans.requireValue.oldestStartYear, today);
});

/// The year Home and Entries show: the selected year, or the current year
/// when the current property's selector doesn't offer it (after switching
/// to a property with a later plan).
final shownYearProvider = Provider.autoDispose<int>((ref) {
  final selected = ref.watch(selectedYearProvider);
  final years = ref.watch(selectableYearsProvider);
  if (years == null || years.contains(selected)) return selected;
  return years.first;
});

/// Home's dashboard for a property and year (S01-10): the year's plan,
/// entries and done marks, through the S01-4 and S01-5 rules.
final yearDashboardProvider = Provider.autoDispose
    .family<AsyncValue<YearDashboard>, PropertyYear>((ref, key) {
      final plans = ref.watch(propertyPlansProvider(key.propertyId));
      final entries = ref.watch(entriesForYearProvider(key));
      final completions = ref.watch(completionsForYearProvider(key));
      final pending = _pending([plans, entries, completions]);
      if (pending != null) return pending;
      final today = localToday(ref.read(clockProvider));
      return AsyncData(
        buildYearDashboard(
          year: key.year,
          today: today,
          plan: plans.requireValue.forYear(key.year, today),
          entries: [for (final e in entries.requireValue) e.toInfo()],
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
      final pending = _pending([plans]);
      if (pending != null) return pending;
      final today = localToday(ref.read(clockProvider));
      final all = plans.requireValue;
      return AsyncData((plans: all, plan: all.forYear(key.year, today)));
    });

/// The Entries tab's rows for a property and year (S01-11 AC12), in the
/// repository's order: newest start date first, then newest `createdAt`.
final entryRowsProvider = Provider.autoDispose
    .family<AsyncValue<List<EntryRow>>, PropertyYear>((ref, key) {
      final yearPlan = ref.watch(yearPlanProvider(key));
      final entries = ref.watch(entriesForYearProvider(key));
      final pending = _pending([yearPlan, entries]);
      if (pending != null) return pending;
      final (:plans, :plan) = yearPlan.requireValue;
      final today = localToday(ref.read(clockProvider));
      return AsyncData(
        entryRows(
          year: key.year,
          plan: plan,
          plans: plans,
          entries: [for (final e in entries.requireValue) e.toInfo()],
          retired: plans.retiredIn(key.year, today),
        ),
      );
    });
