import '../domain/activity.dart';
import '../domain/agenda.dart';
import '../domain/map/drawing.dart' show DrawingTarget;
import '../domain/map/map_feature.dart' show MapFeatureType;
import '../domain/map/map_symbol.dart';
import '../domain/map/placements.dart' show workDateText;
import '../domain/practice_unit.dart';
import 'import_steps.dart';

/// Router locations. Screens outside the shell (forms, the import wizard)
/// are opened with `context.push` so the tab underneath keeps its stack.
abstract final class AppRoutes {
  /// The four shell tabs (S03-8 AC1).
  static const home = '/home';
  static const entries = '/entries';
  static const map = '/map';
  static const properties = '/properties';

  /// The Map tab for [propertyId], which becomes the current property
  /// (S03-8, F10).
  static String mapOf(String propertyId) =>
      Uri(path: map, queryParameters: {'propertyId': propertyId}).toString();

  /// The query parameter naming a map feature: the Map tab's feature to
  /// center on with its sheet open, or the one the log form preselects
  /// under "Location on map" (S03-10).
  static const featureIdParam = 'featureId';
  static const mapFeatureIdParam = 'mapFeatureId';

  /// The query parameter of [mapFeature]'s date, `YYYY-MM-DD` (S05-12
  /// AC1).
  static const mapDateParam = 'date';

  /// The Map tab for [propertyId], centered on feature [featureId] with its
  /// sheet open (S03-10 AC9). Opening it makes the property current first
  /// (F10).
  ///
  /// With [on], an entry's date (S05-12 AC1): the feature opens where it
  /// stood that day, as design 6.1's "What an entry's link opens" says
  /// (`featureLinkOpens`). Only its calendar date is kept; a date the Map
  /// tab can't read, or one in the future, reads as none
  /// (`readMapLinkDate`).
  static String mapFeature(
    String propertyId,
    String featureId, {
    DateTime? on,
  }) => Uri(
    path: map,
    queryParameters: {
      'propertyId': propertyId,
      featureIdParam: featureId,
      if (on != null) mapDateParam: workDateText(on),
    },
  ).toString();

  /// The feature form for the stored feature [featureId] (S03-10 AC4).
  /// With [year], the past year in view: the form says what isn't kept by
  /// year (S05-11 AC7).
  static String editMapFeature(String featureId, {int? year}) {
    final path = '/map-features/$featureId/edit';
    if (year == null) return path;
    return Uri(
      path: path,
      queryParameters: {formYearParam: '$year'},
    ).toString();
  }

  /// The feature form routes' query parameter for the past year in view
  /// (S05-11 AC6, AC7), read by `readFormYear`.
  static const formYearParam = 'year';

  /// The feature form for a new feature of [propertyId] (S03-9 AC5),
  /// outside the shell. [geometry] is the shape as GeoJSON text (D15);
  /// [accuracyMeters] is a GPS point's accuracy. Opening it makes the
  /// property current first (F10). With [year], the past year in view: the
  /// form asks when the feature was there, and Save adds it to that year's
  /// map (S05-11 AC1, AC6). With [type] (a type's stored name) and [name],
  /// it opens with them filled in (S12-3).
  static String newMapFeature(
    String propertyId, {
    required String geometry,
    double? accuracyMeters,
    String? type,
    String? name,
    int? year,
  }) => Uri(
    path: newMapFeaturePath,
    queryParameters: {
      'propertyId': propertyId,
      'geometry': geometry,
      'accuracy': ?accuracyMeters?.toString(),
      'type': ?type,
      'name': ?name,
      formYearParam: ?year?.toString(),
    },
  ).toString();

  /// The map of [propertyId] under a cross, for placing a new point of
  /// [type] by hand (S12-3): "Place point" opens [newMapFeature] there. It
  /// gives back what that form does.
  static String placeNewPoint(
    String propertyId, {
    required String type,
    required String name,
  }) => Uri(
    path: placeNewPointPath,
    queryParameters: {'propertyId': propertyId, 'type': type, 'name': name},
  ).toString();

  /// The path of [placeNewPoint].
  static const placeNewPointPath = '/map-features/place';

