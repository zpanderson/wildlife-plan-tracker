import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app/app_routes.dart';
import 'core/app/app_theme.dart';
import 'core/app/current_property.dart';
import 'core/app/debug_checks.dart';
import 'core/app/import_steps.dart';
import 'core/app/notifications.dart';
import 'core/app/property_route.dart';
import 'core/app/today.dart';
import 'core/data/providers.dart';
import 'core/domain/activity.dart';
import 'core/domain/agenda.dart';
import 'core/domain/map/drawing.dart' show DrawingTarget;
import 'core/domain/map/feature_form.dart' show readAccuracyMeters;
import 'core/domain/map/geojson.dart';
import 'core/domain/map/geometry.dart' show GeometryKind;
import 'core/domain/map/map_feature.dart' show MapFeatureType;
import 'core/domain/map/map_symbol.dart';
import 'core/domain/practice_unit.dart';
import 'core/widgets/photo_list.dart';
import 'features/home/home_screen.dart';
import 'features/import/catalog_picker_screen.dart';
import 'features/import/import_wizard_screen.dart';
import 'features/import/plan_reading_screen.dart';
import 'features/import/practice_editor_screen.dart';
import 'features/log/census/box_check_screen.dart';
import 'features/log/census/tally_screen.dart';
import 'features/log/entries_screen.dart';
import 'features/log/entry_form_screen.dart';
import 'features/log/entry_screen.dart';
import 'features/log/pick_practice_screen.dart';
import 'features/log/unplanned_activity_screen.dart';
import 'features/map/choose_places_screen.dart';
import 'features/map/draw_screen.dart';
import 'features/map/feature_form_screen.dart';
import 'features/map/map_icons_screen.dart';
import 'features/map/map_screen.dart';
import 'features/map/measurement_editor.dart';
import 'features/map/place_point_screen.dart';
import 'features/map/visible_acres_screen.dart';
import 'features/photos/photo_viewer_screen.dart';
import 'features/plan/plan_screen.dart';
import 'features/properties/place_on_map_screen.dart';
import 'features/properties/properties_screen.dart';
import 'features/properties/property_details_screen.dart';
import 'features/properties/property_form_screen.dart';
import 'features/properties/species_screen.dart';
import 'features/reports/item_editor_screen.dart';
import 'features/reports/entries_off_map_screen.dart';
import 'features/reports/missing_details_screen.dart';
import 'features/reports/report_screen.dart';
import 'features/schedule/agenda_screen.dart';
import 'features/schedule/chore_editor.dart';
import 'features/schedule/chores_screen.dart';
import 'features/settings/about_screen.dart';
import 'features/settings/address_lookup_check_screen.dart';
import 'features/settings/backup_screen.dart';
import 'features/settings/reminders_screen.dart';

export 'core/app/app_routes.dart';
// The theme lives in core/app/ so the tally can build from it (S07-9 AC2).
export 'core/app/app_theme.dart';

/// App name, used as the window title (Q15: placeholder until the owner picks one).
const appTitle = 'Wildlife Plan Tracker';

/// Whether the guided import may open for a property (S01-9 AC17).
typedef ImportGuard = Future<bool> Function(String propertyId);

/// Whether the property exists and isn't deleted (S02-18 AC6).
typedef PropertyGuard = Future<bool> Function(String propertyId);

/// Makes the property current when it exists and isn't deleted (S03-5
/// AC8).
typedef PropertySelector = Future<void> Function(String propertyId);

