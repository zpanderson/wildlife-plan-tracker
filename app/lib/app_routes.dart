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
}
