// S04-43: the guard's list of every surface the user can open, each with
// how to open it with data that fills it. The scan (surface_scan.dart,
// AC5) fails when lib/ has a page, sheet or dialog that isn't here, so a
// story that adds one adds a row to [barSurfaces]:
//
//   BarSurface(
//     'The surface as the user knows it',
//     'the scan key the AC5 failure prints',
//     open: (tester, w) async { ... },   // pumps the app and opens it
//   ),
//
// A dialog may give `clearBy: showDialogSafeArea` instead of an opener:
// showDialog keeps it clear on its own, and the scan refuses
// `useSafeArea: false`.
import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/app_licenses.dart';
import 'package:wildlife_plan_tracker/core/app/import_steps.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/data/restore_swap.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart'
    show DrawingTarget;
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminder_rule.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart'
    show beforeYouBuildTitle;
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart'
    show sourceLinkLabel;
import 'package:wildlife_plan_tracker/core/widgets/county_picker_screen.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_switcher_sheet.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/import/catalog_picker_screen.dart';
import 'package:wildlife_plan_tracker/features/import/import_wizard_screen.dart';
import 'package:wildlife_plan_tracker/features/import/plan_reading_screen.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/log/detail_questions.dart';
import 'package:wildlife_plan_tracker/features/log/census/box_card.dart';
import 'package:wildlife_plan_tracker/features/log/census/kind_choice_sheet.dart';
import 'package:wildlife_plan_tracker/features/log/census/route_field.dart';
import 'package:wildlife_plan_tracker/features/log/census/tally_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entries_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';
import 'package:wildlife_plan_tracker/features/log/place_picker.dart';
import 'package:wildlife_plan_tracker/features/log/pick_practice_screen.dart';
import 'package:wildlife_plan_tracker/features/log/unplanned_activity_screen.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/choose_places_screen.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_icons_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_layers_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/measurement_editor.dart';
import 'package:wildlife_plan_tracker/features/map/not_on_map_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/place_point_screen.dart';
import 'package:wildlife_plan_tracker/features/map/places_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/property_marker_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/used_for_screen.dart';
import 'package:wildlife_plan_tracker/features/map/visible_acres_screen.dart';
import 'package:wildlife_plan_tracker/features/photos/photo_viewer_screen.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/properties_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/species_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/agenda_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';
import 'package:wildlife_plan_tracker/features/schedule/chores_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/address_lookup_check_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/backup_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/reminders_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/restore_recovery_screen.dart';

import 'feature_helpers.dart';
import 'food_plot_year.dart';
import 'photo_widget_helpers.dart';
import 'plan_edit_helpers.dart'
    show burning, hogControl, nextStep, spotlightCounts, waterChecks;
import 'plan_word_files.dart';
import 'route_visibility_helpers.dart' show routeLine;
import 'test_app.dart';

/// Opens a surface: pumps the app (or what shows instead of it) and
/// opens the surface, with [GuardWorld]'s data.
typedef SurfaceOpener = Future<void> Function(
  WidgetTester tester,
  GuardWorld w,
);

/// One row of the guard's list.
class BarSurface {
  BarSurface(this.name, this.scanKey, {this.open, this.shows, this.clearBy})
    : assert((open == null) != (clearBy == null)),
      assert((open == null) == (shows == null));

  /// The surface as the user knows it.
  final String name;

  /// What the scan (AC5) finds for it. Several rows may share one key: a
  /// route's wizard steps, say.
  final String scanKey;

  /// Opens it, for AC1's check.
  final SurfaceOpener? open;

  /// What shows once [open] has opened it, so a row that stops opening its
  /// surface fails rather than checking another.
  final Finder? shows;

  /// Why it needs no opener.
  final String? clearBy;
}

/// [BarSurface.clearBy] of a dialog AC1 doesn't open.
const showDialogSafeArea =
    "showDialog's SafeArea (useSafeArea is true unless passed false, which "
    'the scan refuses) keeps it clear of the bar';

/// The guard's data: "Rocking R Ranch" (current) with two owners, two
/// accounts, an address, a saved plan of four practices with two plan
/// files, an entry with photos, receipts and two places on the map, two
/// features with photos, and a chore; and "Hilltop Ranch", with nothing.
class GuardWorld {
  GuardWorld._(this.photos);

  final PhotoTestApp photos;
  TestApp get app => photos.app;
  FeatureTestApp get map => photos.map;

  late final Property property;
  late final Property other;
  late final List<PlannedPractice> practices;
  late final LogEntry entry;
  late final List<Photo> entryPhotos;
  late final StoredMapFeature feature;
  late final StoredMapFeature secondFeature;
  late final List<Photo> featurePhotos;
  late final Reminder chore;