/// Builds the app's router: a shell with one navigation stack per tab.
///
/// [canImport] guards the import routes: a property that already has a
/// plan goes to Home instead, before the wizard opens. [propertyExists]
/// guards the `propertyId` of the routes opened from outside the app (the
/// Agenda and the log form): an unknown or deleted property goes to Home
/// before the screen opens. [selectProperty] makes the `propertyId` of
/// Home's route (a custom chore's notification, S03-5 AC8) current.
/// [debugChecks] adds the developer's check routes (S04-1 AC9): only debug
/// builds pass true (`debugChecksProvider`).
GoRouter buildRouter({
  ImportGuard? canImport,
  PropertyGuard? propertyExists,
  PropertySelector? selectProperty,
  String initialLocation = AppRoutes.home,
  bool debugChecks = false,
}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/', redirect: (_, _) => AppRoutes.home),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            // `/home?propertyId=<id>` (a custom chore's notification,
            // S03-5 AC8) makes that property current, if it exists, and
            // opens Home. Done in the redirect, so the same route opened
            // again, after the user switched property, selects it again.
            GoRoute(
              path: AppRoutes.home,
              redirect: (_, state) async {
                final propertyId = state.uri.queryParameters[propertyIdParam];
                if (propertyId == null) return null;
                await selectProperty?.call(propertyId);
                return AppRoutes.home;
              },
              builder: (_, _) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.entries,
              builder: (_, _) => const EntriesScreen(),
            ),
          ],
        ),
        // The Map tab (S03-8). Its branch is built only when first opened
        // (NFR-3). With `propertyId`, opening it makes that property
        // current first (F10).
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.map,
              redirect: (_, state) => _guardProperty(state, propertyExists),
              // With `featureId`, the tab centers on that feature with its
              // sheet open (S03-10 AC9); with `date` too, where it stood
              // that day (S05-12 AC1, AC2). The screen reads the date, as
              // only it knows today's.
              builder: (_, state) {
                final query = state.uri.queryParameters;
                final propertyId = query[propertyIdParam];
                final screen = MapScreen(
                  focusPropertyId: propertyId,
                  focusFeatureId: query[AppRoutes.featureIdParam],
                  focusDate: query[AppRoutes.mapDateParam],
                );
                // Wrapped with or without `propertyId`, so the map keeps
                // its state (and a tool its work) when a link with one
                // opens over `/map` (S05-20 AC9).
                return OpensForProperty(propertyId: propertyId, child: screen);
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.properties,
              builder: (_, _) => const PropertiesScreen(),
            ),
          ],
        ),
      ],
    ),
    // Full-screen routes outside the shell, opened with `context.push`.
    // The feature form for a new feature (S03-9): its property is made
    // current first (F10); a shape that can't be read shows a message.
    GoRoute(
      path: AppRoutes.newMapFeaturePath,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final query = state.uri.queryParameters;
        final propertyId = query[propertyIdParam];
        final geometry = readGeometry(query['geometry'] ?? '').geometry;
        if (propertyId == null || geometry == null) {
          return const NotFoundScreen();
        }
        return OpensForProperty(
          propertyId: propertyId,
          child: FeatureFormScreen.add(
            propertyId: propertyId,
            geometry: geometry,
            // A value from a hand-made link that isn't a finite number from
            // 0 to 100 km counts as no accuracy (S04-30 AC3, D04-9).
            accuracyMeters: readAccuracyMeters(query['accuracy']),
            // Filled in when "Log work" asks for a place (S12-3).
            type: MapFeatureType.values.asNameMap()[query['type']],
            name: query['name'],
            // The past year in view, read by the form against today; any
            // other value opens today's form (S05-11 AC6).
            year: query[AppRoutes.formYearParam],
          ),
        );
      },
    ),
    // A new point placed by hand, from "Log work"'s places (S12-3).
    GoRoute(
      path: AppRoutes.placeNewPointPath,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final query = state.uri.queryParameters;
        final propertyId = query[propertyIdParam];
        final type = MapFeatureType.values.asNameMap()[query['type']];
        final name = query['name'];
        if (propertyId == null ||
            type?.kind != GeometryKind.point ||
            name == null) {
          return const NotFoundScreen();
        }
        return OpensForProperty(
          propertyId: propertyId,
          child: PlacePointScreen(
            propertyId: propertyId,
            type: type!,
            name: name,
          ),
        );
      },
    ),
    // An area, a line or the boundary drawn from another screen (S15-1).
    GoRoute(
      path: AppRoutes.drawOnMapPath,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final query = state.uri.queryParameters;
        final propertyId = query[propertyIdParam];
        final target = DrawingTarget.values.asNameMap()[query['draw']];
        final type = MapFeatureType.values.asNameMap()[query['type']];
        if (propertyId == null ||
            target == null ||
            (query['type'] != null &&
                (target == DrawingTarget.boundary ||
                    type?.kind != target.kind))) {
          return const NotFoundScreen();
        }
        return OpensForProperty(
          propertyId: propertyId,
          child: DrawScreen(
            propertyId: propertyId,
            target: target,
            type: type,
            name: query['name'],
          ),
        );
      },
    ),
    // The places a practice is for (S15-6): it gives back the ticked ids.
    GoRoute(
      path: AppRoutes.choosePlacesPath,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final query = state.uri.queryParameters;
        final propertyId = query[propertyIdParam];
        final practice = query['practice'];
        if (propertyId == null || practice == null) {
          return const NotFoundScreen();
        }
        return OpensForProperty(
          propertyId: propertyId,
          child: ChoosePlacesScreen(
            propertyId: propertyId,
            practice: practice,
            catalogKey: query['catalogKey'],
            unit: PracticeUnit.values.asNameMap()[query['unit']],
            target: double.tryParse(query['target'] ?? ''),
            planWords: query['planWords'],
            chosen: {
              for (final id in (query['chosen'] ?? '').split(','))
                if (id.isNotEmpty) id,
            },
          ),
        );
      },
    ),
    // The feature form for a stored feature (S03-10 AC4).
    // From a past year, with the year in view (S05-11 AC7).
    GoRoute(
      path: '/map-features/:featureId/edit',
      builder: (_, state) => FeatureFormScreen.edit(
        featureId: state.pathParameters['featureId']!,
        year: state.uri.queryParameters[AppRoutes.formYearParam],
      ),
    ),
    // "Visible acres" of a route and its measurement editor (S07-6 AC2 to
    // AC4), opened from the feature sheet and, later, the count's form.
    GoRoute(
      path: '/map-features/:featureId/visible-acres',
      builder: (_, state) =>
          VisibleAcresScreen(featureId: state.pathParameters['featureId']!),
      routes: [
        GoRoute(
          path: 'new',
          builder: (_, state) => MeasurementEditorScreen(
            featureId: state.pathParameters['featureId']!,
          ),
        ),
        GoRoute(
          path: ':measurementId',
          builder: (_, state) => MeasurementEditorScreen(
            featureId: state.pathParameters['featureId']!,
            measurementId: state.pathParameters['measurementId'],
          ),
        ),
      ],
    ),
    GoRoute(path: AppRoutes.backup, builder: (_, _) => const BackupScreen()),
    GoRoute(path: AppRoutes.about, builder: (_, _) => const AboutScreen()),
    // Debug builds only (S04-1 AC9, Q171): a release build has no route.
    if (debugChecks)
      GoRoute(
        path: AppRoutes.addressLookupCheck,
        builder: (_, _) => const AddressLookupCheckScreen(),
      ),
    GoRoute(
      path: AppRoutes.reminders,
      builder: (_, _) => const RemindersScreen(),
    ),
    GoRoute(
      path: AppRoutes.newProperty,
      builder: (_, _) => const PropertyFormScreen(),
    ),
    // "Property details" (S03-1 AC4), after `/properties/new`.
    GoRoute(
      path: '/properties/:propertyId',
      builder: (_, state) => PropertyDetailsScreen(
        propertyId: state.pathParameters['propertyId']!,
      ),
    ),
    GoRoute(
      path: '/properties/:propertyId/edit',
      builder: (_, state) =>
          PropertyFormScreen(propertyId: state.pathParameters['propertyId']),
    ),
    // "Place on map" (S03-29 AC20).
    GoRoute(
      path: '/properties/:propertyId/place-on-map',
      builder: (_, state) =>
          PlaceOnMapScreen(propertyId: state.pathParameters['propertyId']!),
    ),
    // "Map icons" and its picker (S04-9 AC6, AC7). A symbol this build
    // doesn't have opens nothing.
    GoRoute(
      path: '/properties/:propertyId/map-icons',
      builder: (_, state) =>
          MapIconsScreen(propertyId: state.pathParameters['propertyId']!),
      routes: [
        GoRoute(
          path: ':symbol',
          builder: (_, state) {
            final symbol = MapSymbol.values
                .asNameMap()[state.pathParameters['symbol']];
            if (symbol == null) return const NotFoundScreen();
            return MapIconPickerScreen(
              propertyId: state.pathParameters['propertyId']!,
              symbol: symbol,
            );
          },
        ),
      ],
    ),
    // "Species" (S07-5 AC1, AC2).
    GoRoute(
      path: '/properties/:propertyId/species',
      builder: (_, state) =>
          SpeciesScreen(propertyId: state.pathParameters['propertyId']!),
    ),
    // "Repeating chores" and the chore editor (S03-4 AC6 to AC9).
    GoRoute(
      path: '/properties/:propertyId/chores',
      builder: (_, state) =>
          ChoresScreen(propertyId: state.pathParameters['propertyId']!),
      routes: [
        GoRoute(
          path: 'new',
          builder: (_, state) => ChoreEditorScreen(
            propertyId: state.pathParameters['propertyId']!,
          ),
        ),
        GoRoute(
          path: ':choreId',
          builder: (_, state) => ChoreEditorScreen(
            propertyId: state.pathParameters['propertyId']!,
            choreId: state.pathParameters['choreId'],
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/properties/:propertyId/import',
      redirect: (_, state) async {
        final guard = canImport;
        if (guard == null) return null;
        final propertyId = state.pathParameters['propertyId']!;
        return await guard(propertyId) ? null : AppRoutes.home;
      },
      builder: (_, state) =>
          ImportWizardScreen(propertyId: state.pathParameters['propertyId']!),
      routes: _wizardRoutes(WizardMode.importPlan),
    ),
    // The report screen for a property and a year (S06-7 AC1): opening it
    // makes the property current (D25, D28); an unknown or deleted
    // property opens Home.
    GoRoute(
      path: '/properties/:propertyId/annual-report',
      builder: (_, state) {
        final propertyId = state.pathParameters['propertyId']!;
        return OpensForProperty(
          propertyId: propertyId,
          child: ReportScreen(
            propertyId: propertyId,
            year: int.tryParse(
              state.uri.queryParameters[AppRoutes.reportYearParam] ?? '',
            ),
          ),
        );
      },
      routes: [
        // An item's editor (S06-9 AC1): a route with no year, or an item
        // the editor doesn't offer (the certification, AC9), is not found.
        GoRoute(
          path: 'items/:itemKey',
          builder: (_, state) {
            final year = int.tryParse(
              state.uri.queryParameters[AppRoutes.reportYearParam] ?? '',
            );
            if (year == null) return const NotFoundScreen();
            return ReportItemEditorScreen(
              propertyId: state.pathParameters['propertyId']!,
              year: year,
              itemKey: state.pathParameters['itemKey']!,
              notFound: const NotFoundScreen(),
            );
          },
        ),
        // "Missing details" (S10-6), which the review's "Add details" opens.
        GoRoute(
          path: 'missing-details',
          builder: (_, state) {
            final year = int.tryParse(
              state.uri.queryParameters[AppRoutes.reportYearParam] ?? '',
            );
            if (year == null) return const NotFoundScreen();
            return MissingDetailsScreen(
              propertyId: state.pathParameters['propertyId']!,
              year: year,
            );
          },
        ),
        // "Choose places" (S13-5), which the review's advice opens.
        GoRoute(
          path: 'not-on-map',
          builder: (_, state) {
            final year = int.tryParse(
              state.uri.queryParameters[AppRoutes.reportYearParam] ?? '',
            );
            if (year == null) return const NotFoundScreen();
            return EntriesOffMapScreen(
              propertyId: state.pathParameters['propertyId']!,
              year: year,
            );
          },
        ),
      ],
    ),
    // The Plan screen and "Edit plan" (S02-13). The wizard is the screen's
    // child, so closing it opened on its own still leads to the Plan screen.
    GoRoute(
      path: '/properties/:propertyId/plan',
      builder: (_, state) =>
          PlanScreen(propertyId: state.pathParameters['propertyId']!),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (_, state) => ImportWizardScreen(
            propertyId: state.pathParameters['propertyId']!,
            mode: WizardMode.editPlan,
          ),
          routes: _wizardRoutes(WizardMode.editPlan),
        ),
      ],
    ),
    // "Log work" (S01-11), opened with `context.push` from Home or Entries.
    // With `mapFeatureId` ("Log work here", S03-10 AC7), the form they
    // lead to starts with that feature under "Location on map".
    GoRoute(
      path: AppRoutes.logPick,
      builder: (_, state) => PickPracticeScreen(
        mapFeatureId: state.uri.queryParameters[AppRoutes.mapFeatureIdParam],
      ),
    ),
    GoRoute(
      path: AppRoutes.logUnplanned,
      builder: (_, state) => UnplannedActivityScreen(
        mapFeatureId: state.uri.queryParameters[AppRoutes.mapFeatureIdParam],
      ),
    ),
    // With `propertyId` (a notification's route), the form is that
    // property's and opening it makes the property current; an unknown or
    // deleted property goes to Home (S03-24 AC4).
    GoRoute(
      path: '/log/new',
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final propertyId = state.uri.queryParameters[propertyIdParam];
        final form = EntryFormScreen(
          propertyId: propertyId,
          practiceKey: state.uri.queryParameters['practiceKey'],
          activity: _activityParam(state),
          dateToday:
              state.uri.queryParameters['date'] == AppRoutes.logDateToday,
          mapFeatureId: state.uri.queryParameters[AppRoutes.mapFeatureIdParam],
        );
        if (propertyId == null) return form;
        return OpensForProperty(propertyId: propertyId, child: form);
      },
    ),
    // The Agenda (S02-18), opened from Home's "See all in agenda" or, with
    // a property and month, by Sprint 3's monthly notification.
    GoRoute(
      path: AppRoutes.schedule,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) => AgendaScreen(
        propertyId: state.uri.queryParameters['propertyId'],
        month: parseAgendaMonth(state.uri.queryParameters['month']),
      ),
    ),
    // "Check this box" on the map (S17-6): today's round or a new one.
    GoRoute(
      path: AppRoutes.checkBoxPath,
      redirect: (_, state) => _guardProperty(state, propertyExists),
      builder: (_, state) {
        final propertyId = state.uri.queryParameters[propertyIdParam];
        final box = state.uri.queryParameters[AppRoutes.boxParam];
        if (propertyId == null || box == null) return const NotFoundScreen();
        return OpensForProperty(
          propertyId: propertyId,
          child: BoxCheckScreen.today(propertyId: propertyId, boxId: box),
        );
      },
    ),
    // An entry and its edit form (S02-14), after the fixed `/log/…` paths.
    GoRoute(
      path: '/log/:entryId',
      builder: (_, state) =>
          EntryScreen(entryId: state.pathParameters['entryId']!),
    ),
    GoRoute(
      path: '/log/:entryId/edit',
      builder: (_, state) =>
          EditEntryScreen(entryId: state.pathParameters['entryId']!),
    ),
    // A spotlight count's tally (S07-9 AC2), dark whatever the theme.
    GoRoute(
      path: '/log/:entryId/tally',
      builder: (_, state) =>
          TallyScreen(entryId: state.pathParameters['entryId']!),
    ),
    // A nest box check, box by box (S17-6).
    GoRoute(
      path: '/log/:entryId/boxes',
      builder: (_, state) => BoxCheckScreen(
        entryId: state.pathParameters['entryId']!,
        boxId: state.uri.queryParameters[AppRoutes.boxParam],
      ),
    ),
    // The photo viewer (S03-16 AC6, S03-17 AC3): an entry's or a feature's
    // saved photos, or a form's photos passed as `extra`.
    GoRoute(
      path: '/log/:entryId/photos/:photoId',
      builder: (_, state) => PhotoViewerScreen.entry(
        entryId: state.pathParameters['entryId']!,
        initialId: state.pathParameters['photoId']!,
      ),
    ),
    GoRoute(
      path: '/map-features/:featureId/photos/:photoId',
      builder: (_, state) => PhotoViewerScreen.feature(
        featureId: state.pathParameters['featureId']!,
        initialId: state.pathParameters['photoId']!,
      ),
    ),
    GoRoute(
      path: AppRoutes.formPhotoPath,
      builder: (_, state) => switch (state.extra) {
        final FormPhotoList list => PhotoViewerScreen.form(
          list: list,
          initialId: state.uri.queryParameters['photoId'] ?? '',
        ),
        _ => const NotFoundScreen(),
      },
    ),
  ],
  errorBuilder: (_, _) => const NotFoundScreen(),
);

