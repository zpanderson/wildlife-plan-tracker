// S05-5 AC4 and AC6, AC9 on the feature form: "On the property since",
// optional, on a new feature and an edited one (design 6.1, 6.11; D31,
// D35, D40). The form is opened by its routes, over Home. The features
// were added on May 1, 2026; today is Dec 5, 2026.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart'
    show ShownDates;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show PlaceHistory;
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/form_discard_helpers.dart' show formGuardsOf;
import '../../support/place_write_fakes.dart';
import '../../support/test_app.dart' show appBarText, practiceFields;
import '../../support/test_dates.dart';

final feederAt = gp(30.751, -98.675);
final movedTo = gp(30.761, -98.665);
final newAt = gp(30.75, -98.68);

/// Home Ranch, current, with:
/// - Feeder 4, from Mar 1, 2025;
/// - Feeder M, from Mar 1, 2025, moved on Jun 1, 2026;
/// - Feeder 9, from Mar 1, 2025, taken down on Jun 2, 2026.
class SinceRanch {
  SinceRanch._(this.map, this.home, this.ids);

  final FeatureTestApp map;
  final Property home;
  final Map<String, String> ids;

  String get feeder4 => ids['Feeder 4']!;
  String get feederM => ids['Feeder M']!;
  String get feeder9 => ids['Feeder 9']!;

  AppDatabase get db => map.db;

