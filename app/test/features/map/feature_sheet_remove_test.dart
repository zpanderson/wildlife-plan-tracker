// S05-5: "Remove" with "No longer there" or "Delete", and "It's back", on
// today's map and with the current year chosen in "Filters" (AC1 to AC3,
// AC5 to AC8, AC10; design 6.1, 6.10 and 6.11). With the fake surface; the
// features were added on May 1, 2026 and today is Dec 5, 2026.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart'
    show formatDate;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart' show preparedPhoto;
import '../../support/place_write_fakes.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show appBarText, practiceFields;

final feederAt = gp(30.751, -98.675);
final feeder9At = gp(30.741, -98.665);

/// Home Ranch, current, beside Creek Place, with:
/// - Feeder 4 (from Mar 1, 2025), added on May 1, 2026, with a photo and
///   entries naming it on Jun 1, 2025, Jun 1, 2026 and Nov 25, 2026;
/// - Feeder 9, from Mar 1, 2025, taken down on Jun 2, 2026 (this year),
///   added on May 1, 2026.
///
/// Today is Dec 5, 2026.
class RemoveRanch {
  RemoveRanch._(this.map, this.home, this.creek, this.ids, this.entries);

  final FeatureTestApp map;
  final Property home;
  final Property creek;
  final Map<String, String> ids;

  /// The entries naming Feeder 4, by date.
  final List<LogEntry> entries;

  String get feeder4 => ids['Feeder 4']!;
  String get feeder9 => ids['Feeder 9']!;

  AppDatabase get db => map.db;

  late final photos = PhotoRepository(
    map.db,
    clock: map.app.clock,
    currentUserId: () async => 'local:test-user',
  );

  static Future<RemoveRanch> make() async {
    final map = FeatureTestApp(now: DateTime.utc(2026, 5, 1, 15));
    final home = await map.property('Home Ranch');
    final creek = await map.app.addProperty('Creek Place');
    final (_, practices) = await map.app.addPlan(
      home.id,
      startYear: 2023,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
    final ids = <String, String>{};
    final march2025 = DateTime.utc(2025, 3, 1);
    for (final (name, at) in [
      ('Feeder 4', feederAt),
      ('Feeder 9', feeder9At),
    ]) {
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: name,
          geometry: toGeoJson(PointGeometry(at)),
          activity: Activity.supplementalFood,
        ),
        since: march2025,
      );
      ids[name] = stored.id;
    }
    map.app.now = DateTime.utc(2026, 12, 5, 15);
    await map.rawPlacement(
      'p9-gone',
      home.id,
      ids['Feeder 9']!,
      from: '2026-06-02',
      createdAt: '2026-06-02T15:00:00.000Z',
    );
    await map.features.deriveGeometry(ids['Feeder 9']!);
    final entries = <LogEntry>[];
    for (final date in [
      DateTime.utc(2025, 6, 1),
      DateTime.utc(2026, 6, 1),
      DateTime.utc(2026, 11, 25),
    ]) {
      final entry = await map.app.logWork(
        propertyId: home.id,
        practice: practices.first,
        date: date,
      );
      await map.links.setFeatures(entry.id, [ids['Feeder 4']!]);
      entries.add(entry);
    }
    final ranch = RemoveRanch._(map, home, creek, ids, entries);
    await ranch.photos.addAll([
      preparedPhoto(home.id),
    ], featureId: ids['Feeder 4']!);
    return ranch;
  }

  /// Pumps the app with [features] as the feature repository and
  /// [extra] overrides, and opens the Map tab.
  Future<void> open(
    WidgetTester tester, {
    MapFeatureRepository? features,
    List<Override> extra = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          if (features != null)
            mapFeatureRepositoryProvider.overrideWithValue(features),
          ...extra,
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
  }

  /// A feature repository whose place writes can be held or refused.
  GatedPlacesFeatures gated() => GatedPlacesFeatures(db, clock: map.app.clock);

  /// Feature [id]'s live placements as stored, as (date, shape) in date
  /// order.
  Future<List<(String?, String?)>> rows(String id) async {
    final rows = [
      for (final row in await (db.select(
        db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(id))).get())
        if (row.deletedAt == null) row,
    ];
    rows.sort(
      (a, b) => (a.effectiveFrom ?? '').compareTo(b.effectiveFrom ?? ''),
    );
    return [for (final row in rows) (row.effectiveFrom, row.geometry)];
  }

  Future<MapFeature> row(String id) =>
      (db.select(db.mapFeatures)..where((f) => f.id.equals(id))).getSingle();

  Future<List<Photo>> photoRows(String id) =>
      (db.select(db.photos)..where((p) => p.mapFeatureId.equals(id))).get();

  /// Saves the map's filter with [year] chosen and nothing else hidden.
  Future<void> chooseYear(int? year) =>
      MapFilterStore(map.app.settings)
          .save(home.id, MapFilter(year: year, onlyWithWork: false));

  Set<String> get drawn => map.surface.scene.featureIds.toSet();
}