  static Future<GuardWorld> seed() async {
    final w = GuardWorld._(PhotoTestApp());
    final app = w.app;
    w.property = await app.propertyService.save(
      fields: const PropertyFields(
        name: 'Rocking R Ranch',
        county: 'Llano',
        countyFips: '48299',
        totalAcres: 1250,
        wildlifeAcres: 800,
        locationDescription: 'Twelve miles west of Llano on Ranch Road 152',
        legalDescription: 'Abstract 123, Survey 45, Block 6',
        addressStreet: '1234 Ranch Road 152',
        addressCity: 'Llano',
        addressState: 'TX',
        addressZip: '78643',
      ),
      owners: const [
        OwnerFields(
          name: 'Jane Doe',
          mailingStreet: '500 Main Street',
          mailingCity: 'Austin',
          mailingState: 'TX',
          mailingZip: '78701',
          phone: '512-555-0100',
        ),
        OwnerFields(
          name: 'John Doe',
          mailingStreet: '77 Elm Street',
          mailingCity: 'Houston',
          mailingState: 'TX',
          mailingZip: '77002',
          phone: '713-555-0100',
        ),
      ],
      accounts: const [
        AccountFields(number: 'R12345', countyFips: '48299'),
        AccountFields(number: 'R67890', countyFips: '48299'),
      ],
    );
    w.other = await app.propertyService.save(
      fields: const PropertyFields(name: 'Hilltop Ranch'),
    );
    await app.setLastProperty(w.property.id);

    // A saved plan with four practices and two plan files.
    final draft = await app.plans.getOrCreateDraft(w.property.id);
    final fields = [burning(), spotlightCounts(), hogControl(), waterChecks()];
    await app.plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        startYear: const Value(2026),
        targetSpecies: const Value(['White-tailed deer', 'Bobwhite quail']),
        preparer: const Value('Hill Country Wildlife Services'),
        activities: Value([
          for (final activity in Activity.values)
            if (fields.any((f) => f.activity == activity) ||
                activity == Activity.census)
              activity,
        ]),
      ),
    );
    await app.importService.attachFiles(draft.id, [
      pickedFile('A.pdf'),
      pickedFile('B.pdf'),
    ]);
    for (final practice in fields) {
      await app.plans.addPractice(draft.id, practice);
    }
    final version = await app.plans.activateDraft(draft.id);
    w.practices = await app.plans.getPractices(version.id);

    // Two features, each with photos; an entry at both, with photos and
    // receipts.
    final map = w.map;
    w.feature = await map.feeder(
      w.property.id,
      'North feeder',
      notes: 'Filled with corn every two weeks from October to March.',
    );
    w.secondFeature = await map.feeder(
      w.property.id,
      'South feeder',
      at: gp(30.74, -98.67),
    );
    w.featurePhotos = await w.photos.photos.addAll([
      preparedPhoto(w.property.id, name: 'IMG_0101.jpg'),
      preparedPhoto(w.property.id, name: 'IMG_0102.jpg'),
    ], featureId: w.feature.id);
    w.entry = await app.logWork(
      propertyId: w.property.id,
      practice: w.practices.first,
      date: DateTime.utc(2026, 3, 14),
      amount: 20,
      description: 'Burned the north pasture with the neighbors.',
    );
    await map.links.setFeatures(w.entry.id, [w.feature.id, w.secondFeature.id]);
    w.entryPhotos = await w.photos.onEntry(w.property.id, w.entry.id, [
      preparedPhoto(w.property.id, name: 'IMG_0001.jpg'),
      preparedPhoto(w.property.id, name: 'IMG_0002.jpg'),
      preparedPhoto(w.property.id, name: 'IMG_0003.jpg'),
    ]);
    await DocumentRepository(
      w.photos.db,
      clock: app.clock,
      currentUserId: () async => 'local:test-user',
    ).addAttached(
      [
        _receipt(w.property.id, 'Feed store.pdf'),
        _receipt(w.property.id, 'Fuel.pdf'),
      ],
      propertyId: w.property.id,
      entryId: w.entry.id,
    );

    w.chore =
        await ReminderRepository(
          app.db,
          clock: app.clock,
          currentUserId: app.settings.currentUserId,
        ).add(
          ReminderFields(
            propertyId: w.property.id,
            practiceKey: w.practices.last.practiceKey,
            title: 'Check the troughs',
            ruleKind: ReminderRuleKind.weekly,
            weekdays: const [DateTime.saturday],
            timeOfDay: 7 * 60,
          ),
        );
    return w;
  }

  /// Pumps the app, at Home.
  Future<void> pump(WidgetTester tester) => photos.pump(tester);
}

PreparedDocument _receipt(String propertyId, String name) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: DocumentKind.receipt,
  fileName: name,
  mimeType: 'application/pdf',
  sizeBytes: 1200000,
  contentHash: null,
);

/// Pumps the app and pushes [location].
SurfaceOpener push(String Function(GuardWorld w) location) =>
    (tester, w) async {
      await w.pump(tester);
      await pushTo(tester, location(w));
    };

/// Pumps the app and opens the tab [label].
SurfaceOpener tab(String label) => (tester, w) async {
  await w.pump(tester);
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
};

/// Pumps the app, opens [location], then taps [finder] (scrolled into view).
SurfaceOpener pushThenTap(
  String Function(GuardWorld w) location,
  Finder Function(GuardWorld w) finder,
) => (tester, w) async {
  await push(location)(tester, w);
  await reveal(tester, finder(w));
  await tapVisible(tester, finder(w));
};

