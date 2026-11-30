import 'core/domain/activity.dart';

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

  /// The "Log work" form for the planned practice [practiceKey].
  static String logPractice(String practiceKey) => Uri(
    path: '/log/new',
    queryParameters: {'practiceKey': practiceKey},
  ).toString();

  /// The Entry screen of the log entry [entryId] (S02-14).
  static String entry(String entryId) => '/log/$entryId';

  /// The "Edit entry" form of the log entry [entryId] (S02-14).
  static String editEntry(String entryId) => '/log/$entryId/edit';

  /// The "Log work" form for unplanned work under [activity].
  static String logUnplannedWork(Activity activity) => Uri(
    path: '/log/new',
    queryParameters: {'activity': activity.name},
  ).toString();
}
