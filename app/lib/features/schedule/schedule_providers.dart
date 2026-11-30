import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/providers.dart';
import '../../core/domain/agenda.dart';
import '../../core/domain/schedule.dart';
import '../plan/year_providers.dart';

/// A property and a month: the key of [agendaMonthProvider].
typedef PropertyMonth = ({String propertyId, int year, int month});

/// One month of a property's Agenda (S02-18 AC1): its year's dashboard
/// (the version from `versionForYear`, that year's statuses) through
/// [agendaMonthOf].
final agendaMonthProvider = Provider.autoDispose
    .family<AsyncValue<AgendaMonth>, PropertyMonth>((ref, key) {
      final dashboard = ref.watch(
        yearDashboardProvider((propertyId: key.propertyId, year: key.year)),
      );
      return dashboard.whenData((data) => agendaMonthOf(data, key.month));
    });

/// A property's overdue practices today (S02-18 AC4), from the dashboard of
/// today's year and the property's saved plans (S02-23 AC9).
final overduePracticesProvider = Provider.autoDispose
    .family<AsyncValue<List<OverduePractice>>, String>((ref, propertyId) {
      final today = localToday(ref.watch(clockProvider));
      final dashboard = ref.watch(
        yearDashboardProvider((propertyId: propertyId, year: today.year)),
      );
      final plans = ref.watch(propertyPlansProvider(propertyId));
      if (plans.hasError) {
        return AsyncError(plans.error!, plans.stackTrace ?? StackTrace.empty);
      }
      if (!plans.hasValue) return const AsyncLoading();
      return dashboard.whenData(
        (data) => overduePracticesOf(data, today, plans: plans.requireValue),
      );
    });