/// Scrolls the screen's first scroll view until [finder] is built: a lazy
/// list builds a row only once it is scrolled near it.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isNotEmpty) return;
  // The screen's list: its tallest vertical scroll view that isn't inside
  // another (a long text's own scroll view can be taller than the screen).
  bool vertical(Widget w) => w is Scrollable && w.axis == Axis.vertical;
  final lists = find.byWidgetPredicate(vertical).evaluate().where((e) {
    var nested = false;
    e.visitAncestorElements((a) => !(nested = vertical(a.widget)));
    return !nested;
  }).toList();
  double height(Element e) => (e.renderObject! as RenderBox).size.height;
  final list = lists.reduce((a, b) => height(b) > height(a) ? b : a);
  final position =
      ((list as StatefulElement).state as ScrollableState).position;
  while (finder.evaluate().isEmpty &&
      position.pixels < position.maxScrollExtent) {
    position.jumpTo(math.min(position.pixels + 200, position.maxScrollExtent));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// The Edit plan wizard at [step] (1 to 5).
SurfaceOpener editPlanStep(int step) => (tester, w) async {
  await push((w) => AppRoutes.editPlan(w.property.id))(tester, w);
  for (var i = 1; i < step; i++) {
    await nextStep(tester);
  }
  expect(find.textContaining('Step $step of 5'), findsOneWidget);
};

/// Adds the spotlight route "North Loop" with a measurement of 420 visible
/// acres (miles and notes filled), pumps the app and opens [location] for
/// the route and the measurement (S07-6 AC10).
SurfaceOpener _routeMeasured(
  String Function(String routeId, String measurementId) location,
) => (tester, w) async {
  final route = await w.map.add(
    w.property.id,
    'North Loop',
    routeLine(7.42),
    type: MapFeatureType.spotlightRoute,
  );
  final measured =
      await RouteVisibilityRepository(
        w.app.db,
        clock: w.app.clock,
        currentUserId: () async => 'local:test-user',
      ).add(
        propertyId: w.property.id,
        featureId: route.id,
        fields: const MeasurementFields(
          visibleAcres: 420,
          routeMiles: 8.4,
          notes: 'Measured with the county biologist in August',
        ),
      );
  await push((_) => location(route.id, measured.id))(tester, w);
};

/// Adds "Box 1" to the map; its feature's id.
Future<String> _addBox(GuardWorld w) async => (await w.map.add(
  w.property.id,
  'Box 1',
  PointGeometry(gp(30.75, -98.67)),
  type: MapFeatureType.nestBox,
)).id;

/// The Map tab, with the current property's features.
Future<void> _openMap(WidgetTester tester, GuardWorld w) =>
    tab('Map')(tester, w);

/// The guard's list (S04-43 AC1, AC5).
final barSurfaces = <BarSurface>[
  // The shell's four tabs (AC3 checks them more closely).
  BarSurface(
    'Home',
    'route AppRoutes.home',
    shows: find.byType(HomeScreen),
    open: (t, w) => w.pump(t),
  ),
  BarSurface(
    'Entries',
    'route AppRoutes.entries',
    shows: find.byType(EntriesScreen),
    open: tab('Entries'),
  ),
  BarSurface(
    'Map',
    'route AppRoutes.map',
    shows: find.byType(MapScreen),
    open: tab('Map'),
  ),
  BarSurface(
    'Properties',
    'route AppRoutes.properties',
    shows: find.byType(PropertiesScreen),
    open: tab('Properties'),
  ),

  // Pages outside the shell.
  // The router's not-found page (its errorBuilder), found by the scan
  // since S04-35 AC12; QA's round 14 test checks it too.
  BarSurface(
    'Page not found',
    'route errorBuilder app.dart buildRouter',
    shows: find.byType(NotFoundScreen),
    open: push((_) => '/no-such-page'),
  ),
  BarSurface(
    'Add to the map: the feature form',
    'route AppRoutes.newMapFeaturePath',
    shows: find.byType(FeatureFormScreen),
    open: push(
      (w) => AppRoutes.newMapFeature(
        w.property.id,
        geometry: toGeoJson(PointGeometry(gp(30.75, -98.67))),
      ),
    ),
  ),
  BarSurface(
    'Place a new point',
    'route AppRoutes.placeNewPointPath',
    shows: find.byType(PlacePointScreen),
    open: push(
      (w) => AppRoutes.placeNewPoint(
        w.property.id,
        type: 'nestBox',
        name: 'Box 1',
      ),
    ),
  ),
  // S15-1: an area, a line or the boundary drawn outside the Map tab.
  BarSurface(
    'Draw a place',
    'route AppRoutes.drawOnMapPath',
    shows: find.byType(DrawScreen),
    open: push(
      (w) => AppRoutes.drawOnMap(
        w.property.id,
        DrawingTarget.area,
        type: MapFeatureType.foodPlot,
        name: 'Food plot 1',
      ),
    ),
  ),
  // S15-6: the places a practice of the plan is for.
  BarSurface(
    'Places for a practice',
    'route AppRoutes.choosePlacesPath',
    shows: find.byType(ChoosePlacesScreen),
    open: push(
      (w) => AppRoutes.choosePlaces(
        w.property.id,
        practice: 'Warm-season food plots',
        catalogKey: 'food_plots_warm_season',
        unit: PracticeUnit.acres,
      ),
    ),
  ),
  BarSurface(
    "A map feature's form",
    "route '/map-features/:featureId/edit'",
    shows: find.byType(FeatureFormScreen),
    open: push((w) => AppRoutes.editMapFeature(w.feature.id)),
  ),
  // S15-5: the practices a place is used for.
  BarSurface(
    "A map feature's \"Used for\"",
    'page features/map/used_for_screen.dart chooseUsedFor',
    shows: find.byType(UsedForScreen),
    open: pushThenTap(
      (w) => AppRoutes.editMapFeature(w.feature.id),
      (_) => find.byKey(const ValueKey('feature-used-for')),
    ),
  ),
  // S07-6 AC10: a route's "Visible acres" and its measurement editor.
  BarSurface(
    "A route's visible acres",
    "route '/map-features/:featureId/visible-acres'",
    shows: find.byType(VisibleAcresScreen),
    open: _routeMeasured((route, _) => AppRoutes.routeVisibility(route)),
  ),
  BarSurface(
    'Add a measurement',
    "route '/map-features/:featureId/visible-acres' > 'new'",
    shows: find.byType(MeasurementEditorScreen),
    open: _routeMeasured((route, _) => AppRoutes.newRouteMeasurement(route)),
  ),
  BarSurface(
    'Edit measurement',
    "route '/map-features/:featureId/visible-acres' > ':measurementId'",
    shows: find.byType(MeasurementEditorScreen),
    open: _routeMeasured(AppRoutes.editRouteMeasurement),
  ),
  BarSurface(
    'Backup and restore',
    'route AppRoutes.backup',
    shows: find.byType(BackupScreen),
    open: push((_) => AppRoutes.backup),
  ),
  BarSurface(
    'About',
    'route AppRoutes.about',
    shows: find.byType(AboutScreen),
    open: push((_) => AppRoutes.about),
  ),
  BarSurface(
    'Address lookup check (debug builds)',
    'route AppRoutes.addressLookupCheck',
    shows: find.byType(AddressLookupCheckScreen),
    open: (tester, w) async {
      w.app.debugChecks = true;
      await push((_) => AppRoutes.addressLookupCheck)(tester, w);
    },
  ),
  BarSurface(
    'Reminders',
    'route AppRoutes.reminders',
    shows: find.byType(RemindersScreen),
    open: push((_) => AppRoutes.reminders),
  ),
  BarSurface(
    'Add property',
    'route AppRoutes.newProperty',
    shows: find.byType(PropertyFormScreen),
    open: push((_) => AppRoutes.newProperty),
  ),
  BarSurface(
    'Property details',
    "route '/properties/:propertyId'",
    shows: find.byType(PropertyDetailsScreen),
    open: push((w) => AppRoutes.propertyDetails(w.property.id)),
  ),
  BarSurface(
    'Edit property with two owner cards and two accounts',
    "route '/properties/:propertyId/edit'",
    shows: find.text('John Doe'),
    open: push((w) => AppRoutes.editProperty(w.property.id)),
  ),
  // S04-44 AC9 (2026-12-05): the property form with Jane Doe's box
  // "Mailing address is the property's address" checked, so her card's
  // address fields are read only and follow the physical address. `shows`
  // is the checked box, which only the full form has.
  BarSurface(
    "Edit property with an owner card's box checked",
    "route '/properties/:propertyId/edit'",
    // The owner card's box by its key, checked (S04-49 AC4, observation 91,
    // 2026-12-05): not any checked CheckboxListTile, which the plan
    // wizard's activities step also shows.
    shows: find.byWidgetPredicate(
      (widget) =>
          widget is CheckboxListTile &&
          widget.key == const ValueKey('owner-at-property') &&
          widget.value == true,
    ),
    open: pushThenTap(
      (w) => AppRoutes.editProperty(w.property.id),
      (_) => find.byKey(const ValueKey('owner-at-property')).first,
    ),
  ),
  BarSurface(
    'Place on map',
    "route '/properties/:propertyId/place-on-map'",
    shows: find.byType(PlaceOnMapScreen),
    open: push((w) => AppRoutes.placeOnMap(w.property.id)),
  ),
  BarSurface(
    'Map icons',
    "route '/properties/:propertyId/map-icons'",
    shows: find.byType(MapIconsScreen),
    open: push((w) => AppRoutes.mapIcons(w.property.id)),
  ),
  BarSurface(
    "Map icons: a symbol's pictures",
    "route '/properties/:propertyId/map-icons' > ':symbol'",
    shows: find.byType(MapIconPickerScreen),
    open: push(
      (w) => AppRoutes.mapIconPicker(w.property.id, MapSymbol.values.first),
    ),
  ),
  // S07-5 AC2, AC3, AC6, AC10: "Species", its box and the forms' picker.
  BarSurface(
    'Species',
    "route '/properties/:propertyId/species'",
    shows: find.byType(SpeciesScreen),
    open: push((w) => AppRoutes.species(w.property.id)),
  ),
  BarSurface(
    'Add a species',
    'dialog core/widgets/species_box.dart showSpeciesBox',
    shows: find.byKey(const ValueKey('species-box-name')),
    open: pushThenTap(
      (w) => AppRoutes.species(w.property.id),
      (_) => find.byKey(const ValueKey('species-add-button')),
    ),
  ),
  BarSurface(
    'The species picker, with "More species" open',
    'page core/widgets/species_picker.dart SpeciesPicker.open',
    shows: find.byKey(const ValueKey('species-more-mule_deer')),
    open: (tester, w) async {
      await w.pump(tester);
      unawaited(
        SpeciesPicker.open(
          tester.element(find.byType(HomeScreen)),
          propertyId: w.property.id,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('species-more')));
      await tester.pumpAndSettle();
      // S07-30 (2026-12-21): the groups start closed; open the deer's,
      // scrolled into view first on the smallest screens.
      final deer = find.byKey(const ValueKey('species-more-group-deer'));
      await tester.ensureVisible(deer);
      await tester.pumpAndSettle();
      await tester.tap(deer);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('species-more-mule_deer')),
      );
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    'Repeating chores',
    "route '/properties/:propertyId/chores'",
    shows: find.byType(ChoresScreen),
    open: push((w) => AppRoutes.chores(w.property.id)),
  ),
  BarSurface(
    'A new chore',
    "route '/properties/:propertyId/chores' > 'new'",
    shows: find.byType(ChoreEditorScreen),
    open: push((w) => AppRoutes.newChore(w.property.id)),
  ),
  BarSurface(
    'A chore',
    "route '/properties/:propertyId/chores' > ':choreId'",
    shows: find.byType(ChoreEditorScreen),
    open: push((w) => AppRoutes.editChore(w.property.id, w.chore.id)),
  ),
  BarSurface(
    'Import a plan: step 1',
    "route '/properties/:propertyId/import'",
    shows: find.byType(ImportWizardScreen),
    open: (tester, w) async {
      await w.app.setLastProperty(w.other.id);
      await push((w) => AppRoutes.importPlan(w.other.id))(tester, w);
    },
  ),
  // S06-7 AC1 (2026-12-08): the report screen for the year, its review
  // built once the year's report is worked out ("Export CSV" is after the
  // review since S06-8, so it isn't built at first).
  BarSurface(
    'Annual report',
    "route '/properties/:propertyId/annual-report'",
    shows: find.text(beforeYouBuildTitle),
    open: push((w) => AppRoutes.annualReport(w.property.id, 2026)),
  ),
  // S06-9 AC8 (2026-12-10): an item's editor, its Save built once the
  // year's report is worked out.
  BarSurface(
    'Annual report: an item\'s editor',
    "route '/properties/:propertyId/annual-report' > 'items/:itemKey'",
    shows: find.byKey(const ValueKey('item-editor-save')),
    open: push(
      (w) => AppRoutes.reportItem(
        w.property.id,
        2026,
        'habitat.prescribed_burning',
      ),
    ),
  ),
  // S10-6 (2026-12-22): what "Add details" opens.
  BarSurface(
    'Annual report: missing details',
    "route '/properties/:propertyId/annual-report' > 'missing-details'",
    shows: find.byKey(const ValueKey('missing-details')),
    open: (tester, w) async {
      // Enough plantings to fill the page, and the food plots' setup.
      final (_, practices) = await w.app.addPlan(
        w.other.id,
        practices: foodPlotPractices,
      );
      for (var i = 0; i < 12; i++) {
        await w.app.logWork(
          propertyId: w.other.id,
          practice: practices[i % 2],
          date: DateTime.utc(2026, 3, 1 + i),
          amount: 2,
        );
      }
      await push((w) => AppRoutes.missingDetails(w.other.id, 2026))(tester, w);
    },
  ),
  // S13-5 (2026-12-23): what "Choose places" opens.
  BarSurface(
    'Annual report: choose places',
    "route '/properties/:propertyId/annual-report' > 'not-on-map'",
    shows: find.byKey(const ValueKey('entries-off-map')),
    open: (tester, w) async {
      // Enough plantings to fill the page, none with a place.
      final (_, practices) = await w.app.addPlan(
        w.other.id,
        practices: foodPlotPractices,
      );
      for (var i = 0; i < 12; i++) {
        await w.app.logWork(
          propertyId: w.other.id,
          practice: practices[i % 2],
          date: DateTime.utc(2026, 3, 1 + i),
          amount: 2,
        );
      }
      await push((w) => AppRoutes.entriesOffMap(w.other.id, 2026))(tester, w);
    },
  ),
  BarSurface(
    'Plan',
    "route '/properties/:propertyId/plan'",
    shows: find.byType(PlanScreen),
    open: push((w) => AppRoutes.plan(w.property.id)),
  ),
  for (var step = 1; step <= 5; step++)
    BarSurface(
      'Edit plan: step $step',
      "route '/properties/:propertyId/plan' > 'edit'",
      shows: find.byType(ImportWizardScreen),
      open: editPlanStep(step),
    ),
  BarSurface(
    'Edit plan: Add from catalog',
    "route 'catalog'",
    shows: find.byType(CatalogPickerScreen),
    open: push(
      (w) => AppRoutes.importCatalog(
        w.property.id,
        Activity.habitatControl,
        mode: WizardMode.editPlan,
      ),
    ),
  ),
  // S14-4 (2026-12-23): what "Review them" opens under a read plan.
  BarSurface(
    'From your plan: what an attached plan says',
    "route 'reading/:documentId'",
    shows: find.descendant(
      of: find.byType(PlanReadingScreen),
      matching: find.byType(CheckboxListTile),
    ),
    open: (tester, w) async {
      final draft = await w.app.plans.getOrCreateDraft(w.other.id);
      await w.app.importService.attachFiles(draft.id, [
        pickedFile('My plan.docx'),
      ]);
      final file = (await w.app.planDocuments.documentsFor(draft.id)).single;
      await w.photos.pump(tester, more: readsWordAs(filledPlanDocx(ranchPlan)));
      await pushTo(tester, AppRoutes.planReading(w.other.id, file.id));
    },
  ),
  BarSurface(
    'Edit plan: a new practice',
    "route 'practices/new'",
    // The form's fields, not only the screen: pushed with no plan changes
    // open, the screen says "These plan changes are no longer open."
    // (QA round 14, observation 50).
    shows: find.descendant(
      of: find.byType(PracticeEditorScreen),
      matching: find.byType(TextFormField),
    ),
    open: (tester, w) async {
      await editPlanStep(4)(tester, w);
      await reveal(tester, find.text('Add custom practice'));
      await tapVisible(tester, find.text('Add custom practice').first);
    },
  ),
  BarSurface(
    'Edit plan: the practice editor',
    "route 'practices/:practiceId'",
    shows: find.byType(PracticeEditorScreen),
    open: (tester, w) async {
      await editPlanStep(4)(tester, w);
      await tapVisible(tester, find.text(w.practices.first.description));
    },
  ),
  BarSurface(
    'Log work: pick a practice',
    'route AppRoutes.logPick',
    shows: find.byType(PickPracticeScreen),
    open: push((_) => AppRoutes.logPick),
  ),
  BarSurface(
    'Log work: unplanned work',
    'route AppRoutes.logUnplanned',
    shows: find.byType(UnplannedActivityScreen),
    open: push((_) => AppRoutes.logUnplanned),
  ),
  BarSurface(
    'Log work: the entry form',
    "route '/log/new'",
    shows: find.byType(EntryFormScreen),
    open: push((w) => AppRoutes.logPractice(w.practices.first.practiceKey)),
  ),
  BarSurface(
    'Agenda',
    'route AppRoutes.schedule',
    shows: find.byType(AgendaScreen),
    open: push((_) => AppRoutes.schedule),
  ),
  BarSurface(
    'An entry with photos, receipts and two places',
    "route '/log/:entryId'",
    shows: find.byType(EntryScreen),
    open: push((w) => AppRoutes.entry(w.entry.id)),
  ),
  BarSurface(
    'Edit entry with photos and receipts',
    "route '/log/:entryId/edit'",
    shows: find.byType(EditEntryScreen),
    open: push((w) => AppRoutes.editEntry(w.entry.id)),
  ),
  BarSurface(
    "An entry's photo",
    "route '/log/:entryId/photos/:photoId'",
    shows: find.byType(PhotoViewerScreen),
    open: push((w) => AppRoutes.entryPhoto(w.entry.id, w.entryPhotos[1].id)),
  ),
  BarSurface(
    "A feature's photo",
    "route '/map-features/:featureId/photos/:photoId'",
    shows: find.byType(PhotoViewerScreen),
    open: push(
      (w) => AppRoutes.featurePhoto(w.feature.id, w.featurePhotos.first.id),
    ),
  ),
  BarSurface(
    "A form's photo",
    'route AppRoutes.formPhotoPath',
    shows: find.byType(PhotoViewerScreen),
    open: pushThenTap(
      (w) => AppRoutes.editEntry(w.entry.id),
      (w) => thumbnail(w.entryPhotos.first.id),
    ),
  ),

  // Pages pushed with Navigator, and the restore's own app.
  BarSurface(
    'County picker',
    'page core/widgets/county_picker_screen.dart CountyPickerScreen.open',
    shows: find.byType(CountyPickerScreen),
    open: pushThenTap(
      (_) => AppRoutes.newProperty,
      (_) => find.byKey(const ValueKey('county-field')),
    ),
  ),
  BarSurface(
    'Location on map',
    'page features/log/map_location_picker.dart chooseMapLocations',
    shows: find.byType(MapLocationPickerScreen),
    // S12-2: unplanned work, since a practice with places of its own has
    // the list below instead.
    open: pushThenTap(
      (_) => AppRoutes.logUnplannedWork(Activity.habitatControl),
      (_) => find.byKey(const ValueKey('location-on-map')),
    ),
  ),
  // S12-2: the places that give an amount.
  BarSurface(
    'Choose the places worked',
    'page features/log/place_picker.dart choosePlaces',
    shows: find.byType(PlacePickerScreen),
    open: pushThenTap(
      (w) => AppRoutes.logPractice(w.practices.first.practiceKey),
      (_) => find.byKey(const ValueKey('places-row')),
    ),
  ),
  BarSurface(
    'Licenses',
    'page features/settings/about_screen.dart AboutScreen._openLicenses',
    shows: find.byType(LicensePage),
    open: (tester, w) async {
      addTearDown(() => rootBundle.evict(materialDesignIconsLicenseAsset));
      // The fonts' license too (S06-10): a load cached by an earlier test
      // never finishes in the next.
      addTearDown(() => rootBundle.evict(liberationFontsLicenseAsset));
      // The page tap lets it pump; it doesn't settle while it gathers.
      await push((_) => AppRoutes.about)(tester, w);
      final row = find.byKey(const ValueKey('about-licenses'));
      await reveal(tester, row);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      // The page gathers its entries off the test's fake clock.
      final gathering = find.descendant(
        of: find.byType(LicensePage),
        matching: find.byType(CircularProgressIndicator),
      );
      await tester.pump();
      for (var i = 0; i < 40 && gathering.evaluate().isNotEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      expect(gathering, findsNothing);
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    "The restore couldn't finish",
    'page features/settings/restore_recovery_screen.dart '
        'RestoreRecoveryApp.build',
    shows: find.byType(RestoreRecoveryScreen),
    open: (tester, w) async {
      await tester.pumpWidget(
        RestoreRecoveryApp(
          recovery: const RestoreRecovery(RecoveryResult.stuck, 'disk error'),
          onTryAgain: () async {},
          onContinue: () {},
          shareSheet: w.app.shareSheet,
          appFolder: () async => throw UnsupportedError('no folder'),
          title: appTitle,
          theme: lightTheme,
          darkTheme: darkTheme,
        ),
      );
      await tester.pumpAndSettle();
    },
  ),

  // Modal bottom sheets.
  BarSurface(
    'Add photos',
    'sheet core/widgets/add_photos_sheet.dart showAddPhotosSheet',
    shows: find.byType(AddPhotosSheet),
    open: pushThenTap(
      (w) => AppRoutes.editEntry(w.entry.id),
      (_) => find.widgetWithText(OutlinedButton, 'Add photos'),
    ),
  ),
  // S08-6 (2026-12-21): a "Source" link's citation sheet, from the 3-of-7
  // card on Home.
  BarSurface(
    'A source\'s citation',
    'sheet core/widgets/advice_view.dart showSourceSheet',
    shows: find.byKey(const ValueKey('source-sheet')),
    open: (tester, w) async {
      await w.pump(tester);
      final link = find.descendant(
        of: find.byKey(const ValueKey('three-of-seven')),
        matching: find.text(sourceLinkLabel),
      );
      await reveal(tester, link);
      await tapVisible(tester, link);
    },
  ),
  BarSurface(
    'Learn more',
    'sheet core/widgets/learn_more.dart showLearnMore',
    shows: find.byType(BottomSheet),
    open: pushThenTap(
      (w) => AppRoutes.importCatalog(
        w.property.id,
        Activity.habitatControl,
        mode: WizardMode.editPlan,
      ),
      (_) => find
          .byWidgetPredicate(
            (widget) =>
                widget is IconButton &&
                (widget.tooltip?.startsWith('Learn more about') ?? false),
          )
          .first,
    ),
  ),
  BarSurface(
    'Plan files',
    'sheet core/widgets/plan_files.dart viewPlanDocuments',
    shows: find.byType(BottomSheet),
    open: pushThenTap(
      (w) => AppRoutes.plan(w.property.id),
      (_) => find.widgetWithText(TextButton, 'View files'),
    ),
  ),
  BarSurface(
    'Switch property',
    'sheet core/widgets/property_switcher_sheet.dart showPropertySwitcher',
    shows: find.byType(PropertySwitcherSheet),
    open: (tester, w) async {
      await w.pump(tester);
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    'Places on the map (an entry at several)',
    'sheet features/log/entry_screen.dart _showPlaces',
    shows: find.byType(BottomSheet),
    open: pushThenTap(
      (w) => AppRoutes.entry(w.entry.id),
      (_) => find.byKey(const ValueKey('entry-location-on-map')),
    ),
  ),
  // S07-7 AC4, AC13: the choice "Add counts or a harvest record" opens.
  BarSurface(
    'Add counts or a harvest record',
    'sheet features/log/census/kind_choice_sheet.dart showKindChoice',
    shows: find.byType(KindChoiceSheet),
    open: pushThenTap(
      (_) => AppRoutes.logUnplannedWork(Activity.census),
      (_) => find.byKey(const ValueKey('census-add-row')),
    ),
  ),
  // S10-4: a question with more options than fit as chips, here the hog
  // control's once its practice is the catalog's predator work.
  BarSurface(
    "A job question's checklist",
    'sheet features/log/detail_questions.dart showDetailChecklist',
    shows: find.byType(DetailChecklistSheet),
    open: (tester, w) async {
      final hogs = w.practices.firstWhere(
        (p) => p.description == 'Feral hog control',
      );
      await (w.app.db.update(
        w.app.db.plannedPractices,
      )..where((p) => p.id.equals(hogs.id))).write(
        const PlannedPracticesCompanion(
          catalogKey: Value('predator_management'),
        ),
      );
      await pushThenTap(
        (_) => AppRoutes.logPractice(hogs.practiceKey),
        (_) => find.byKey(const ValueKey('detail-predator.species-row')),
      )(tester, w);
    },
  ),
  // S07-8 AC3: the count's route picker opens from "Route".
  BarSurface(
    "A count's route",
    'sheet features/log/census/route_field.dart showRoutePicker',
    shows: find.byType(RoutePickerSheet),
    open: pushThenTap(
      (w) => AppRoutes.logPractice(
        w.practices
            .firstWhere((p) => p.description == 'Spotlight counts')
            .practiceKey,
      ),
      (_) => find.byKey(const ValueKey('count-route-field')),
    ),
  ),
  // S07-9 AC2, AC16: the tally, opened as the user opens it: "Start
  // counting" on a new count's form.
  BarSurface(
    'The tally',
    "route '/log/:entryId/tally'",
    shows: find.byType(TallyScreen),
    open: pushThenTap(
      (w) => AppRoutes.logPractice(
        w.practices
            .firstWhere((p) => p.description == 'Spotlight counts')
            .practiceKey,
      ),
      (_) => find.byKey(const ValueKey('count-start-counting')),
    ),
  ),
  // S17-6: the box screen, on a saved round and from a box's sheet on the
  // map.
  BarSurface(
    'A nest box check, box by box',
    "route '/log/:entryId/boxes'",
    shows: find.byType(BoxCard),
    open: (tester, w) async {
      await _addBox(w);
      final round = await w.app.logWork(
        propertyId: w.property.id,
        practice: w.practices.firstWhere((p) => p.activity == Activity.census),
        date: DateTime.utc(2026, 3, 20),
      );
      await push((_) => AppRoutes.checkBoxes(round.id))(tester, w);
    },
  ),
  BarSurface(
    'Check this box',
    'route AppRoutes.checkBoxPath',
    shows: find.byType(BoxCard),
    open: (tester, w) async {
      final box = await _addBox(w);
      await push((w) => AppRoutes.checkBox(w.property.id, box))(tester, w);
    },
  ),
  BarSurface(
    'Add to the map',
    'sheet features/map/add_sheet.dart showAddToMapSheet',
    shows: find.byType(AddToMapSheet),
    open: (tester, w) async {
      await _openMap(tester, w);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    'Property boundary: Save',
    'sheet features/map/boundary_sheet.dart showBoundaryFinishSheet',
    shows: find.byType(BoundaryFinishSheet),
    open: (tester, w) async {
      await _openMap(tester, w);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Property boundary'));
      for (final point in [
        gp(30.00, -98.00),
        gp(30.00, -97.99),
        gp(30.01, -97.99),
        gp(30.01, -98.00),
      ]) {
        w.map.surface.tap(point);
        await tester.pump();
      }
      await tapVisible(
        tester,
        find.ancestor(
          of: find.descendant(
            of: find.byKey(const ValueKey('drawing-bar')),
            matching: find.text('Finish'),
          ),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
    },
  ),
  BarSurface(
    'Property boundary',
    'sheet features/map/boundary_sheet.dart showBoundarySheet',
    shows: find.byType(BoundarySheet),
    open: (tester, w) async {
      await w.app.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        [
          toGeoJson(
            AreaGeometry.ring([
              gp(30.70, -98.70),
              gp(30.70, -98.60),
              gp(30.80, -98.60),
              gp(30.80, -98.70),
            ]),
          ),
          w.property.id,
        ],
      );
      await _openMap(tester, w);
      w.map.surface.tapBoundary();
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    "A map feature's sheet, pulled up",
    'sheet features/map/feature_sheet.dart showFeatureSheet',
    shows: find.byType(FeatureSheet),
    open: (tester, w) async {
      await _openMap(tester, w);
      w.map.surface.tapFeature(w.feature.id);
      await tester.pumpAndSettle();
      await tester.fling(
        find.text('North feeder').last,
        const Offset(0, -500),
        2000,
      );
      await tester.pumpAndSettle();
    },
  ),
  // S05-6 AC8: "Where it's been", over a feature's sheet, with North
  // feeder's place from the beginning, a move on Mar 3, 2024 and a
  // replaced row of that date, so each kind of row and its buttons show.
  BarSurface(
    "A map feature's \"Where it's been\", scrolled to its end",
    'sheet features/map/places_sheet.dart showPlacesSheet',
    shows: find.byType(PlacesSheet),
    open: (tester, w) async {
      final moved = toGeoJson(PointGeometry(gp(30.76, -98.69)));
      for (final (id, created) in [
        ('guard-replaced', '2026-03-14T11:00:00.000Z'),
        ('guard-moved', '2026-03-15T11:00:00.000Z'),
      ]) {
        await w.map.rawPlacement(
          id,
          w.property.id,
          w.feature.id,
          from: '2024-03-03',
          shape: moved,
          createdAt: created,
        );
      }
      await w.map.features.deriveGeometry(w.feature.id);
      await _openMap(tester, w);
      w.map.surface.tapFeature(w.feature.id);
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('feature-sheet-where-its-been'));
      await tester.scrollUntilVisible(
        button,
        100,
        scrollable: find
            .descendant(
              of: find.byType(FeatureSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.fling(
        find.byKey(const ValueKey('places-title')),
        const Offset(0, -500),
        2000,
      );
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    'Filters',
    'sheet features/map/filters_sheet.dart showMapFiltersSheet',
    shows: find.byType(MapFiltersSheet),
    open: (tester, w) async {
      await _openMap(tester, w);
      // "Layers" (S09-1, M4), which holds the filters.
      await tester.tap(find.byKey(const ValueKey('map-layers')));
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    "A marker's sheet on the overview (two properties at one marker)",
    'sheet features/map/overview_sheet.dart showOverviewMarkerSheet',
    // Changed by QA on 2026-12-05 (round 21, observation 82): the sheet's
    // type alone also matches its empty and loading state; its rows' "Open
    // map" buttons are only on the full sheet.
    shows: find.descendant(
      of: find.byType(OverviewMarkerSheet),
      matching: find.widgetWithText(FilledButton, OverviewTexts.openMap),
    ),
    open: (tester, w) async {
      // Both properties a few meters apart: one marker, two rows and
      // "Zoom in" (S04-15 AC6).
      await w.app.properties.setMapPoint(w.property.id, gp(30.7500, -98.6700));
      await w.app.properties.setMapPoint(w.other.id, gp(30.7501, -98.6701));
      await _openMap(tester, w);
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('switcher-all-properties')));
      await tester.pumpAndSettle();
      w.map.surface.tapProperty(
        w.map.surface.scene.properties.single.propertyId,
      );
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    '"Not on the map" on the overview (two properties with no point)',
    'sheet features/map/not_on_map_sheet.dart showNotOnMapSheet',
    // Changed by QA on 2026-12-05 (round 21, observation 82): the sheet's
    // type alone also matches its empty and loading state; its rows'
    // "Place on map" buttons are only on the full sheet.
    shows: find.descendant(
      of: find.byType(NotOnMapSheet),
      matching: find.widgetWithText(FilledButton, 'Place on map'),
    ),
    open: (tester, w) async {
      // Neither property placed: the card's "Show" lists both (S04-16 AC3).
      for (final id in [w.property.id, w.other.id]) {
        await (w.app.db.update(
          w.app.db.properties,
        )..where((row) => row.id.equals(id))).write(
          const PropertiesCompanion(
            boundary: Value(null),
            mapPoint: Value(null),
            addressPoint: Value(null),
          ),
        );
      }
      await _openMap(tester, w);
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('switcher-all-properties')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('overview-not-on-map-show')));
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    '"Map layers" on the overview (S04-45)',
    'sheet features/map/map_layers_sheet.dart showMapLayersSheet',
    // Its switch, not the sheet's type alone (S04-45 AC1).
    shows: find.descendant(
      of: find.byType(MapLayersSheet),
      matching: find.widgetWithText(SwitchListTile, MapLayersTexts.countyLines),
    ),
    open: (tester, w) async {
      await _openMap(tester, w);
      await tester.tap(find.byType(PropertyTitle).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('switcher-all-properties')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(MapLayersTexts.title));
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    "The property marker's sheet on its own map (S04-18)",
    'sheet features/map/property_marker_sheet.dart showPropertyMarkerSheet',
    // Its "Place on map" button is only on the full sheet, not on its
    // loading or closing state (observation 50).
    shows: find.descendant(
      of: find.byType(PropertyMarkerSheet),
      matching: find.widgetWithText(FilledButton, 'Place on map'),
    ),
    open: (tester, w) async {
      // A placed point and no boundary: the marker shows (S04-4 AC3).
      await w.app.properties.setMapPoint(w.property.id, gp(30.7500, -98.6700));
      await _openMap(tester, w);
      w.map.surface.tapProperty(w.property.id);
      await tester.pumpAndSettle();
    },
  ),
  BarSurface(
    'Property details: add a document',
    'sheet features/properties/property_documents_section.dart '
        'PropertyDocumentsSection._add',
    shows: find.byType(BottomSheet),
    open: pushThenTap(
      (w) => AppRoutes.propertyDetails(w.property.id),
      (_) => find.widgetWithText(OutlinedButton, 'Add document'),
    ),
  ),

  // Dialogs. One is opened as AC1 asks; showDialog keeps the others clear.
  BarSurface(
    'Remove B.pdf?',
    'dialog features/import/attach_step.dart _AttachStepState._confirm',
    shows: find.byType(AlertDialog),
    open: (tester, w) async {
      await editPlanStep(1)(tester, w);
      await reveal(tester, find.text('B.pdf'));
      await fileOption(tester, 'B.pdf', 'Remove');
      expect(find.text('Remove B.pdf?'), findsOneWidget);
    },
  ),
  BarSurface(
    'Caption',
    'dialog features/photos/caption_dialog.dart showCaptionDialog',
    shows: find.byType(AlertDialog),
    open: (tester, w) async {
      await push((w) => AppRoutes.entryPhoto(w.entry.id, w.entryPhotos[1].id))(
        tester,
        w,
      );
      await tapVisible(tester, find.byTooltip('Edit caption'));
    },
  ),
  for (final key in [
    'dialog core/map/saved_imagery_section.dart '
        '_SavedImagerySectionState._clear',
    'dialog core/map/saved_imagery_section.dart '
        '_SavedImagerySectionState._save',
    'dialog core/widgets/discard_edit.dart confirmAndDiscardEdit',
    'dialog core/widgets/discard_edit.dart askDiscardUnchangedEdit',
    'dialog core/widgets/discard_guard.dart askDiscardChanges',
    'dialog core/widgets/documents_section.dart '
        'DocumentsSection._confirmRemove',
    'dialog features/import/activities_step.dart _ActivitiesStepState._toggle',
    'dialog features/import/import_wizard_screen.dart '
        '_ImportWizardState._discard',
    'dialog features/import/new_version_dialog.dart showNewVersionDialog',
    // S14-4 (2026-12-23): "Add these activities too?".
    'dialog features/import/plan_reading_screen.dart '
        '_ReadingFormState._askActivities',
    'dialog features/import/practice_editor_screen.dart '
        '_PracticeFormState._delete',
    'dialog features/log/entry_form_screen.dart _EntryFormState._confirmLeave',
    'dialog features/log/entry_screen.dart _EntryScreenState._delete',
    // S05-8 AC8 (2026-12-06): "Delete boundary"'s box, "Delete the property
    // boundary?" on today's map and "Change the 2023 map?" on a past year
    // (`BoundaryDeleteDialog`), replaced `confirmDeleteBoundary`.
    'dialog features/map/boundary_sheet.dart _BoundarySheetState._delete',
    'dialog features/map/boundary_sheet.dart useBoundaryAcres',
    'dialog features/map/boundary_sheet.dart useBoundaryAcres #2',
    // S05-11 AC9: a past year's "Add to the 2023 map?"
    // (`FeatureYearAddDialog`), asked by the feature form's Save.
    'dialog features/map/feature_form_screen.dart '
        '_FeatureFormState._askYearAdd',
    'dialog features/map/feature_sheet.dart _FeatureSheetState._delete',
    // S05-5 AC7: "Remove Feeder 4?" and "Put Feeder 4 back on the map?".
    'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
    'dialog features/map/feature_sheet.dart _FeatureSheetState._back',
    'dialog features/map/map_screen.dart _PropertyMapState._confirmDiscard',
    // S15-1: "Discard this drawing?" outside the Map tab.
    'dialog features/map/draw_screen.dart _DrawScreenState._confirmDiscard',
    'dialog features/map/map_screen.dart _PropertyMapState._confirmMove',
    // S05-4 AC9: "Edit shape"'s Save box, "Save the new shape of …?".
    'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
    // S05-8 AC8: the boundary's Save box, "Save the new property
    // boundary?" on today's map and "Change the 2023 map?" on a past year
    // (`BoundarySaveDialog`).
    'dialog features/map/map_screen.dart _PropertyMapState._saveBoundaryEdit',
    // S05-8 AC8: "Draw boundary"'s "Add to the 2023 map?" on a past year
    // with none (`BoundaryYearAddDialog`).
    'dialog features/map/map_screen.dart _PropertyMapState._saveBoundary',
    // S05-20 AC8: before a map tool's unsaved work is dropped, "Discard
    // your drawing on Home Ranch?" and the other tools' titles.
    'dialog features/map/map_screen.dart _PropertyMapState._askDiscardTool',
    'dialog features/photos/photo_viewer_screen.dart '
        '_PhotoViewerScreenState._delete',
    'dialog features/schedule/chore_editor.dart _ChoreFormState._delete',
    // S07-6 AC10: "Delete this measurement?".
    'dialog features/map/measurement_editor.dart _MeasurementFormState._delete',
    // S07-9 AC16: the tally's "Finish this count?" and "Set the count".
    'dialog features/log/census/tally_screen.dart _TallyScreenState._finish',
    'dialog features/log/census/tally_screen.dart _TallyScreenState._setCount',
    'dialog features/settings/backup_screen.dart _BackupScreenState._confirm',
    // S06-13 AC7 (2026-12-10): "Stop building the PDF?", asked before the
    // report screen is left while a build runs (D43).
    'dialog features/reports/build_progress.dart askStopBuilding',
    // S06-13 AC6 (2026-12-10): "Delete this PDF?" on a built report.
    'dialog features/reports/built_reports.dart askDeletePdf',
    // D07-7 (2026-12-21): a failed build's "Details" and "Copy details".
    'dialog features/reports/build_failure_dialog.dart showBuildFailureDetails',
  ])
    BarSurface(key, key, clearBy: showDialogSafeArea),
  // S05-10 AC9: a past year's and a date's boxes. They are shown by the
  // same two showDialog calls as today's (`MovePointDialog`,
  // `ShapeChangeDialog`), so they share those keys; a row each names them.
  for (final (name, key) in [
    (
      '"Change the 2023 map?" after "Move" on a past year (S05-10 AC1)',
      'dialog features/map/map_screen.dart _PropertyMapState._confirmMove',
    ),
    (
      '"Change the 2023 map?" after "Edit shape"\'s Save on a past year '
          '(S05-10 AC6)',
      'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
    ),
    (
      '"Move Feeder 4 here?" with "Fix position" alone, on a date (S05-10 '
          'AC8)',
      'dialog features/map/map_screen.dart _PropertyMapState._confirmMove',
    ),
    (
      '"Save the new shape of Food plot 2?" with "Fix the outline" alone, '
          'on a date (S05-10 AC8)',
      'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
    ),
    // S05-14 AC7: "Remove" and "It's back" on a past year and on a date.
    // The boxes are shown by the same two showDialog calls as today's
    // (`RemoveFeatureDialog`, `BackDialog`), so they share those keys.
    (
      '"Change the 2023 map?" from "Remove" on a past year, with "It '
          'wasn\'t there yet", "No longer there" and "Delete" (S05-14 AC1)',
      'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
    ),
    (
      '"Remove Feeder 4?" on a date, with the maps that change (S05-14 AC4)',
      'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
    ),
    (
      '"Put Feeder 4 back on the map?" on a past year and on a date '
          '(S05-14 AC5)',
      'dialog features/map/feature_sheet.dart _FeatureSheetState._back',
    ),
    // S05-6 AC8: the boxes of a "Move" or an "Edit shape" started from
    // "Where it's been": "Fix position" (or "Fix the outline") alone, and
    // "Add an earlier place"'s "It moved later" (or "It changed later")
    // alone. The same two showDialog calls show them, so they share those
    // keys. Its "Change date" is Flutter's date picker (no row).
    (
      '"Move Feeder 4 here?" with "Fix position" alone, started from "Where '
          'it\'s been" (S05-6 AC4)',
      'dialog features/map/map_screen.dart _PropertyMapState._confirmMove',
    ),
    (
      '"Save the new shape of Food plot 2?" with "Fix the outline" alone, '
          'started from "Where it\'s been" (S05-6 AC4)',
      'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
    ),
    (
      '"Move Feeder 4 here?" with "It moved later" alone, for "Add an '
          'earlier place" (S05-6 AC2)',
      'dialog features/map/map_screen.dart _PropertyMapState._confirmMove',
    ),
    (
      '"Save the new shape of Food plot 2?" with "It changed later" alone, '
          'for "Add an earlier place" (S05-6 AC2)',
      'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
    ),
  ])
    BarSurface(name, key, clearBy: showDialogSafeArea),
];