/// The catalog, practice editor and "From your plan" routes under the
/// wizard of [mode].
List<RouteBase> _wizardRoutes(WizardMode mode) => [
  GoRoute(
    path: 'reading/:documentId',
    builder: (_, state) => PlanReadingScreen(
      propertyId: state.pathParameters['propertyId']!,
      documentId: state.pathParameters['documentId']!,
      mode: mode,
    ),
  ),
  GoRoute(
    path: 'catalog',
    redirect: (_, state) => _activityParam(state) == null
        ? AppRoutes.wizard(state.pathParameters['propertyId']!, mode)
        : null,
    builder: (_, state) => CatalogPickerScreen(
      propertyId: state.pathParameters['propertyId']!,
      activity: _activityParam(state)!,
      mode: mode,
    ),
  ),
  GoRoute(
    path: 'practices/new',
    builder: (_, state) => PracticeEditorScreen(
      propertyId: state.pathParameters['propertyId']!,
      activity: _activityParam(state),
      catalogKey: state.uri.queryParameters['catalogKey'],
      mode: mode,
    ),
  ),
  GoRoute(
    path: 'practices/:practiceId',
    builder: (_, state) => PracticeEditorScreen(
      propertyId: state.pathParameters['propertyId']!,
      practiceId: state.pathParameters['practiceId'],
      mode: mode,
    ),
  ),
];

