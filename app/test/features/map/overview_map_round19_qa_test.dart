// QA round 19 (v0.4.0): S04-15, the overview map. What the developer's
// overview_map_test.dart leaves open: the exits of the selector's new wait
// for the stored choice to be read back (QA observations 63 and 64), the
// grouping zoom's edges, an overview with nothing placed, "Open map" on a
// group's member placed from its address, "Zoom in" on the live rows, a
// marker's sheet under a tapped reminder with a changed form (S04-19) and
// under a feature link (S04-14 AC5), 200% text, the longest name, and what
// a screen reader hears for "Open map".
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/schedule_helpers.dart' show windowed;
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'overview_fit_cards_test.dart' show fitBelowCards;
import 'map_overview_test.dart'
    show expectPropertyMap, overview, overviewFlag, startB;
import 'overview_map_test.dart'
    show
        markerLabels,
        openMapIn,
        openOverview,
        placedOf,
        remove,
        rowOf,
        setAddressPoint,
        setColumns,
        setZoom,
        sheet,
        tapMarker,
        threeTogether,
        twoPlaced,
        zoomInButton;
import 'property_picker_test.dart' show lastPropertyId, openHomeTab, placedB;

/// The selector's world: Home Ranch current, Bar B, the overview on, and
/// `lastPropertyId` as a stream the test feeds, so the stored choice is
/// read back only when the test says (as on a phone, where drift answers
/// from another isolate).
Future<
  ({
    TestApp app,
    ProviderContainer container,
    StreamController<String?> reads,
    Property a,
    Property b,
  })
>
selectorWorld({bool readFirst = true}) async {
  final app = TestApp();
  final a = await app.addProperty('Home Ranch');
  final b = await app.addProperty('Bar B');
  await app.setLastProperty(a.id);
  final reads = StreamController<String?>();
  final container = ProviderContainer(
    overrides: [
      ...app.overrides,
      lastPropertyIdProvider.overrideWith((ref) => reads.stream),
    ],
  );
  addTearDown(container.dispose);
  addTearDown(reads.close);
  container.listen(lastPropertyIdProvider, (_, _) {});
  if (readFirst) {
    reads.add(a.id);
    await settle();
    expect(container.read(lastPropertyIdProvider).value, a.id);
  }
  container.read(mapOverviewProvider.notifier).show();
  return (app: app, container: container, reads: reads, a: a, b: b);
}

/// Lets the database's write and the stream's events through.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

/// A select that is followed: [ended] says whether it has returned.
final class Selecting {
  Selecting(Future<void> selecting) {
    unawaited(
      selecting.then(
        (_) => ended = true,
        onError: (Object e) {
          ended = true;
          error = e;
        },
      ),
    );
  }

  var ended = false;
  Object? error;
}

Selecting select(ProviderContainer container, String id) =>
    Selecting(container.read(currentPropertySelectorProvider).select(id));

Finder get logForm => find.byType(EntryFormScreen);

/// The marker's sheet, wherever it is (the Map branch may be offstage).
Finder get anySheet => find.byType(OverviewMarkerSheet, skipOffstage: false);