  static Future<SinceRanch> make() async {
    final map = FeatureTestApp(now: DateTime.utc(2026, 5, 1, 15));
    final home = await map.property('Home Ranch');
    await map.app.addPlan(
      home.id,
      startYear: 2023,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
    final ids = <String, String>{};
    for (final name in ['Feeder 4', 'Feeder M', 'Feeder 9']) {
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: name,
          geometry: toGeoJson(PointGeometry(feederAt)),
          activity: Activity.supplementalFood,
        ),
        since: DateTime.utc(2025, 3, 1),
      );
      ids[name] = stored.id;
    }
    map.app.now = DateTime.utc(2026, 12, 5, 15);
    await map.rawPlacement(
      'pm-moved',
      home.id,
      ids['Feeder M']!,
      from: '2026-06-01',
      shape: toGeoJson(PointGeometry(movedTo)),
      createdAt: '2026-06-01T15:00:00.000Z',
    );
    await map.rawPlacement(
      'p9-gone',
      home.id,
      ids['Feeder 9']!,
      from: '2026-06-02',
      createdAt: '2026-06-02T15:00:00.000Z',
    );
    for (final id in ids.values) {
      await map.features.deriveGeometry(id);
    }
    return SinceRanch._(map, home, ids);
  }

  Future<void> pump(
    WidgetTester tester, {
    MapFeatureRepository? features,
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
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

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

  /// The feature added by the form: the one not in [ids].
  Future<MapFeature> added() async => (await db.select(db.mapFeatures).get())
      .singleWhere((f) => f.propertyId == home.id && !ids.containsValue(f.id));
}

String point(GeoPoint p) => toGeoJson(PointGeometry(p));

Finder get form => find.byType(FeatureFormScreen);
Finder get sinceField => find.byKey(const ValueKey('feature-since'));
Finder get sinceClear => find.byKey(const ValueKey('feature-since-clear'));
Finder get sinceAdvice => find.byKey(const ValueKey('feature-since-advice'));
Finder get nameField => find.widgetWithText(TextFormField, 'Name');

/// The text "On the property since" shows.
String sinceText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(of: sinceField, matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// The advice's text under "On the property since", or null.
String? sinceAdviceText(WidgetTester tester) {
  if (sinceAdvice.evaluate().isEmpty) return null;
  return tester
      .widgetList<Text>(
        find.descendant(of: sinceAdvice, matching: find.byType(Text)),
      )
      .map((text) => text.data ?? text.textSpan?.toPlainText())
      .whereType<String>()
      .join(' ');
}

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// Opens the form for a new point, with "Feeder" chosen as its type.
/// With [chooseType] false, nothing is chosen.
Future<void> openNew(
  WidgetTester tester,
  SinceRanch r, {
  bool chooseType = true,
}) async {
  await pushTo(
    tester,
    AppRoutes.newMapFeature(r.home.id, geometry: point(newAt)),
  );
  expect(appBarText('New point'), findsOneWidget);
  if (!chooseType) return;
  await tester.tap(find.byKey(const ValueKey('feature-type')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Feeder').last);
  await tester.pumpAndSettle();
}

Future<void> openEdit(WidgetTester tester, String id) async {
  await pushTo(tester, AppRoutes.editMapFeature(id));
  expect(appBarText('Edit feature'), findsOneWidget);
}

/// Taps "On the property since", scrolled into view: the picker opens.
Future<void> tapSince(WidgetTester tester) async {
  await tester.ensureVisible(sinceField);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: sinceField, matching: find.byType(TextField)),
  );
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

/// Picks [date] for "On the property since".
Future<void> setSince(WidgetTester tester, DateTime date) async {
  await tapSince(tester);
  await enterPickerDate(tester, date);
}

Future<void> clearSince(WidgetTester tester) async {
  await tester.ensureVisible(sinceClear);
  await tester.pumpAndSettle();
  await tester.tap(sinceClear);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

void main() {
  group('S05-5 AC4: "On the property since" on a new feature', () {
    testWidgets('S05-5 AC4: the form has "On the property since", blank, '
        'with "Leave blank if it has always been there."; left blank, the '
        'feature is on the map from the beginning', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openNew(tester, r);
      await tester.ensureVisible(sinceField);
      expect(
        find.descendant(
          of: sinceField,
          matching: find.text('On the property since'),
        ),
        findsOneWidget,
      );
      expect(sinceText(tester), '');
      expect(
        find.text('Leave blank if it has always been there.'),
        findsOneWidget,
      );
      expect(sinceClear, findsNothing);
      await save(tester);
      expect(form, findsNothing);
      final added = await r.added();
      expect(await r.rows(added.id), [(null, point(newAt))]);
    });

    // Changed on 2026-12-07 by S05-28 AC3: today, the picker's last and
    // first-shown day, is read from the ranch's clock in the zone the test
    // runs in (D2), where it was Dec 5, 2026, which is Dec 6 east of UTC+9.
    // The clock and the assertions are as they were.
    testWidgets('S05-5 AC4: the picker offers any day up to today, today '
        'first; with a date, the feature is on the map from it and not on '
        'earlier years\' maps', (tester) async {
      final r = await SinceRanch.make();
      final today = localDate(r.map.app.now);
      await r.pump(tester);
      await openNew(tester, r);
      await tapSince(tester);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(1900));
      expect(picker.lastDate, DateTime(today.year, today.month, today.day));
      expect(picker.initialDate, DateTime(today.year, today.month, today.day));
      await enterPickerDate(tester, DateTime(2024, 1, 1));
      expect(sinceText(tester), 'Jan 1, 2024');
      expect(sinceClear, findsOneWidget);
      await save(tester);
      expect(form, findsNothing);
      final added = await r.added();
      expect(await r.rows(added.id), [('2024-01-01', point(newAt))]);

      // Not on the 2023 map; on 2024's and today's.
      for (final (year, there) in [(2023, false), (2024, true), (null, true)]) {
        await MapFilterStore(r.map.app.settings)
            .save(r.home.id, MapFilter(year: year, onlyWithWork: false));
        await goTo(tester, AppRoutes.mapOf(r.home.id));
        expect(
          r.map.surface.scene.featureIds.contains(added.id),
          there,
          reason: '$year',
        );
      }
    });

    testWidgets('S05-5 AC4 (D31): it counts for "Discard changes?": a date '
        'picked makes the form changed and Back asks; cleared again, it '
        'isn\'t', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openNew(tester, r, chooseType: false);
      expect(hasChanges(tester), isFalse);
      await setSince(tester, DateTime(2024, 1, 1));
      expect(hasChanges(tester), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      await clearSince(tester);
      expect(hasChanges(tester), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(form, findsNothing);

      // An edited feature's date: set back to the first place's, unchanged.
      await openEdit(tester, r.feeder4);
      await setSince(tester, DateTime(2024, 1, 1));
      expect(hasChanges(tester), isTrue);
      await setSince(tester, DateTime(2025, 3, 1));
      expect(hasChanges(tester), isFalse);
      await clearSince(tester);
      expect(hasChanges(tester), isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(form, findsNothing);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
    });
  });

  group('S05-5 AC4: "On the property since" on an existing feature', () {
    testWidgets('S05-5 AC4: it shows the first place\'s date; a new date '
        'changes the first place\'s date', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feeder4);
      expect(sinceText(tester), 'Mar 1, 2025');
      expect(
        hasChanges(tester),
        isFalse,
        reason: 'the date is in the snapshot',
      );
      await setSince(tester, DateTime(2024, 1, 1));
      expect(hasChanges(tester), isTrue);
      expect(sinceAdviceText(tester), isNull);
      await save(tester);
      expect(form, findsNothing);
      expect(await r.rows(r.feeder4), [('2024-01-01', point(feederAt))]);
    });

    testWidgets('S05-5 AC4: cleared, the first place is "from the beginning" '
        'again', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feeder4);
      await clearSince(tester);
      expect(sinceText(tester), '');
      expect(hasChanges(tester), isTrue);
      await save(tester);
      expect(await r.rows(r.feeder4), [(null, point(feederAt))]);
    });

    testWidgets('S05-5 AC4: a change to the name alone writes no place', (
      tester,
    ) async {
      final r = await SinceRanch.make();
      final before = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.feeder4))).get();
      await r.pump(tester);
      await openEdit(tester, r.feeder4);
      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await save(tester);
      expect((await r.row(r.feeder4)).name, 'Feeder 5');
      final after = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.feeder4))).get();
      expect(after, before);
    });

    testWidgets('S05-5 AC4: past a later place\'s date it shows S05-13\'s '
        'advice, which doesn\'t block the save: "That is after the place '
        'from Jun 1, 2026, so the order of places changes."', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feederM);
      expect(sinceText(tester), 'Mar 1, 2025');
      expect(sinceAdviceText(tester), isNull);
      await setSince(tester, DateTime(2026, 7, 1));
      expect(
        sinceAdviceText(tester),
        'That is after the place from Jun 1, 2026, so the order of places '
        'changes.',
      );
      await setSince(tester, DateTime(2026, 5, 1));
      expect(sinceAdviceText(tester), isNull);
      await setSince(tester, DateTime(2026, 7, 1));
      await save(tester);
      expect(form, findsNothing);
      expect(await r.rows(r.feederM), [
        ('2026-06-01', point(movedTo)),
        ('2026-07-01', point(feederAt)),
      ]);
    });
  });

  group('S05-5 AC9: the advice past a "not there" row names the removal', () {
    testWidgets('S05-5 AC9: "On the property since" moved past the removal: '
        '"That is after the removal on Jun 2, 2026, so the order of places '
        'changes."', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feeder9);
      await setSince(tester, DateTime(2026, 7, 1));
      expect(
        sinceAdviceText(tester),
        'That is after the removal on Jun 2, 2026, so the order of places '
        'changes.',
      );
    });
  });

  group('S05-5 AC6: a refused save of the form', () {
    for (final (name, error) in [
      ('failed', Exception('disk full')),
      ('refused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      testWidgets('S05-5 AC6: the first place\'s date $name: "The feature '
          'couldn\'t be saved.", the form stays, and nothing is written, '
          'the name included', (tester) async {
        final r = await SinceRanch.make();
        final features = GatedPlacesFeatures(r.db, clock: r.map.app.clock)
          ..places.error = error;
        await r.pump(tester, features: features);
        await openEdit(tester, r.feeder4);
        await tester.enterText(nameField, 'Feeder 5');
        await tester.pump();
        await setSince(tester, DateTime(2024, 1, 1));
        await save(tester);
        expect(tester.takeException(), isNull);
        expect(features.places.writes, 1);
        expect(form, findsOneWidget);
        expect(find.text("The feature couldn't be saved."), findsOneWidget);
        expect((await r.row(r.feeder4)).name, 'Feeder 4');
        expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
      });
    }
  });

  group('QA S05-5 (round 13): the form\'s one write', () {
    testWidgets('QA S05-5 AC4, AC6 (round 13, D40): the first place\'s date '
        'changed by another write while the form is open: Save with a new '
        'name and date says "The feature couldn\'t be saved.", the form '
        'stays and nothing is written, the name included; with the date set '
        'back to the one shown, the name alone saves', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feeder4);
      expect(sinceText(tester), 'Mar 1, 2025');

      // Another write (here the repository's own) moves the first place.
      final places = r.map.features.places;
      final first = PlaceHistory(
        (await r.map.features.getFeature(r.feeder4))!.placements,
      ).places.first;
      await places.setDate(
        r.feeder4,
        ShownDates.of(first),
        DateTime.utc(2024, 6, 1),
      );
      await tester.pumpAndSettle();

      await tester.enterText(nameField, 'Feeder 5');
      await tester.pump();
      await setSince(tester, DateTime(2024, 1, 1));
      await save(tester);
      expect(tester.takeException(), isNull);
      expect(form, findsOneWidget);
      expect(find.text("The feature couldn't be saved."), findsOneWidget);
      expect((await r.row(r.feeder4)).name, 'Feeder 4');
      expect(await r.rows(r.feeder4), [('2024-06-01', point(feederAt))]);

      // The date the form showed, set back: no place is written, so the
      // name saves.
      await setSince(tester, DateTime(2025, 3, 1));
      await save(tester);
      expect(form, findsNothing);
      expect((await r.row(r.feeder4)).name, 'Feeder 5');
      expect(await r.rows(r.feeder4), [('2024-06-01', point(feederAt))]);
    });

    testWidgets('QA S05-5 AC4 (round 13): a feature taken down keeps its '
        '"not there" row when "On the property since" is cleared: only the '
        'first place\'s date changes', (tester) async {
      final r = await SinceRanch.make();
      await r.pump(tester);
      await openEdit(tester, r.feeder9);
      expect(sinceText(tester), 'Mar 1, 2025');
      await clearSince(tester);
      await save(tester);
      expect(form, findsNothing);
      expect(await r.rows(r.feeder9), [
        (null, point(feederAt)),
        ('2026-06-02', null),
      ]);
    });
  });
}
