import 'core/domain/activity.dart';
import 'core/domain/agenda.dart';

/// Router locations. Screens outside the shell (forms, the import wizard)
/// are opened with `context.push` so the tab underneath keeps its stack.
abstract final class AppRoutes {
  /// The three shell tabs.
  static const home = '/home';
  static const entries = '/entries';
  static const properties = '/properties';

  /// The "Add property" form (S01-7).
  static const newProperty = '/properties/new';

  /// The "Edit property" form (S01-7).
  static String editProperty(String propertyId) =>
      '/properties/$propertyId/edit';

  /// The guided plan import (S01-8, S01-9).
  static String importPlan(String propertyId) =>
      '/properties/$propertyId/import';

  /// The catalog practices of [activity], to add to the import draft.
  static String importCatalog(String propertyId, Activity activity) => Uri(
    path: '${importPlan(propertyId)}/catalog',
    queryParameters: {'activity': activity.name},
  ).toString();

  /// The practice editor for a new practice under [activity], prefilled
  /// from the catalog entry [catalogKey] when given.
  static String newPractice(
    String propertyId,
    Activity activity, {
    String? catalogKey,
  }) => Uri(
    path: '${importPlan(propertyId)}/practices/new',
    queryParameters: {'activity': activity.name, 'catalogKey': ?catalogKey},
  ).toString();

  /// The practice editor for the draft practice [practiceId].
  static String editPractice(String propertyId, String practiceId) =>
      '${importPlan(propertyId)}/practices/$practiceId';

  /// "Pick a practice", the first step of "Log work" (S01-11).
  static const logPick = '/log/pick';

  /// The activities to log unplanned work under (S01-11 AC11).
  static const logUnplanned = '/log/unplanned';

  /// The "Log work" form for the planned practice [practiceKey]. With
  /// [dateToday], the form is for today's year and its date is today,
  /// whatever year Home shows (S02-18 AC3, Q13).
  static String logPractice(String practiceKey, {bool dateToday = false}) =>
      Uri(
        path: '/log/new',
        queryParameters: {
          'practiceKey': practiceKey,
          if (dateToday) 'date': logDateToday,
        },
      ).toString();

  /// The `date` query parameter of [logPractice] with `dateToday`.
  static const logDateToday = 'today';

  /// The Entry screen (S02-14) for the entry [entryId].
  static String entry(String entryId) => '/log/$entryId';

  /// The Agenda (S02-18): the current property's current month and the
  /// next.
  static const schedule = '/schedule';

  /// The Agenda for [propertyId], from [month] (S02-18 AC6; the monthly
  /// notification's route, S03-3).
  static String agenda(String propertyId, CalendarMonth month) => Uri(
    path: schedule,
    queryParameters: {
      'propertyId': propertyId,
      'month': agendaMonthParam(month),
    },
  ).toString();

  /// The "Log work" form for unplanned work under [activity].
  static String logUnplannedWork(Activity activity) => Uri(
    path: '/log/new',
    queryParameters: {'activity': activity.name},
  ).toString();
}
