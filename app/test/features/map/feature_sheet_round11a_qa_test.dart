// QA round 11a, S03-10: probes beyond the developer's tests. The delete
// dialog's count, "Move" (the rough-fix warning, a long-press while
// moving, an unknown type and an over-long stored name dragged through the
// screen, D16), the route's feature (another property's, a deleted one,
// coming back to the tab), EntryService's one transaction on `add`, D19's
// link rows, observation 143 at the repository, "Places on the map" at
// 2.0x, and "Move"'s bar offline (D03-140).
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'feature_sheet_test.dart'
    show inSheet, openFeature, ranch, sheet, tapSheetButton;
import 'map_overlays_layout_test.dart'
    show Mode, pumpMap, useLargeText, visibleRect;

String location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first))
        .routeInformationProvider
        .value
        .uri
        .toString();

void main() {
  group('QA S03-10 AC6: the delete dialog counts live entries', () {
    testWidgets('QA S03-10 AC6: one live entry and one deleted: "Its 1 log '
        'entry is kept."', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final kept = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 5, 1),
      );
      final gone = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 5, 2),
      );
      await map.links.setFeatures(kept.id, [feeder.id]);
      await map.links.setFeatures(gone.id, [feeder.id]);
      await map.app.entries.softDelete(gone.id);
      await map.pump(tester);
      await openMapTab(tester);

      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      expect(
        find.text('It will be removed from the map. Its 1 log entry is kept.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Delete').last);
      await tester.pumpAndSettle();
      // The entry keeps its link and names the feature as deleted.
      expect(await map.linked(kept.id), {feeder.id});
      await pushTo(tester, AppRoutes.entry(kept.id));
      expect(find.text('Location on map: Feeder 4 (deleted)'), findsOneWidget);
    });
  });

  group('QA S03-10 AC5: "Move"', () {
    testWidgets('QA S03-10 AC5: a long-press while moving opens no form and '
        'moves nothing', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        at: gp(30.75, -98.67),
      );
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      map.surface.longPress(gp(30.751, -98.671));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.text('Move Feeder 4 here?'), findsNothing);
      expect(
        (await map.row(feeder.id)).geometry,
        '{"type":"Point","coordinates":[-98.67,30.75]}',
      );
    });

    testWidgets("QA S03-10 AC5 (D03-151): a rough fix's warning in \"Move "
        "Feeder 4 here?\" doesn't ask for a long-press, which does nothing "
        'while moving', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      map.location.result = const LocationFound(
        latitude: 30.751024,
        longitude: -98.675413,
        accuracyMeters: 48.77,
      );
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Move');
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      final warning = tester.widget<Text>(
        find.byKey(const ValueKey('move-warning')),
      );
      expect(warning.data, contains('160 ft'));
      expect(warning.data, isNot(contains('Long-press')));
    }, skip: false); // D03-151

    testWidgets('QA S03-10 AC5: at 100 ft exactly there is no warning; just '
        'over, there is', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);
      for (final (meters, warned) in [(30.48, false), (30.49, true)]) {
        map.location.result = LocationFound(
          latitude: 30.751024,
          longitude: -98.675413,
          accuracyMeters: meters,
        );
        await openFeature(tester, map, feeder.id);
        await tapSheetButton(tester, 'Move');
        await tester.tap(find.text(MoveTexts.useMyLocation));
        await tester.pumpAndSettle();
        expect(find.text('Accurate to about 100 ft'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('move-warning')),
          warned ? findsOneWidget : findsNothing,
          reason: '$meters m',
        );
        await tester.tap(find.widgetWithText(TextButton, MoveTexts.cancel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(MoveTexts.cancel));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('QA S03-10 AC5 (D16): dragging an unknown type with an '
        'over-long stored name moves it and keeps every other column as '
        'stored', (tester) async {
      final (map, property, _) = await ranch();
      final longName = 'Old windmill ${'x' * 300}';
      await map.raw(
        'f-windmill',
        property.id,
        type: 'windmill',
        geometry: '{"type":"Point","coordinates":[-98.67,30.75]}',
        name: longName,
        activity: 'supplementalWater',
      );
      final before = await map.row('f-windmill');
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, 'f-windmill');
      await tapSheetButton(tester, 'Move');
      map.surface.dragMarker('f-windmill', gp(30.76, -98.68));
      await tester.pump();
      map.surface.endMarkerDrag('f-windmill');
      await tester.pumpAndSettle();
      // S05-4 AC1 (2026-12-06): the raw row was added in March, so the box
      // asks "It moved" or "Fix position"; the fix is the write this test
      // pins.
      await tester.ensureVisible(find.text('Fix position'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fix position'));
      await tester.pumpAndSettle();
      final after = await map.row('f-windmill');
      expect(after.geometry, '{"type":"Point","coordinates":[-98.68,30.76]}');
      expect(after.type, 'windmill');
      expect(after.name, longName);
      expect(after.activity, Activity.supplementalWater);
      expect(after.createdBy, before.createdBy);
      expect(after.createdAt, before.createdAt);
      // S05-1 AC9 (2026-12-05): from schema 5 the move is written to the
      // feature's placement, which is stamped and keeps the change (M10);
      // map_features.geometry is a derived copy, written without a stamp
      // (D7, D36). This feature was stored before its placements, so its
      // first placement is made for the move.
      expect(after.updatedAt, before.updatedAt);
      final placement = await (map.db.select(
        map.db.mapFeaturePlacements,
      )..where((p) => p.id.equals(firstPlacementId('f-windmill')))).getSingle();
      expect(placement.geometry, after.geometry);
      expect(placement.updatedAt, isNot(before.updatedAt));
      expect(
        await (map.db.select(
          map.db.changes,
        )..where((c) => c.changedRowId.equals('f-windmill'))).get(),
        isEmpty,
      );
      final changes = await (map.db.select(
        map.db.changes,
      )..where((c) => c.changedRowId.equals(placement.id))).get();
      expect(changes.map((c) => c.field).toSet(), {'geometry'});
      expect(find.text(MoveTexts.saveFailed), findsNothing);
    });
  });

  group("QA S03-10 AC9: the route's feature", () {
    testWidgets("QA S03-10 AC9: another property's feature, or a deleted "
        'one, opens nothing, and the route is reset', (tester) async {
      final (map, property, _) = await ranch();
      final other = await map.app.addProperty('Other Ranch');
      final theirs = await map.feeder(other.id, 'Their feeder');
      final gone = await map.feeder(property.id, 'Old feeder');
      await map.features.softDelete(gone.id);
      await map.pump(tester);
      await openMapTab(tester);

      await goTo(tester, AppRoutes.mapFeature(property.id, theirs.id));
      expect(sheet, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(location(tester), AppRoutes.mapOf(property.id));

      await goTo(tester, AppRoutes.mapFeature(property.id, gone.id));
      expect(sheet, findsNothing);
      expect(location(tester), AppRoutes.mapOf(property.id));

      await goTo(tester, AppRoutes.mapFeature(property.id, 'not-an-id'));
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S03-10 AC9: after the sheet is closed, leaving the tab '
        'and coming back opens nothing; asking again opens it', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);
      await goTo(tester, AppRoutes.mapFeature(property.id, feeder.id));
      expect(sheet, findsOneWidget);
      expect(location(tester), AppRoutes.mapOf(property.id));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();
      await openMapTab(tester);
      expect(sheet, findsNothing);

      await goTo(tester, AppRoutes.mapFeature(property.id, feeder.id));
      expect(sheet, findsOneWidget);
    });
  });

  group('QA S03-10 AC8: EntryService and the link rows (D19)', () {
    late TestApp app;
    late MapFeatureRepository features;
    late EntryFeatureRepository links;
    late EntryService service;

    setUp(() {
      app = TestApp();
      features = MapFeatureRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );
      links = EntryFeatureRepository(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );
      service = EntryService(
        db: app.db,
        entries: app.entries,
        entryFeatures: links,
      );
    });
    tearDown(() => app.db.close());

    EntryFields fields(String propertyId, {String note = 'Filled'}) =>
        EntryFields(
          propertyId: propertyId,
          activity: Activity.supplementalFood,
          startDate: DateTime.utc(2026, 5, 1),
          endDate: DateTime.utc(2026, 5, 1),
          description: note,
        );

    Future<StoredMapFeature> feeder(String propertyId, String name) =>
        features.add(
          propertyId,
          MapFeatureFields(
            type: MapFeatureType.feeder,
            name: name,
            activity: Activity.supplementalFood,
            geometry: toGeoJson(PointGeometry(gp(30.75, -98.67))),
          ),
        );

    test("QA S03-10 AC8: add with another property's feature or a missing "
        'one throws and stores no entry and no link', () async {
      final home = await app.addProperty('Home Ranch');
      final other = await app.addProperty('Other Ranch');
      final theirs = await feeder(other.id, 'Their feeder');
      final mine = await feeder(home.id, 'Feeder 1');
      for (final ids in [
        [mine.id, theirs.id],
        [mine.id, 'no-such-feature'],
      ]) {
        await expectLater(
          service.add(fields(home.id), featureIds: ids),
          throwsArgumentError,
        );
      }
      expect(await app.db.select(app.db.logEntries).get(), isEmpty);
      expect(await app.db.select(app.db.entryFeatures).get(), isEmpty);
      expect(
        await app.db
            .select(app.db.changes)
            .get()
            .then((rows) => rows.where((c) => c.changedTable == 'log_entries')),
        isEmpty,
      );
    });

    test('QA S03-10 AC8 (D19): a link is a row of its own whose id is made '
        'from the two ids; unlinking and linking again reuse it', () async {
      final home = await app.addProperty('Home Ranch');
      final f1 = await feeder(home.id, 'Feeder 1');
      final f2 = await feeder(home.id, 'Feeder 2');
      final entry = await service.add(fields(home.id), featureIds: [f1.id]);
      Future<List<EntryFeature>> rows() =>
          app.db.select(app.db.entryFeatures).get();
      expect(
        (await rows()).single.id,
        EntryFeatureRepository.linkId(entry.id, f1.id),
      );

      app.now = app.now.add(const Duration(minutes: 1));
      final unlinked = await service.update(
        entry.id,
        fields(home.id),
        featureIds: [f2.id],
      );
      expect(unlinked.changed, isTrue);
      expect(unlinked.entry.updatedAt, entry.updatedAt);
      app.now = app.now.add(const Duration(minutes: 1));
      await service.update(entry.id, fields(home.id), featureIds: [f1.id]);
      final all = await rows();
      expect(all, hasLength(2));
      final first = all.singleWhere((r) => r.mapFeatureId == f1.id);
      expect(first.id, EntryFeatureRepository.linkId(entry.id, f1.id));
      expect(first.deletedAt, isNull);
      expect(
        all.singleWhere((r) => r.mapFeatureId == f2.id).deletedAt,
        isNotNull,
      );
      // The entry itself was never stamped by a links-only change.
      expect(
        (await app.entries.getEntry(entry.id))!.updatedAt,
        entry.updatedAt,
      );
      final entryChanges = (await app.db.select(app.db.changes).get()).where(
        (c) => c.changedTable == 'log_entries' && c.changedRowId == entry.id,
      );
      expect(entryChanges.where((c) => c.field != 'created'), isEmpty);
    });

    test('QA S03-10 AC8: an unchanged save reports nothing changed and '
        'writes nothing', () async {
      final home = await app.addProperty('Home Ranch');
      final f1 = await feeder(home.id, 'Feeder 1');
      final entry = await service.add(fields(home.id), featureIds: [f1.id]);
      final before = await app.db.select(app.db.changes).get();
      app.now = app.now.add(const Duration(minutes: 1));
      final result = await service.update(
        entry.id,
        fields(home.id),
        featureIds: [f1.id, f1.id],
      );
      expect(result.changed, isFalse);
      expect(await app.db.select(app.db.changes).get(), before);
    });
  });

  group('QA S03-10 observation 143: a stored type kept on Edit (D16)', () {
    late TestApp app;
    late FeatureTestApp map;

    setUp(() {
      map = FeatureTestApp();
      app = map.app;
    });
    tearDown(() => app.db.close());

    test('QA S03-10 obs 143: a feeder on a polygon, renamed, stays a feeder; '
        'a type chosen by the user is written', () async {
      final home = await map.property('Home Ranch');
      await map.raw(
        'f-poly',
        home.id,
        type: 'feeder',
        geometry:
            '{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],'
            '[-97.99,30.01],[-98,30.01],[-98,30]]]}',
        name: 'Feeder area',
      );
      final read = (await map.features.getFeature('f-poly'))!;
      expect(read.info.type, MapFeatureType.otherArea);
      await map.features.update(
        'f-poly',
        MapFeatureFields(type: read.info.type, name: 'Feeder pen'),
      );
      expect((await map.row('f-poly')).type, 'feeder');
      expect((await map.row('f-poly')).name, 'Feeder pen');
      await map.features.update(
        'f-poly',
        const MapFeatureFields(type: MapFeatureType.foodPlot, name: 'Plot'),
      );
      expect((await map.row('f-poly')).type, 'foodPlot');
    });

    test('QA S03-10 obs 143: a windmill with a shape this version can\'t '
        'read keeps both when renamed', () async {
      final home = await map.property('Home Ranch');
      await map.raw(
        'f-mill',
        home.id,
        type: 'windmill',
        geometry: collectionGeoJson,
        name: 'Windmill',
      );
      final read = (await map.features.getFeature('f-mill'))!;
      await map.features.update(
        'f-mill',
        MapFeatureFields(type: read.info.type, name: 'North windmill'),
      );
      final row = await map.row('f-mill');
      expect(row.type, 'windmill');
      expect(row.geometry, collectionGeoJson);
      expect(row.name, 'North windmill');
    });
  });

  group('QA S03-10 AC9: "Places on the map" at 320 dp', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S03-10 AC9: at 2.0x, ${brightness.name}, with long '
          'names: every place is reachable and the guidelines pass', (
        tester,
      ) async {
        final fonts = materialFonts();
        if (fonts == null) fail('No Roboto in the SDK');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = const Size(960, 1704);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (map, property, practices) = await ranch();
        final names = [
          for (var n = 1; n <= 5; n++)
            'Feeder $n by the old stock tank in the north pasture',
        ];
        final feeders = [
          for (final name in names) await map.feeder(property.id, name),
        ];
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2026, 7, 1),
        );
        await map.links.setFeatures(entry.id, [for (final f in feeders) f.id]);
        await map.features.softDelete(feeders[1].id);
        await map.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        final line = find.textContaining('Location on map: ');
        await tester.ensureVisible(line);
        await tester.pumpAndSettle();
        await tester.tap(line);
        await tester.pumpAndSettle();
        expect(find.text(LocationOnMapTexts.placesTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        final last = find.byKey(ValueKey('place-${feeders.last.id}'));
        await tester.scrollUntilVisible(
          last,
          100,
          scrollable: find
              .descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(inSheet(find.text(names.last)), findsWidgets);
      });
    }
  });

  group("QA S03-10 AC5 (D03-140): \"Move\"'s bar offline", () {
    for (final phone in const [
      Size(320, 568),
      Size(360, 740),
      Size(412, 915),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('QA S03-10 AC5 (D03-140): offline, at ${scale}x on a '
            '${phone.width.toInt()} x ${phone.height.toInt()} dp phone, the '
            'banner leaves the point being moved uncovered', (tester) async {
          await useLargeText(tester, phone: phone, scale: scale);
          await pumpMap(tester, Mode.moving);
          final marker = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('point-'),
          );
          expect(marker, findsOneWidget);
          final point = tester.getRect(marker);
          final banner = visibleRect(
            tester,
            find
                .ancestor(
                  of: find.text(offlineBannerText),
                  matching: find.byType(Card),
                )
                .first,
          );
          expect(
            banner.overlaps(point),
            isFalse,
            reason:
                'the banner $banner covers the point $point (map '
                '${tester.getRect(find.byType(MapSurface))})',
          );
        }, skip: false); // D03-140
      }
    }
  });
}