  /// Drawing an area, a line or the boundary of [propertyId] outside the
  /// Map tab (S15-1; D106). A place opens [newMapFeature] at Finish, with
  /// [type] and [name] filled in, and gives back what that form does; [type]
  /// must be of [target]'s kind. The boundary is saved here and gives back a
  /// `BoundarySaved`.
  static String drawOnMap(
    String propertyId,
    DrawingTarget target, {
    MapFeatureType? type,
    String? name,
  }) => Uri(
    path: drawOnMapPath,
    queryParameters: {
      'propertyId': propertyId,
      'draw': target.name,
      'type': ?type?.name,
      'name': ?name,
    },
  ).toString();

  /// "Choose places" (S15-6): the places of [propertyId] for one practice,
  /// with [chosen] ticked. [practice] is the practice's words in the plan;
  /// its [catalogKey] gives its types and what it counts, and is null for
  /// one in the plan's own words. [planWords] are where the plan says it is
  /// done, a new place's first name. It writes nothing: "Done" gives back the
  /// ticked ids as a `Set<String>`, and leaving gives back null.
  static String choosePlaces(
    String propertyId, {
    required String practice,
    String? catalogKey,
    PracticeUnit? unit,
    double? target,
    String? planWords,
    Iterable<String> chosen = const [],
  }) => Uri(
    path: choosePlacesPath,
    queryParameters: {
      'propertyId': propertyId,
      'practice': practice,
      'catalogKey': ?catalogKey,
      'unit': ?unit?.name,
      'target': ?target?.toString(),
      'planWords': ?planWords,
      if (chosen.isNotEmpty) 'chosen': chosen.join(','),
    },
  ).toString();

  /// The path of [choosePlaces].
  static const choosePlacesPath = '/map-features/choose';

  /// The path of [drawOnMap].
  static const drawOnMapPath = '/map-features/draw';

  /// The path of [newMapFeature].
  static const newMapFeaturePath = '/map-features/new';

  /// The photo viewer at feature [featureId]'s saved photo [photoId]
  /// (S03-17 AC3), outside the shell.
  static String featurePhoto(String featureId, String photoId) =>
      '/map-features/$featureId/photos/$photoId';

  /// "Visible acres" of route [featureId] (S07-6 AC2; design 6.1): its
  /// measurements by date, newest first. The feature sheet opens it, and
  /// the count's form reaches it here (S07-8; D10).
  static String routeVisibility(String featureId) =>
      '/map-features/$featureId/visible-acres';

  /// "Add a measurement" of route [featureId] (S07-6 AC3).
  static String newRouteMeasurement(String featureId) =>
      '${routeVisibility(featureId)}/new';

  /// "Edit measurement" of route [featureId]'s measurement [measurementId]
  /// (S07-6 AC4).
  static String editRouteMeasurement(String featureId, String measurementId) =>
      '${routeVisibility(featureId)}/$measurementId';

  /// The photo viewer at entry [entryId]'s saved photo [photoId] (S03-16
  /// AC6), outside the shell.
  static String entryPhoto(String entryId, String photoId) =>
      '/log/$entryId/photos/$photoId';

  /// The photo viewer over a form's photos, passed as the route's `extra`
  /// (a `FormPhotoList`), at photo [photoId] (S03-16 AC6, AC9).
  static String formPhoto(String photoId) => Uri(
    path: formPhotoPath,
    queryParameters: {'photoId': photoId},
  ).toString();

  /// The path of [formPhoto].
  static const formPhotoPath = '/photo-viewer';

  /// "Backup and restore" (S03-26), outside the shell; it works with no
  /// property.
  static const backup = '/settings/backup';

  /// "About" (S03-20), outside the shell; it works with no property.
  static const about = '/about';

  /// The address lookup check (S04-1 AC9, Q171): debug builds only
  /// (`debugChecksProvider`), reached from About.
  static const addressLookupCheck = '/debug/address-lookup';

  /// "Reminders" (S03-4), outside the shell; the settings are this phone's,
  /// for every property.
  static const reminders = '/settings/reminders';

  /// "Repeating chores" of [propertyId] (S03-4 AC6).
  static String chores(String propertyId) => '/properties/$propertyId/chores';

  /// The chore editor for a new chore of [propertyId] (S03-4 AC7).
  static String newChore(String propertyId) => '${chores(propertyId)}/new';