/// Home when the route's `propertyId` names a property [guard] doesn't
/// know (unknown or deleted), else null: the route opens. A route without
/// `propertyId` always opens.
Future<String?> _guardProperty(
  GoRouterState state,
  PropertyGuard? guard,
) async {
  final propertyId = state.uri.queryParameters[propertyIdParam];
  if (guard == null || propertyId == null) return null;
  return await guard(propertyId) ? null : AppRoutes.home;
}

/// The `activity` query parameter, or null when it is missing or unknown.
Activity? _activityParam(GoRouterState state) =>
    Activity.values.asNameMap()[state.uri.queryParameters['activity']];

/// The app's router. Each [ProviderScope] gets its own, so tests start fresh.
final routerProvider = Provider<GoRouter>((ref) {
  final router = buildRouter(
    debugChecks: ref.read(debugChecksProvider),
    canImport: (propertyId) =>
        ref.read(planImportServiceProvider).canImport(propertyId),
    propertyExists: (propertyId) async =>
        await ref.read(propertyRepositoryProvider).getById(propertyId) != null,
    selectProperty: (propertyId) async {
      try {
        if (await ref.read(propertyRepositoryProvider).getById(propertyId) ==
            null) {
          return;
        }
        // The one selector (D28, S04-14 AC1): it also ends the Map tab's
        // overview.
        await ref.read(currentPropertySelectorProvider).select(propertyId);
      } on Exception {
        // Home opens for the current property.
      }
    },
  );
  ref.onDispose(router.dispose);
  return router;
});