String point(GeoPoint p) => toGeoJson(PointGeometry(p));

Finder get sheet => find.byType(FeatureSheet);
Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);
Finder get box => find.byType(AlertDialog);
Finder inBox(String text) =>
    find.descendant(of: box, matching: find.text(text));

Finder get noLongerThere =>
    find.byKey(const ValueKey('remove-no-longer-there'));
Finder get removeDelete => find.byKey(const ValueKey('remove-delete'));
Finder get removeChangeDate => find.byKey(const ValueKey('remove-change-date'));
Finder get itsBack => find.byKey(const ValueKey('feature-sheet-its-back'));
Finder get backChangeDate => find.byKey(const ValueKey('back-change-date'));
Finder get putItBack => find.byKey(const ValueKey('back-put'));
Finder get placeLine => find.byKey(const ValueKey('feature-sheet-place-line'));

/// The sheet's button [label].
Finder sheetButton(String label) => inSheet(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

/// The box's button [label].
Finder boxButton(String label) => find.ancestor(
  of: inBox(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

/// The open dialog's text button [label] ("Delete Feeder 4?"'s).
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<ButtonStyleButton>(button).onPressed != null;

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

String? adviceOf(WidgetTester tester, String key) {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
}

/// A snack bar in the Map tab's own Scaffold with [text].
Finder mapTabSnack(String text) => find.descendant(
  of: find.descendant(
    of: find.byType(MapScreen),
    matching: find.byType(SnackBar),
  ),
  matching: find.text(text),
);

/// A snack bar over the open sheet with [text] (S04-34 AC7).
Finder sheetSnack(String text) => find.descendant(
  of: find.descendant(of: sheet, matching: find.byType(SnackBar)),
  matching: find.text(text),
);

/// Opens feature [id]'s sheet.
Future<void> openSheet(WidgetTester tester, RemoveRanch r, String id) async {
  r.map.surface.tapFeature(id);
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget);
}

/// Taps the sheet's [finder], scrolled into view.
Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: inSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens feature [id]'s sheet and its "Remove Feeder 4?" box.
Future<void> openRemove(WidgetTester tester, RemoveRanch r, String id) async {
  await openSheet(tester, r, id);
  await tapInSheet(tester, sheetButton('Remove'));
  expect(box, findsOneWidget);
}

/// Scrolls [finder] into view in the box, and taps it.
Future<void> tapInBox(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// In the open date picker, enters [date] and taps OK.
Future<void> enterPickerDate(WidgetTester tester, DateTime date) async {
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  final mm = date.month.toString().padLeft(2, '0');
  final dd = date.day.toString().padLeft(2, '0');
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    '$mm/$dd/${date.year}',
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

double heightOf(WidgetTester tester, Finder finder) =>
    tester.getSize(finder).height;

/// A feature service whose `softDelete` throws [error].
class _RefusingDeletes extends FeatureService {
  _RefusingDeletes(RemoveRanch r, this.error)
    : super(db: r.db, features: r.map.features, photos: r.photos);

  final Object error;

  @override
  Future<DateTime?> softDelete(String featureId) async => throw error;
}

void main() {
  group('S05-5 AC1: "Remove" and its box', () {
    testWidgets('S05-5 AC1: the sheet\'s button reads "Remove", not '
        '"Delete", and opens "Remove Feeder 4?" with "No longer there" and '
        'its line first, then "Delete" and its line, and "Cancel"; each '
        'button at least 48 dp', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openSheet(tester, r, r.feeder4);
      expect(sheetButton('Remove'), findsOneWidget);
      expect(sheetButton('Delete'), findsNothing);
      expect(heightOf(tester, sheetButton('Remove')), greaterThanOrEqualTo(48));

      await tapInSheet(tester, sheetButton('Remove'));
      expect(inBox('Remove Feeder 4?'), findsOneWidget);
      expect(inBox('No longer there'), findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From today. It stays on earlier years' maps with its entries and "
        'photos.',
      );
      expect(inBox('Change date'), findsOneWidget);
      expect(inBox('Delete'), findsOneWidget);
      expect(
        textOf(tester, 'remove-delete-line'),
        'It was a mistake. It goes from every year.',
      );
      expect(inBox('Cancel'), findsOneWidget);
      // "No longer there" first.
      expect(
        tester.getTopLeft(noLongerThere).dy,
        lessThan(tester.getTopLeft(removeDelete).dy),
      );
      for (final label in [
        'No longer there',
        'Change date',
        'Delete',
        'Cancel',
      ]) {
        expect(
          heightOf(tester, boxButton(label)),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    testWidgets('S05-5 AC1: "Change date" offers the days after the current '
        'place began up to today, today by default, with the helper; the '
        'line then names the date chosen', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2025, 3, 2));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2026, 12, 5));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From Dec 1, 2026. It stays on earlier years' maps with its entries "
        'and photos.',
      );
    });

    testWidgets('S05-5 AC1: "Cancel" closes the box: nothing is written and '
        'the sheet stays', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, boxButton('Cancel'));
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
    });
  });

  group('S05-5 AC10: "Remove" on the day the place shown began', () {
    /// Feeder 4 moved today: a new place from Dec 5, 2026.
    Future<void> movedToday(RemoveRanch r) async {
      await r.map.rawPlacement(
        'p4-today',
        r.home.id,
        r.feeder4,
        from: '2026-12-05',
        shape: point(feeder9At),
        createdAt: '2026-12-05T15:00:00.000Z',
      );
      await r.map.features.deriveGeometry(r.feeder4);
    }

    const feederLine =
        'Feeder 4 has been here since today, so "No longer there" can be '
        'chosen from tomorrow.';
    const closing = 'To change that, use "Where it\'s been".';

    for (final year in [null, 2026]) {
      testWidgets(
        'S05-5 AC10: Feeder 4 moved today${year == null ? '' : ', '
                  'with the current year chosen'}: "No longer there" isn\'t offered; '
        'in its place "$feederLine", then once "$closing"; "Delete" is '
        'offered as before',
        (tester) async {
          final r = await RemoveRanch.make();
          await movedToday(r);
          if (year != null) await r.chooseYear(year);
          await r.open(tester);
          await openRemove(tester, r, r.feeder4);
          expect(noLongerThere, findsNothing);
          expect(removeChangeDate, findsNothing);
          expect(textOf(tester, 'remove-why-not-0'), feederLine);
          expect(textOf(tester, 'remove-why-not-1'), closing);
          expect(find.byKey(const ValueKey('remove-why-not-2')), findsNothing);
          expect(inBox(closing), findsOneWidget, reason: 'once');
          expect(
            tester
                .getTopLeft(find.byKey(const ValueKey('remove-why-not-1')))
                .dy,
            lessThan(tester.getTopLeft(removeDelete).dy),
          );
          expect(removeDelete, findsOneWidget);
          expect(
            textOf(tester, 'remove-delete-line'),
            'It was a mistake. It goes from every year.',
          );
          await tapInBox(tester, removeDelete);
          expect(inBox('Delete Feeder 4?'), findsOneWidget);
        },
      );
    }

    testWidgets('S05-5 AC10: an area added with "On the property since" '
        'today reads "Food plot 2 has had this shape since today, …"', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final plot = await r.map.features.addPlaced(
        r.home.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: 'Food plot 2',
          geometry: toGeoJson(rectangle),
        ),
        since: DateTime.utc(2026, 12, 5),
      );
      await r.open(tester);
      await openRemove(tester, r, plot.id);
      expect(inBox('Remove Food plot 2?'), findsOneWidget);
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Food plot 2 has had this shape since today, so "No longer there" '
        'can be chosen from tomorrow.',
      );
      expect(textOf(tester, 'remove-why-not-1'), closing);
    });

    testWidgets('S05-5 AC10: a place that began yesterday is offered "No '
        'longer there" from today, with no line', (tester) async {
      final r = await RemoveRanch.make();
      await r.map.rawPlacement(
        'p4-yesterday',
        r.home.id,
        r.feeder4,
        from: '2026-12-04',
        shape: point(feeder9At),
      );
      await r.map.features.deriveGeometry(r.feeder4);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      expect(noLongerThere, findsOneWidget);
      expect(find.byKey(const ValueKey('remove-why-not-0')), findsNothing);
    });
  });

  group('S05-5 AC2: "No longer there"', () {
    testWidgets('S05-5 AC2: saved with today: the feature, its entries and '
        'its photos are kept; it is off today\'s map and on the maps of the '
        'years it was there; "Feeder 4 is off the map from Dec 5, 2026." '
        'shows', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      expect(r.drawn, contains(r.feeder4));
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);

      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-12-05', null),
      ]);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
      final photos = await r.photoRows(r.feeder4);
      expect(photos, hasLength(1));
      expect(photos.single.deletedAt, isNull);
      for (final entry in r.entries) {
        expect(await r.map.linked(entry.id), {r.feeder4});
      }
      // It left today's map: its sheet closed, and the message shows.
      expect(sheet, findsNothing);
      expect(r.drawn, isNot(contains(r.feeder4)));
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 5, 2026.'),
        findsOneWidget,
      );

      // The years it was there: 2025, and this year's, where it is marked
      // removed.
      for (final year in [2025, 2026]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(r.drawn, contains(r.feeder4), reason: '$year');
      }
      await r.chooseYear(2024);
      await tester.pumpAndSettle();
      expect(r.drawn, isNot(contains(r.feeder4)));
    });

    testWidgets('S05-5 AC2: an entry\'s link still names it, not '
        '"(deleted)"', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      await pushTo(tester, AppRoutes.entry(r.entries.last.id));
      expect(find.text('Location on map: Feeder 4'), findsOneWidget);
      expect(find.textContaining('(deleted)'), findsNothing);
    });

    testWidgets('S05-5 AC2: the advice shows when entries name it on or '
        'after the date, with their count; none from today; the save takes '
        'the date chosen', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      expect(adviceOf(tester, 'remove-no-longer-there-advice'), isNull);

      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 11, 1));
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '1 entry after Nov 1, 2026 names Feeder 4. The entry keeps it.',
      );
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 6, 1));
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '2 entries after Jun 1, 2026 name Feeder 4. They keep it.',
      );
      // Advice never blocks the save (O18).
      await tapInBox(tester, noLongerThere);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-06-01', null),
      ]);
      expect(
        mapTabSnack('Feeder 4 is off the map from Jun 1, 2026.'),
        findsOneWidget,
      );
    });

    testWidgets('S05-5 AC2, AC5: with the current year chosen, a feature '
        'taken down earlier this year stays on this year\'s map, its sheet '
        'reads "Removed Dec 1, 2026" and offers "It\'s back"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 12, 1));
      await tapInBox(tester, noLongerThere);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 1, 2026.'),
        findsOneWidget,
      );
      expect(r.drawn, contains(r.feeder4));

      await openSheet(tester, r, r.feeder4);
      expect(
        tester
            .widget<Text>(
              find.descendant(of: placeLine, matching: find.byType(Text)).first,
            )
            .data,
        'Removed Dec 1, 2026',
      );
      expect(itsBack, findsOneWidget);
      // "Remove" again: "No longer there" isn't offered, and the box says
      // why; "Delete" still is.
      await tapInSheet(tester, sheetButton('Remove'));
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Feeder 4 is already marked removed from Dec 1, 2026.',
      );
      expect(
        textOf(tester, 'remove-why-not-1'),
        'To change that, use "Where it\'s been".',
      );
      expect(removeDelete, findsOneWidget);
    });
  });

  group('S05-5 AC3: "Delete"', () {
    testWidgets('S05-5 AC3: "Delete" closes the box and today\'s "Delete '
        'Feeder 4?" shows, its sentences and buttons unchanged; "Cancel" '
        'returns to the sheet', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      expect(inBox('Remove Feeder 4?'), findsNothing);
      expect(box, findsOneWidget);
      expect(inBox('Delete Feeder 4?'), findsOneWidget);
      expect(
        inBox(
          'It will be removed from the map. Its 3 log entries are kept. '
          'Its 1 photo is deleted with it.',
        ),
        findsOneWidget,
      );
      expect(dialogButton('Cancel'), findsOneWidget);
      expect(dialogButton('Delete'), findsOneWidget);

      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
    });

    testWidgets('S05-5 AC3: "Delete" there is a soft delete with its photos '
        'and placements, the sheet closes, and entries name it "Feeder 4 '
        '(deleted)"', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();

      final deletedAt = (await r.row(r.feeder4)).deletedAt;
      expect(deletedAt, isNotNull);
      expect(sheet, findsNothing);
      expect(r.drawn, isNot(contains(r.feeder4)));
      final placements = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.feeder4))).get();
      expect(placements.map((p) => p.deletedAt).toSet(), {deletedAt});
      final photos = await r.photoRows(r.feeder4);
      expect(photos.map((p) => p.deletedAt).toSet(), {deletedAt});

      await pushTo(tester, AppRoutes.entry(r.entries.last.id));
      expect(find.text('Location on map: Feeder 4 (deleted)'), findsOneWidget);
    });
  });

  group('S05-5 AC5: "It\'s back"', () {
    testWidgets('S05-5 AC5: with the current year chosen, a feature taken '
        'down earlier this year: "Removed Jun 2, 2026" and "It\'s back", '
        'whose box shows its line, "Change date", the maps that change, "Put '
        'it back" and "Cancel"; "Put it back" adds a place from today with '
        'the shape it last had, and "Feeder 9 is back from Dec 5, 2026." '
        'shows', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      expect(r.drawn, contains(r.feeder9));
      await openSheet(tester, r, r.feeder9);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      expect(heightOf(tester, itsBack), greaterThanOrEqualTo(48));

      await tapInSheet(tester, itsBack);
      expect(inBox('Put Feeder 9 back on the map?'), findsOneWidget);
      expect(
        textOf(tester, 'back-line'),
        "From today. Earlier dates don't change.",
      );
      expect(inBox('Change date'), findsOneWidget);
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      expect(inBox('Put it back'), findsOneWidget);
      expect(inBox('Cancel'), findsOneWidget);

      await tapInBox(tester, putItBack);
      expect(await r.rows(r.feeder9), [
        ('2025-03-01', point(feeder9At)),
        ('2026-06-02', null),
        ('2026-12-05', point(feeder9At)),
      ]);
      expect(sheet, findsNothing);
      expect(mapTabSnack('Feeder 9 is back from Dec 5, 2026.'), findsOneWidget);
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder9), reason: "on today's map");
    });

    testWidgets('S05-5 AC5: "Change date" offers the days after the "not '
        'there" date up to today; the line and the maps follow the date '
        'chosen, and "Put it back" takes it', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      await tapInBox(tester, backChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2026, 6, 3));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2026, 12, 5));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await enterPickerDate(tester, DateTime(2026, 9, 1));
      expect(
        textOf(tester, 'back-line'),
        "From Sep 1, 2026. Earlier dates don't change.",
      );
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      await tapInBox(tester, putItBack);
      expect((await r.rows(r.feeder9)).last, ('2026-09-01', point(feeder9At)));
      expect(mapTabSnack('Feeder 9 is back from Sep 1, 2026.'), findsOneWidget);
    });

    testWidgets('S05-5 AC5: "Cancel" writes nothing and the sheet stays', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      await tapInBox(tester, boxButton('Cancel'));
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect(await r.rows(r.feeder9), hasLength(2));
    });

    testWidgets('S05-5 AC5: a feature that isn\'t removed has no "It\'s '
        'back"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder4);
      expect(itsBack, findsNothing);
    });

    testWidgets('S05-5 AC5: on a past year and on a date the button shows '
        'beside "Removed Jun 2, 2026" but stays off until S05-14', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2025);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(itsBack, findsOneWidget);
      expect(enabled(tester, itsBack), isFalse);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await r.chooseYear(null);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder9, on: DateTime.utc(2025, 8)),
      );
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(enabled(tester, itsBack), isFalse);
    });
  });

  group('S05-5 AC6: a failed or refused write', () {
    for (final (name, error) in [
      ('failed', Exception('disk full')),
      ('refused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      testWidgets('S05-5 AC6: "No longer there" $name: "The change '
          'couldn\'t be saved." over the sheet, which stays open; nothing '
          'is written', (tester) async {
        final r = await RemoveRanch.make();
        final features = r.gated()..places.error = error;
        await r.open(tester, features: features);
        await openRemove(tester, r, r.feeder4);
        await tapInBox(tester, noLongerThere);
        expect(tester.takeException(), isNull);
        expect(features.places.writes, 1);
        expect(sheet, findsOneWidget);
        expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
        expect(mapTabSnack("The change couldn't be saved."), findsNothing);
        expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
        // The sheet still works: "Remove" asks again.
        await tapInSheet(tester, sheetButton('Remove'));
        expect(inBox('Remove Feeder 4?'), findsOneWidget);
      });

      testWidgets('S05-5 AC6: "It\'s back" $name: "The change couldn\'t be '
          'saved." over the sheet, which stays open; nothing is written', (
        tester,
      ) async {
        final r = await RemoveRanch.make();
        await r.chooseYear(2026);
        final features = r.gated()..places.error = error;
        await r.open(tester, features: features);
        await openSheet(tester, r, r.feeder9);
        await tapInSheet(tester, itsBack);
        await tapInBox(tester, putItBack);
        expect(tester.takeException(), isNull);
        expect(sheet, findsOneWidget);
        expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
        expect(mapTabSnack("The change couldn't be saved."), findsNothing);
        expect(await r.rows(r.feeder9), hasLength(2));
      });
    }

    testWidgets('S05-5 AC6: "Delete" refused: "The feature couldn\'t be '
        'deleted." over the sheet, which stays open', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(
        tester,
        extra: [
          featureServiceProvider.overrideWithValue(
            _RefusingDeletes(r, StateError('gone')),
          ),
        ],
      );
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(sheetSnack("The feature couldn't be deleted."), findsOneWidget);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
    });

    testWidgets('S05-5 AC6 (D04-17): "No longer there" ending after another '
        'property became current: the sheet has gone, nothing more is '
        'popped, the change is stored and nothing is said on Creek Place', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places.hold();
      await tapInBox(tester, noLongerThere);
      expect(features.places.writes, 1, reason: 'the write waits');

      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(sheet, findsNothing, reason: 'the Map tab closed the sheet');

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.textContaining('is off the map'), findsNothing);
      expect((await r.rows(r.feeder4)).last, ('2026-12-05', null));
    });

    testWidgets('S05-5 AC6 (D04-17): "No longer there" refused after another '
        'property became current still says so', (tester) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places
        ..hold()
        ..error = StateError('gone');
      await tapInBox(tester, noLongerThere);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.text("The change couldn't be saved."), findsOneWidget);
    });
  });

  group('S05-5 AC7: the boxes on S04-43\'s guard list', () {
    test('S05-5 AC7: "Remove Feeder 4?" and "Put Feeder 4 back on the '
        'map?" are on the guard list', () {
      final keys = barSurfaces.map((s) => s.scanKey).toSet();
      expect(
        keys,
        containsAll([
          'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
          'dialog features/map/feature_sheet.dart _FeatureSheetState._back',
        ]),
      );
    });

    testWidgets('S05-5 AC7: "Put Feeder 9 back on the map?"\'s buttons are '
        'at least 48 dp', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      for (final label in ['Change date', 'Put it back', 'Cancel']) {
        expect(
          heightOf(tester, boxButton(label)),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });
  });

  group('S05-5 AC8: nothing opens over a closing sheet', () {
    testWidgets('S05-5 AC8: "Add photos" tapped while "No longer there" '
        'writes: nothing opens, and when the write ends the sheet closes', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places.hold();
      await tapInBox(tester, noLongerThere);
      expect(features.places.writes, 1, reason: 'the write waits');

      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tapInSheet(tester, add);
      expect(find.byType(AddPhotosSheet), findsNothing);

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing, reason: 'closed when the write ended');
      expect(find.byType(AddPhotosSheet), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect((await r.rows(r.feeder4)).last, ('2026-12-05', null));
    });

    testWidgets('S05-5 AC8: after a failed "No longer there", "Add photos" '
        'opens again', (tester) async {
      final r = await RemoveRanch.make();
      final features = r.gated()..places.error = Exception('disk full');
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tapInSheet(tester, add);
      expect(find.byType(AddPhotosSheet), findsOneWidget);
    });
  });

  group('QA S05-5 (round 13)', () {
    testWidgets('QA S05-5 AC6 (round 13, D40): Feeder 4 moved by another '
        'write while "Remove Feeder 4?" is open: "No longer there" is '
        'refused as the rows changed, "The change couldn\'t be saved." shows '
        'over the sheet, which stays, and nothing more is written', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await r.map.rawPlacement(
        'p4-moved',
        r.home.id,
        r.feeder4,
        from: '2026-12-01',
        shape: point(feeder9At),
      );
      await r.map.features.deriveGeometry(r.feeder4);
      await tester.pumpAndSettle();
      expect(inBox('Remove Feeder 4?'), findsOneWidget);
      await tapInBox(tester, noLongerThere);
      expect(tester.takeException(), isNull);
      expect(sheet, findsOneWidget);
      expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-12-01', point(feeder9At)),
      ]);
    });

    testWidgets('QA S05-5 (round 13, reading 3\'s second case): removed today '
        'with the current year chosen: "Removed Dec 5, 2026" and no "It\'s '
        'back" (no day after the "not there" date is left); "Remove" says '
        'it is already marked removed and offers "Delete"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 5, 2026.'),
        findsOneWidget,
      );
      expect(r.drawn, contains(r.feeder4), reason: "on 2026's map");
      await openSheet(tester, r, r.feeder4);
      expect(inSheet(find.text('Removed Dec 5, 2026')), findsOneWidget);
      expect(itsBack, findsNothing);
      await tapInSheet(tester, sheetButton('Remove'));
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Feeder 4 is already marked removed from Dec 5, 2026.',
      );
      expect(removeDelete, findsOneWidget);
      await tapInBox(tester, boxButton('Cancel'));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(r.drawn, isNot(contains(r.feeder4)), reason: "today's map");
    });

    testWidgets('QA S05-5 AC2 (round 13, the year boundary): with 2026 '
        'chosen, "No longer there" from Jan 1, 2026: the advice counts the '
        'two entries of 2026; saved, Feeder 4 leaves 2026\'s map and stays on '
        '2025\'s, where its sheet reads "Removed Jan 1, 2026" with "It\'s '
        'back" off (a past year)', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 1, 1));
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From Jan 1, 2026. It stays on earlier years' maps with its entries "
        'and photos.',
      );
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '2 entries after Jan 1, 2026 name Feeder 4. They keep it.',
      );
      await tapInBox(tester, noLongerThere);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 4 is off the map from Jan 1, 2026.'),
        findsOneWidget,
      );
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-01-01', null),
      ]);
      expect(r.drawn, isNot(contains(r.feeder4)), reason: "2026's map");

      await r.chooseYear(2025);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder4), reason: "2025's map");
      await openSheet(tester, r, r.feeder4);
      expect(inSheet(find.text('Removed Jan 1, 2026')), findsOneWidget);
      expect(itsBack, findsOneWidget);
      expect(enabled(tester, itsBack), isFalse);
    });

    testWidgets('QA S05-5 AC1, AC5, AC7 (round 13): on a 360 x 640 dp phone '
        'at 2.0x text, with a 60-character name, "Remove …?" and "Put … back '
        'on the map?" scroll, nothing overflows, and each button can be '
        'scrolled to and hit', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final r = await RemoveRanch.make();
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      expect(name.length, 60);
      for (final id in [r.feeder4, r.feeder9]) {
        await r.db.customStatement(
          'UPDATE map_features SET name = ? WHERE id = ?',
          [name, id],
        );
      }
      await r.chooseYear(2026);
      await r.open(tester);

      Future<void> reach(Finder finder, String label) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final target = finder.evaluate().single.renderObject!;
        final path = tester.hitTestOnBinding(tester.getCenter(finder)).path;
        expect(
          path.any((entry) => identical(entry.target, target)),
          isTrue,
          reason: label,
        );
      }

      await openRemove(tester, r, r.feeder4);
      expect(inBox('Remove $name?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await reach(noLongerThere, 'No longer there');
      await reach(removeChangeDate, 'Change date');
      await reach(removeDelete, 'Delete');
      await reach(boxButton('Cancel'), 'Cancel');
      await tester.tap(boxButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      expect(inBox('Put $name back on the map?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await reach(backChangeDate, 'Change date');
      await reach(boxButton('Cancel'), 'Cancel');
      await reach(putItBack, 'Put it back');
      await tester.tap(boxButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await r.rows(r.feeder9), hasLength(2));
    });

    // 2026-12-07 (main session, merging QA round 13 after S05-11): QA wrote
    // this "(as built, observation 60)" on `51eac7f`, where a 60-character
    // name overflowed `MapOverlays`' column by 4 dp. S05-11's room check in
    // `map_overlays.dart` (the Add button steps aside while a snack bar
    // leaves it too little room) fixed it, so the test now checks that
    // neither name overflows (T3).
    testWidgets('QA S05-5 AC2 (round 13, observation 60): on a 360 x 640 dp '
        'phone at 2.0x text, "… is off the map from Dec 5, 2026." for a 50- '
        'or a 60-character name shows without the Map tab\'s overlays '
        'overflowing', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const long =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      for (final name in [long.substring(0, 50), long]) {
        final r = await RemoveRanch.make();
        await r.db.customStatement(
          'UPDATE map_features SET name = ? WHERE id = ?',
          [name, r.feeder4],
        );
        await r.open(tester);
        await openRemove(tester, r, r.feeder4);
        await tester.ensureVisible(noLongerThere);
        await tester.pumpAndSettle();
        await tester.tap(noLongerThere);
        await tester.pumpAndSettle();
        expect(
          mapTabSnack('$name is off the map from Dec 5, 2026.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: name);
        await tester.pumpWidget(const SizedBox());
        await r.db.close();
      }
    });
  });

  // QA S05-11 (round 14): observation 60's fix on the Map tab, S05-11's
  // room check in `map_overlays.dart`.
  group('QA S05-11 (round 14): observation 60 on today\'s map', () {
    /// Today as the app reads it, in the zone the test runs in: the clock's
    /// Dec 5, 2026 at 15:00 UTC is Dec 6 east of UTC+9.
    String localToday(RemoveRanch r) {
      final local = r.map.app.now.toLocal();
      return formatDate(DateTime(local.year, local.month, local.day));
    }

    testWidgets('QA S05-11 (round 14, observation 60): on a 360 x 640 dp '
        'phone at 2.0x text, while "… is off the map from …" for '
        'a 60-character name shows, "Add" steps aside and nothing '
        'overflows; once the message goes, "Add" is back and it and the '
        'map\'s buttons are where they were before it', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      final r = await RemoveRanch.make();
      await r.db.customStatement(
        'UPDATE map_features SET name = ? WHERE id = ?',
        [name, r.feeder4],
      );
      await r.open(tester);
      final add = find.widgetWithText(FloatingActionButton, addLabel);
      final locate = find.byTooltip('Go to my location');
      expect(add, findsOneWidget);
      expect(locate, findsOneWidget);
      final addBefore = tester.getRect(add);
      final locateBefore = tester.getRect(locate);

      await openRemove(tester, r, r.feeder4);
      await tester.ensureVisible(noLongerThere);
      await tester.pumpAndSettle();
      await tester.tap(noLongerThere);
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('$name is off the map from ${localToday(r)}.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(add, findsNothing, reason: 'it steps aside');
      expect(locate, findsOneWidget);

      // The message's 4 seconds, and its exit.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('$name is off the map from ${localToday(r)}.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      expect(add, findsOneWidget, reason: 'back once the message goes');
      expect(tester.getRect(add), addBefore);
      expect(tester.getRect(locate), locateBefore);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Add to the map'), findsOneWidget);
    });

    testWidgets('QA S05-11 (round 14, observation 60): at 1.0x text, a '
        'short message leaves "Add" where it is: it and the map\'s buttons '
        'are lifted together and come back to where they were', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final r = await RemoveRanch.make();
      await r.open(tester);
      final add = find.widgetWithText(FloatingActionButton, addLabel);
      final locate = find.byTooltip('Go to my location');
      final addBefore = tester.getRect(add);
      final locateBefore = tester.getRect(locate);

      await openRemove(tester, r, r.feeder4);
      await tester.ensureVisible(noLongerThere);
      await tester.pumpAndSettle();
      await tester.tap(noLongerThere);
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('Feeder 4 is off the map from ${localToday(r)}.'),
        findsOneWidget,
      );
      expect(add, findsOneWidget, reason: 'room for it');
      final lift = addBefore.top - tester.getRect(add).top;
      expect(lift, greaterThan(0));
      expect(tester.getRect(add), addBefore.shift(Offset(0, -lift)));
      expect(tester.getRect(locate), locateBefore.shift(Offset(0, -lift)));

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.getRect(add), addBefore);
      expect(tester.getRect(locate), locateBefore);
      expect(tester.takeException(), isNull);
    });
  });
}