  /// The chore editor for the chore [choreId] of [propertyId] (S03-4 AC9).
  static String editChore(String propertyId, String choreId) =>
      '${chores(propertyId)}/$choreId';

  /// The "Add property" form (S01-7).
  static const newProperty = '/properties/new';

  /// "Property details" (S03-1 AC4).
  static String propertyDetails(String propertyId) => '/properties/$propertyId';

  /// The "Edit property" form (S01-7).
  static String editProperty(String propertyId) =>
      '/properties/$propertyId/edit';

  /// "Place on map": the property's map point under a cross (S03-29
  /// AC20).
  static String placeOnMap(String propertyId) =>
      '/properties/$propertyId/place-on-map';

  /// "Map icons": property [propertyId]'s own map icons (S04-9 AC6),
  /// reached from the legend and from Property details.
  static String mapIcons(String propertyId) =>
      '/properties/$propertyId/map-icons';

  /// The picker "Icon for Feeder" of [symbol] on [propertyId] (S04-9 AC7).
  static String mapIconPicker(String propertyId, MapSymbol symbol) =>
      '${mapIcons(propertyId)}/${symbol.name}';

  /// "Species": property [propertyId]'s species list (S07-5 AC1; CEN-7),
  /// reached from Property details.
  static String species(String propertyId) => '/properties/$propertyId/species';

  /// The query parameter of [annualReport]'s year.
  static const reportYearParam = 'year';

  /// The report screen of [propertyId] for [year] (S06-7 AC1), outside the
  /// shell. Opening it makes the property current (D25, D28); a year the
  /// property's year choice doesn't offer opens the latest it does.
  static String annualReport(String propertyId, int year) => Uri(
    path: '/properties/$propertyId/annual-report',
    queryParameters: {reportYearParam: '$year'},
  ).toString();

  /// The editor of the report form's item [itemKey] (such as
  /// `habitat.brush_management`) for [propertyId]'s [year] (S06-9 AC1),
  /// over the report screen.
  static String reportItem(String propertyId, int year, String itemKey) => Uri(
    path: '/properties/$propertyId/annual-report/items/$itemKey',
    queryParameters: {reportYearParam: '$year'},
  ).toString();

  /// "Missing details" (S10-6): the entries of [propertyId]'s [year] with
  /// details to add and the form's setup lines to fill in, over the report
  /// screen.
  static String missingDetails(String propertyId, int year) => Uri(
    path: '/properties/$propertyId/annual-report/missing-details',
    queryParameters: {reportYearParam: '$year'},
  ).toString();

  /// "Choose places" (S13-5): the entries of [propertyId]'s [year]
  /// that name no place on the map, over the report screen.
  static String entriesOffMap(String propertyId, int year) => Uri(
    path: '/properties/$propertyId/annual-report/not-on-map',
    queryParameters: {reportYearParam: '$year'},
  ).toString();

  /// The guided plan import (S01-8, S01-9).
  static String importPlan(String propertyId) =>
      '/properties/$propertyId/import';

  /// The Plan screen (S02-13).
  static String plan(String propertyId) => '/properties/$propertyId/plan';

  /// The "Edit plan" wizard (S02-13).
  static String editPlan(String propertyId) => '${plan(propertyId)}/edit';

  /// The wizard of [mode]: the guided import or "Edit plan".
  static String wizard(String propertyId, WizardMode mode) => switch (mode) {
    WizardMode.importPlan => importPlan(propertyId),
    WizardMode.editPlan => editPlan(propertyId),
  };

  /// The catalog practices of [activity], to add to the wizard's draft.
  static String importCatalog(
    String propertyId,
    Activity activity, {
    WizardMode mode = WizardMode.importPlan,
  }) => Uri(
    path: '${wizard(propertyId, mode)}/catalog',
    queryParameters: {'activity': activity.name},
  ).toString();

  /// The practice editor for a new practice under [activity], prefilled
  /// from the catalog entry [catalogKey] when given.
  static String newPractice(
    String propertyId,
    Activity activity, {
    String? catalogKey,
    WizardMode mode = WizardMode.importPlan,
  }) => Uri(
    path: '${wizard(propertyId, mode)}/practices/new',
    queryParameters: {'activity': activity.name, 'catalogKey': ?catalogKey},
  ).toString();