class WildlifePlanTrackerApp extends ConsumerWidget {
  const WildlifePlanTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // "Today" moves on at midnight and on resume (S03-24 AC2). A tapped
    // notification opens its route (S03-5 AC8).
    return TodayUpdater(
      child: NotificationTaps(
        router: router,
        child: MaterialApp.router(
          title: appTitle,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.system,
          routerConfig: router,
        ),
      ),
    );
  }
}

/// Bottom navigation around the four tabs (S03-8 AC1). Each tab keeps its
/// own stack.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final covering = ModalRoute.of(context)?.secondaryAnimation;
    return Scaffold(
      body: navigationShell,
      // The tabs take no tap while a screen above is opening or closing
      // (S08-2): Save is now at the foot of the forms, over the tabs, and
      // a closing screen lets taps through, so a second tap on Save would
      // switch the tab.
      bottomNavigationBar: covering == null
          ? _tabs()
          : ListenableBuilder(
              listenable: covering,
              builder: (context, tabs) => IgnorePointer(
                ignoring: covering.status != AnimationStatus.dismissed,
                child: tabs,
              ),
              child: _tabs(),
            ),
    );
  }

  Widget _tabs() => NavigationBar(
    selectedIndex: navigationShell.currentIndex,
    onDestinationSelected: (index) => navigationShell.goBranch(
      index,
      // Tapping the tab that is already open goes back to its first screen.
      initialLocation: index == navigationShell.currentIndex,
    ),
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.event_note_outlined),
        selectedIcon: Icon(Icons.event_note),
        label: 'Entries',
      ),
      NavigationDestination(
        icon: Icon(Icons.map_outlined),
        selectedIcon: Icon(Icons.map),
        label: 'Map',
      ),
      NavigationDestination(
        icon: Icon(Icons.landscape_outlined),
        selectedIcon: Icon(Icons.landscape),
        label: 'Properties',
      ),
    ],
  );
}

/// Shown for any location the router does not know.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.explore_off_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  'Page not found',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.home),
                  child: const Text('Go to Home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