void main() {
  group('QA S04-15 (observation 63): select waits for the read-back', () {
    test('QA S04-15: select writes, then waits while the old id is still '
        'read, with the overview on; it ends the overview when the chosen id '
        'is read', () async {
      final w = await selectorWorld();
      final s = select(w.container, w.b.id);
      await settle();
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), w.b.id);
      expect(s.ended, isFalse);
      expect(w.container.read(mapOverviewProvider), isTrue);

      w.reads.add(w.b.id);
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-15: another id read first (a later choice, or a restore '
        'that swapped the database) ends the wait and the overview', () async {
      final w = await selectorWorld();
      final s = select(w.container, w.b.id);
      await settle();
      w.reads.add('another-property');
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-15: a read that fails ends the wait and the overview; '
        'select does not throw', () async {
      final w = await selectorWorld();
      final s = select(w.container, w.b.id);
      await settle();
      w.reads.addError(StateError('read failed'));
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-15: the property already current ends at once, with no new '
        'read', () async {
      final w = await selectorWorld();
      final s = select(w.container, w.a.id);
      await settle();
      expect(s.ended, isTrue);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-15: nothing read yet when asked: the first id read is '
        'taken as the old one, and the chosen id then ends it', () async {
      final w = await selectorWorld(readFirst: false);
      final s = select(w.container, w.b.id);
      await settle();
      expect(s.ended, isFalse);
      w.reads.add(w.a.id);
      await settle();
      expect(s.ended, isFalse);
      expect(w.container.read(mapOverviewProvider), isTrue);
      w.reads.add(w.b.id);
      await settle();
      expect(s.ended, isTrue);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    test('QA S04-15 (observation 72, as built): two choices before either is '
        'read back: the first id read ends both waits, so the overview ends '
        'while the second choice is still on its way', () async {
      final w = await selectorWorld();
      final c = await w.app.addProperty('Creek Place');
      final first = select(w.container, w.b.id);
      final second = select(w.container, c.id);
      await settle();
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), c.id);
      w.reads.add(w.b.id);
      await settle();
      expect(first.ended, isTrue);
      expect(second.ended, isTrue);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });

    // Changed on 2026-12-04 for S04-16 AC9 (v0.4.0 observation 71): as
    // built, Riverpod closed the wait's listener when the selector's
    // provider was rebuilt, so select never returned, even after the chosen
    // id was read, and the overview stayed on. The selector's provider now
    // ends a pending read-back when it is disposed, so select ends the
    // overview and returns then, without waiting for the chosen id.
    test('QA S04-15 (observation 71, changed for S04-16 AC9): when the '
        'selector\'s provider is rebuilt while select waits for the '
        'read-back (its settings provider changes, as a restore reopening '
        'the database makes it), select ends the overview and returns once '
        'the old selector is disposed, before the chosen id is read', () async {
      final w = await selectorWorld();
      final s = select(w.container, w.b.id);
      await settle();
      expect(await w.app.settings.getValue(SettingKeys.lastPropertyId), w.b.id);
      expect(s.ended, isFalse);
      expect(w.container.read(mapOverviewProvider), isTrue);

      w.container.invalidate(currentPropertySelectorProvider);
      w.container.read(currentPropertySelectorProvider);
      await settle();
      expect(s.ended, isTrue, reason: 'select no longer waits');
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
      // The chosen id hasn't been read yet; reading it later changes
      // nothing more.
      expect(w.container.read(lastPropertyIdProvider).value, w.a.id);
      w.reads.add(w.b.id);
      await settle();
      expect(w.container.read(lastPropertyIdProvider).value, w.b.id);
      expect(w.container.read(mapOverviewProvider), isFalse);
      // The new selector works as before.
      w.container.read(mapOverviewProvider.notifier).show();
      final again = select(w.container, w.b.id);
      await settle();
      expect(again.ended, isTrue);
      expect(w.container.read(mapOverviewProvider), isFalse);
    });
  });

  group('QA S04-15 AC3: the grouping zoom', () {
    test('QA S04-15 AC3: the zoom rounded down to a half level, at and '
        'around each edge', () {
      for (final (zoom, level) in [
        (0.0, 0.0),
        (0.49, 0.0),
        (0.5, 0.5),
        (4.4999999, 4.0),
        (4.5, 4.5),
        (4.9999999, 4.5),
        (5.0, 5.0),
        (5.25, 5.0),
        (5.5, 5.5),
        (17.75, 17.5),
        (18.0, 18.0),
      ]) {
        expect(overviewGroupingZoom(zoom), level, reason: '$zoom');
      }
    });

    testWidgets('QA S04-15 AC3, AC6: a group\'s "Zoom in" moves the camera '
        'past the half level, and the group splits into named markers', (
      tester,
    ) async {
      final f = FeatureTestApp();
      final a = await f.property('Alpha Ranch');
      await f.app.properties.setMapPoint(a.id, gp(31.0, -100.0));
      final b = await f.app.addProperty('Beta Ranch');
      await f.app.properties.setMapPoint(b.id, gp(31.0, -96.5));
      await openOverview(tester, f);
      // As at the state view (observation 55: the fake fits at zoom 15).
      await setZoom(tester, f, 5.2);
      expect(markerLabels(f), ['2 properties']);

      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(find.text('2 properties here'), findsOneWidget);
      await tester.tap(zoomInButton);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(
        f.surface.camera!.moves.last,
        overviewCameraMove(overviewStart([gp(31.0, -100.0), gp(31.0, -96.5)])),
      );
      expect(markerLabels(f), ['Alpha Ranch', 'Beta Ranch']);
    });
  });

  group('QA S04-15 AC2, AC7: nothing placed', () {
    testWidgets('QA S04-15 AC2, AC7: with no property placed the camera fits '
        'Texas and no marker shows; "Show all properties" fits Texas again; '
        'placing one fits again and its marker shows', (tester) async {
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      final b = await f.app.addProperty('Bar B');
      await openOverview(tester, f);
      final camera = f.surface.camera!;
      // Changed on 2026-12-05 (S04-46 AC3, v0.4.0 observation 79): with the
      // "Not on the map" card showing, the fit takes the top padding for
      // the status cards as laid out, so its markers sit below them.
      final texas = fitBelowCards(tester, overviewStart(const []));
      expect(camera.moves, [texas]);
      expect(f.surface.scene.properties, isEmpty);

      await tester.tap(find.byTooltip(OverviewTexts.showAll));
      await tester.pumpAndSettle();
      expect(camera.moves, [texas, texas]);

      await f.app.properties.setMapPoint(b.id, placedB);
      await tester.pumpAndSettle();
      expect(camera.moves, [
        texas,
        texas,
        fitBelowCards(tester, overviewStart([placedB])),
      ]);
      expect(markerLabels(f), ['Bar B']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-15 AC7: a new county doesn\'t move the camera either', (
      tester,
    ) async {
      final (f, a, _) = await twoPlaced();
      await openOverview(tester, f);
      final moves = f.surface.camera!.moves.length;
      await setColumns(
        f,
        a.id,
        const PropertiesCompanion(county: Value('Mason')),
      );
      await tester.pumpAndSettle();
      expect(f.surface.camera!.moves, hasLength(moves));
    });
  });

  group('QA S04-15 AC5, AC6: a group\'s rows', () {
    testWidgets('QA S04-15 AC5: "Open map" on a member that isn\'t the '
        'marker\'s anchor, placed from its address: it becomes current and '
        'the Map tab starts on its point', (tester) async {
      final (f, _, b, c) = await threeTogether();
      await openOverview(tester, f);
      final marker = f.surface.scene.properties.single;
      // Bar B is first by name, so the anchor; Creek Place is a member.
      expect(marker.propertyId, b.id);
      expect(marker.memberIds, contains(c.id));
      await tapMarker(tester, f, b.id);
      expect(
        find.descendant(
          of: rowOf('Creek Place'),
          matching: find.text(fromAddressLabelText),
        ),
        findsOneWidget,
      );
      await tester.tap(openMapIn('Creek Place'));
      await tester.pumpAndSettle();
      final address = (await placedOf(f))
          .singleWhere((p) => p.id == c.id)
          .point;
      expectPropertyMap(
        tester,
        f,
        name: 'Creek Place',
        start: CenterOn(address, propertyZoom),
      );
      expect(await lastPropertyId(f.app), c.id);
      await openHomeTab(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    testWidgets('QA S04-15 AC6, AC10: "Zoom in" fits the live rows\' points: '
        'after one moves, it fits where it is now; when the one apart is '
        'removed and the rest share a point, "Zoom in" goes', (tester) async {
      final f = FeatureTestApp();
      final a = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(a.id, placedB);
      final b = await f.app.addProperty('Bar B');
      await f.app.properties.setMapPoint(b.id, placedB);
      final c = await f.app.addProperty('Creek Place');
      await setAddressPoint(
        f,
        c.id,
        GeoPoint(placedB.latitude, placedB.longitude + 0.0001),
      );
      await openOverview(tester, f);
      await tapMarker(tester, f, b.id);
      expect(find.text('3 properties here'), findsOneWidget);
      expect(zoomInButton, findsOneWidget);

      // Creek Place's address moves a little while the sheet is open.
      final moved = GeoPoint(placedB.latitude, placedB.longitude + 0.0002);
      await setAddressPoint(f, c.id, moved);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      await tester.tap(zoomInButton);
      await tester.pumpAndSettle();
      expect(
        f.surface.camera!.moves.last,
        overviewCameraMove(overviewStart([placedB, placedB, moved])),
      );

      await tapMarker(tester, f, b.id);
      await remove(f, c.id);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(find.text('2 properties here'), findsOneWidget);
      expect(zoomInButton, findsNothing);
      expect(openMapIn('Home Ranch'), findsOneWidget);
      expect(openMapIn('Bar B'), findsOneWidget);
    });
  });

  group('QA S04-15 AC10 and S04-19: a marker\'s sheet left open', () {
    Future<(FeatureTestApp, Property, Property, String)> withPlanAndSheet(
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      addTearDown(tester.view.reset);
      final (f, a, b) = await twoPlaced();
      final (_, [practice]) = await f.app.addPlan(
        a.id,
        practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
      );
      await openOverview(tester, f);
      await tapMarker(tester, f, b.id);
      return (f, a, b, practice.practiceKey);
    }

    Future<void> changedLogForm(WidgetTester tester, String key) async {
      await openHomeTab(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      expect(logForm, findsOneWidget);
      final notes = find.widgetWithText(TextFormField, 'Notes');
      await tester.ensureVisible(notes);
      await tester.pumpAndSettle();
      await tester.enterText(notes, 'Half done');
      await tester.pump();
    }

    String payload(String propertyId) => notificationPayload(
      route: '/home?propertyId=$propertyId',
      fireAt: DateTime.utc(2026, 12, 10, 8),
    );

    testWidgets('QA S04-15 AC10, S04-19: a reminder for Bar B tapped over a '
        'changed "Log work" form while Bar B\'s marker sheet is open: "Keep '
        'editing" keeps the form, the overview, the sheet and the current '
        'property', (tester) async {
      final (f, a, b, key) = await withPlanAndSheet(tester);
      await changedLogForm(tester, key);
      expect(anySheet, findsOneWidget);

      f.app.notifications.tap(payload(b.id));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(logForm, findsOneWidget);
      expect(await lastPropertyId(f.app), a.id);
      expect(anySheet, findsOneWidget);
      expect(find.byType(OverviewMap, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-15 AC10, S04-19: the same, "Discard": Bar B\'s Home '
        'opens, the overview ends, the marker sheet closes, and the Map tab '
        'shows Bar B where mapStart says', (tester) async {
      final (f, _, b, key) = await withPlanAndSheet(tester);
      await changedLogForm(tester, key);

      f.app.notifications.tap(payload(b.id));
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(logForm, findsNothing);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(await lastPropertyId(f.app), b.id);
      // The Map branch is offstage, so the sheet's closing animation waits
      // for it (TickerMode); it is gone once the tab shows.
      await openMapTab(tester);
      expect(anySheet, findsNothing);
      expect(sheet, findsNothing);
      expectPropertyMap(tester, f, name: 'Bar B', start: startB);
    });

    testWidgets('QA S04-15 AC10 (S04-14 AC5): an entry\'s "Location on map" '
        'link to Bar B\'s feature while Home Ranch\'s marker sheet is open: '
        'the marker sheet closes and only the feature\'s sheet shows', (
      tester,
    ) async {
      final (f, a, b) = await twoPlaced();
      final well = await f.feeder(b.id, 'Well 2', at: placedB);
      final entry = await f.app.logWork(
        propertyId: b.id,
        activity: Activity.supplementalWater,
        description: 'Checked the well',
        date: DateTime.utc(2026, 7, 1),
      );
      await f.links.setFeatures(entry.id, [well.id]);
      await openOverview(tester, f);
      await tapMarker(tester, f, a.id);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Well 2'));
      await tester.pumpAndSettle();
      expect(anySheet, findsNothing);
      expect(overview, findsNothing);
      expect(overviewFlag(tester), isFalse);
      expect(appBarText('Bar B'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FeatureSheet),
          matching: find.text('Well 2'),
        ),
        findsOneWidget,
      );
      expect(await lastPropertyId(f.app), b.id);
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-15 AC4, AC11: text size, the longest name and the screen '
      'reader', () {
    const longest =
        'Rancho Las Golondrinas on the Upper Frio River, North Pasture and '
        'the Old Schoolhouse Tract Unit 412';

    Future<FeatureTestApp> threeAtOneMarker(WidgetTester tester) async {
      final fonts = materialFonts();
      if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
      await tester.runAsync(() => loadRoboto(fonts));
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (f, _, b, _) = await threeTogether();
      await setColumns(
        f,
        b.id,
        const PropertiesCompanion(name: Value(longest)),
      );
      return f;
    }

    test('QA S04-15 AC4: the longest name is the limit', () {
      expect(longest.length, maxPropertyNameLength);
    });

    testWidgets('QA S04-15 (NFR-10, observation 54): at 200% text on 360 x '
        '640 dp, a group\'s sheet lays out with no overflow; its title, '
        '"Zoom in" and every row\'s "Open map" can be reached and take a tap, '
        'and its targets are 48 dp', (tester) async {
      final f = await threeAtOneMarker(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await openOverview(tester, f);
      expect(tester.getSize(find.byType(MaterialApp)), const Size(360, 640));
      expect(tester.takeException(), isNull);
      await tapMarker(tester, f, f.surface.scene.properties.single.propertyId);
      expect(tester.takeException(), isNull);
      expect(find.text('3 properties here'), findsOneWidget);
      final shown = tester.getRect(sheet);
      final zoom = tester.getRect(zoomInButton);
      expect(zoom.top, greaterThanOrEqualTo(shown.top));
      expect(zoom.bottom, lessThanOrEqualTo(shown.bottom));

      final list = find.descendant(
        of: find.byKey(const ValueKey('overview-sheet-rows')),
        matching: find.byType(Scrollable),
      );
      for (final name in ['Creek Place', 'Home Ranch', longest]) {
        await tester.scrollUntilVisible(openMapIn(name), 100, scrollable: list);
        await tester.pumpAndSettle();
        final button = tester.getRect(openMapIn(name));
        final view = tester.getRect(list);
        expect(button.top, greaterThanOrEqualTo(view.top), reason: name);
        expect(button.bottom, lessThanOrEqualTo(view.bottom), reason: name);
        expect(button.height, greaterThanOrEqualTo(48), reason: name);
        expect(
          tester
              .hitTestOnBinding(button.center)
              .path
              .any((e) => e.target == tester.renderObject(openMapIn(name))),
          isTrue,
          reason: name,
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      expect(tester.takeException(), isNull);

      await tester.tap(openMapIn(longest));
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(overviewFlag(tester), isFalse);
      expect(tester.takeException(), isNull);
    });

    // Changed on 2026-12-04 for S04-16 AC7 (v0.4.0 observation 73, Q190):
    // as built, names longer than 50 characters at 1.0x, 29 at 1.3x and 16
    // at 2.0x were cut after two lines. The sheet now shows every name in full on as many lines as it
    // needs, so none of these names is cut at any size.
    for (final (scale, fits) in [(1.0, 50), (1.3, 29), (2.0, 16)]) {
      testWidgets('QA S04-15 AC4 (observation 73, changed for S04-16 AC7): '
          'at ${scale}x text on 360 dp, the sheet shows a name in full at '
          '$fits characters and past it, up to the 100-character limit, '
          'with no name cut', (tester) async {
        final f = await threeAtOneMarker(tester);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await openOverview(tester, f);
        await tapMarker(
          tester,
          f,
          f.surface.scene.properties.single.propertyId,
        );
        final id = (await f.app.properties.getAll())
            .singleWhere((p) => p.name == longest)
            .id;
        Future<bool> cut(String name) async {
          await setColumns(f, id, PropertiesCompanion(name: Value(name)));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text(name),
            50,
            scrollable: find.descendant(
              of: find.byKey(const ValueKey('overview-sheet-rows')),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();
          return tester
              .renderObject<RenderParagraph>(find.text(name))
              .didExceedMaxLines;
        }

        // As built, QA measured every prefix of the 100-character name from
        // 10 characters up: the longest shown in full was $fits characters
        // (Roboto, the row's "Open map" beside it). Now none is cut.
        expect(await cut(longest.substring(0, fits)), isFalse);
        expect(await cut(longest.substring(0, fits + 8).trim()), isFalse);
        // The developer's 62-character sample is whole too.
        expect(
          await cut(
            'Rancho Las Golondrinas on the Upper Frio River, North Pasture',
          ),
          isFalse,
        );
        expect(await cut(longest), isFalse);
        expect(tester.takeException(), isNull);
      });
    }

    // Changed on 2026-12-04 for S04-16 AC8 (v0.4.0 observation 74): as
    // built, the button was read as "Open map" alone; it is now read with
    // the row's name.
    testWidgets('QA S04-15 (reading 7, observation 74, changed for S04-16 '
        'AC8): a screen reader hears each row\'s button as "Open map, Home '
        'Ranch", after the row\'s name, county and acres, and source', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final (f, a, _) = await twoPlaced();
      await openOverview(tester, f);
      await tapMarker(tester, f, a.id);
      final button = tester.getSemantics(openMapIn('Home Ranch'));
      expect(button.label, 'Open map, Home Ranch');
      expect(button.flagsCollection.isButton, isTrue);
      // The row's texts are read before it, in order.
      final name = tester.getSemantics(
        find.descendant(
          of: rowOf('Home Ranch'),
          matching: find.text('Home Ranch'),
        ),
      );
      expect(name.label, contains('Home Ranch'));
      expect(
        tester.getRect(find.text('Home Ranch')).left,
        lessThan(tester.getRect(openMapIn('Home Ranch')).left),
      );
      handle.dispose();
    });
  });
}

/// "From the address (approximate)" (S04-15 AC4).
const fromAddressLabelText = 'From the address (approximate)';