  /// The practice editor for the draft practice [practiceId].
  static String editPractice(
    String propertyId,
    String practiceId, {
    WizardMode mode = WizardMode.importPlan,
  }) => '${wizard(propertyId, mode)}/practices/$practiceId';

  /// "From your plan" (S14-4): what the wizard's attached file
  /// [documentId] says, to check and use. It gives back the property and
  /// draft it saved, or null.
  static String planReading(
    String propertyId,
    String documentId, {
    WizardMode mode = WizardMode.importPlan,
  }) => '${wizard(propertyId, mode)}/reading/$documentId';

  /// "Pick a practice", the first step of "Log work" (S01-11).
  static const logPick = '/log/pick';

  /// "Pick a practice" for work at map feature [mapFeatureId]: the form it
  /// leads to has "Location on map" set to it (S03-10 AC7).
  static String logPickAt(String? mapFeatureId) => Uri(
    path: logPick,
    queryParameters: {mapFeatureIdParam: ?mapFeatureId},
  ).toString();

  /// The activities to log unplanned work under (S01-11 AC11).
  static const logUnplanned = '/log/unplanned';

  /// [logUnplanned] for work at map feature [mapFeatureId] (S03-10 AC7).
  static String logUnplannedAt(String? mapFeatureId) => Uri(
    path: logUnplanned,
    queryParameters: {mapFeatureIdParam: ?mapFeatureId},
  ).toString();

  /// The "Log work" form for the planned practice [practiceKey]. With
  /// [dateToday], the form is for today's year and its date is today,
  /// whatever year Home shows (S02-18 AC3, Q13).
  ///
  /// With [propertyId] (a route opened from outside the app, such as a
  /// chore notification's), the form is that property's, and opening it
  /// makes the property current (S03-24 AC4). Without it, the form is the
  /// current property's.
  ///
  /// With [mapFeatureId], "Location on map" starts with that feature
  /// (S03-10 AC7).
  static String logPractice(
    String practiceKey, {
    bool dateToday = false,
    String? propertyId,
    String? mapFeatureId,
  }) => Uri(
    path: '/log/new',
    queryParameters: {
      'propertyId': ?propertyId,
      'practiceKey': practiceKey,
      if (dateToday) 'date': logDateToday,
      mapFeatureIdParam: ?mapFeatureId,
    },
  ).toString();

  /// The `date` query parameter of [logPractice] with `dateToday`.
  static const logDateToday = 'today';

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

  /// The Entry screen of the log entry [entryId] (S02-14).
  static String entry(String entryId) => '/log/$entryId';

  /// The "Edit entry" form of the log entry [entryId] (S02-14).
  static String editEntry(String entryId) => '/log/$entryId/edit';

  /// The tally of the spotlight count [entryId] (S07-9 AC2; design 6.1):
  /// "Start counting" puts it in the form's place, and the banner, the
  /// Entry screen and a new count's form open it.
  static String tally(String entryId) => '/log/$entryId/tally';

  /// The box screen of the nest box check [entryId] (S17-6): box by box
  /// from the first one not checked, or from [box]. "Check boxes" puts it
  /// in the form's place, and the Entry screen opens it.
  static String checkBoxes(String entryId, {String? box}) => Uri(
    path: '/log/$entryId/boxes',
    queryParameters: box == null ? null : {boxParam: box},
  ).toString();

  /// The box screen on box [featureId] of [propertyId], for "Check this
  /// box" on the map (S17-6): today's round, or a new one that is saved
  /// with its first box.
  static String checkBox(String propertyId, String featureId) => Uri(
    path: checkBoxPath,
    queryParameters: {'propertyId': propertyId, boxParam: featureId},
  ).toString();

  static const checkBoxPath = '/log/boxes';

  /// The box the box screen opens on: a map feature's id.
  static const boxParam = 'box';

  /// The "Log work" form for unplanned work under [activity], with
  /// "Location on map" set to [mapFeatureId] when given (S03-10 AC7).
  static String logUnplannedWork(Activity activity, {String? mapFeatureId}) =>
      Uri(
        path: '/log/new',
        queryParameters: {
          'activity': activity.name,
          mapFeatureIdParam: ?mapFeatureId,
        },
      ).toString();
}
