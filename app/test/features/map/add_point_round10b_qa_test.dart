// QA round 10b, S03-9: "Add at my location" through the real geolocator
// service (with a fake of geolocator's platform), a slow fix, a fix far
// from the property, the crosshair offline (D03-140), the form's lengths in
// user-perceived characters, the save's stamps and canonical GeoJSON (D2,
// D15), GPS only while adding (NFR-8), and the form at 2.0x text on a 320 dp
// phone in both themes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../core/platform/location_service_test.dart'
    show FakeGeolocatorPlatform;
import '../../support/fake_map_surface.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart'
    show
        PointTestApp,
        activityField,
        addFab,
        answer,
        choose,
        nameField,
        navTab,
        notesField,
        openMap,
        openSheet,
        pointAtMyLocation,
        save,
        typeField;
import 'map_overlays_layout_test.dart'
    show Mode, pumpMap, useLargeText, visibleRect;

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

Finder snack(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

/// The app with the fake surface and the real geolocator service on
/// [platform].
Future<PointTestApp> pumpWithGeolocator(
  WidgetTester tester,
  FakeGeolocatorPlatform platform,
) async {
  final map = PointTestApp();
  await map.property('Rocking R');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, surface: map.surface),
        locationServiceProvider.overrideWithValue(
          GeolocatorLocationService(platform),
        ),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMap(tester);
  return map;
}

/// Lets a snackbar's 4 seconds run out: while it shows, it covers "Add"
/// (observation 182).
Future<void> waitOutSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Future<void> tapPointAtMyLocation(WidgetTester tester) async {
  await waitOutSnackBar(tester);
  await openSheet(tester);
  await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('QA S03-9 AC2 AC3: through the geolocator service', () {
    testWidgets('QA S03-9 AC3: refused, the message; asked again next time; '
        'refused for good, the message with no prompt; location off, its '
        'message before any prompt; then allowed, the form', (tester) async {
      final platform = FakeGeolocatorPlatform()
        ..permission = LocationPermission.denied
        ..requested = LocationPermission.denied;
      final map = await pumpWithGeolocator(tester, platform);
      // Opening the map asked nothing.
      expect(platform.calls, isEmpty);

      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(snack(locationDeniedMessage), findsOneWidget);
      expect(platform.calls, [
        'isLocationServiceEnabled',
        'checkPermission',
        'requestPermission',
      ]);

      // Refused again: asked again (Android shows its prompt or not).
      platform.calls.clear();
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(platform.calls, contains('requestPermission'));
      expect(snack(locationDeniedMessage), findsOneWidget);

      // Refused for good: the same message, no prompt.
      platform
        ..calls.clear()
        ..permission = LocationPermission.deniedForever;
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(platform.calls, ['isLocationServiceEnabled', 'checkPermission']);
      expect(snack(locationDeniedMessage), findsOneWidget);

      // Location off: its own message, before any permission question.
      platform
        ..calls.clear()
        ..serviceEnabled = false;
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(platform.calls, ['isLocationServiceEnabled']);
      expect(snack(locationOffMessage), findsOneWidget);

      // Allowed in Settings: one fix, the form.
      platform
        ..calls.clear()
        ..serviceEnabled = true
        ..permission = LocationPermission.whileInUse;
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(platform.calls, [
        'isLocationServiceEnabled',
        'checkPermission',
        'getCurrentPosition',
      ]);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('30.75102, -98.67541'), findsOneWidget);
      expect(find.text('Accurate to about 26 ft'), findsOneWidget);
      expect(platform.calls, isNot(contains('getPositionStream')));
      expect(await map.stored(), isEmpty);
    });

    testWidgets('QA S03-9 AC2 AC3: a slow fix shows "Finding your '
        'position…" for the 30 seconds, then the timeout message; the '
        'request is canceled by its time limit', (tester) async {
      final never = Completer<Position>();
      final platform = FakeGeolocatorPlatform();
      // As geolocator_android does: the request times out at its limit.
      platform.fix = () =>
          never.future.timeout(platform.settings.last!.timeLimit!);
      final map = await pumpWithGeolocator(tester, platform);

      await tapPointAtMyLocation(tester);
      expect(find.text(findingPositionText), findsOneWidget);
      await tester.pump(const Duration(seconds: 29));
      expect(find.text(findingPositionText), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      // Nothing else can ask meanwhile.
      expect(tester.widget<FloatingActionButton>(addFab).onPressed, isNull);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pump();
      expect(find.byType(FeatureFormScreen), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(findingPositionText), findsNothing);
      expect(snack(locationTimeoutMessage), findsOneWidget);
      expect(
        platform.calls.where((c) => c == 'getCurrentPosition'),
        hasLength(1),
      );
      expect(await map.stored(), isEmpty);
      // "Add" works again.
      expect(tester.widget<FloatingActionButton>(addFab).onPressed, isNotNull);
    });

    testWidgets('QA S03-9 AC2: a fix with no accuracy, or out of range, is '
        'treated as no fix (the timeout message)', (tester) async {
      final platform = FakeGeolocatorPlatform();
      platform.fix = () async =>
          FakeGeolocatorPlatform.position(30.75, -98.68, hasAccuracy: false);
      await pumpWithGeolocator(tester, platform);
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(snack(locationTimeoutMessage), findsOneWidget);

      platform.fix = () async => FakeGeolocatorPlatform.position(91, -98.68);
      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(snack(locationTimeoutMessage), findsOneWidget);
      expect(find.byType(FeatureFormScreen), findsNothing);
    });
  });

  group('QA S03-9 AC2 AC6: a fix far from the property', () {
    // S03-32 AC5 changed the end: the camera now centers on the point,
    // keeping the zoom (it stayed where it was).
    testWidgets('QA S03-9 AC2 AC6: a fix outside the map\'s view opens the '
        'form there, saves, and the point is in the scene; the camera '
        'centers on it at the same zoom (observation 181, S03-32 AC5)', (
      tester,
    ) async {
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);
      final camera = map.surface.camera!;
      final zoomBefore = camera.zoom;
      final boundsBefore = camera.visibleBounds;
      final movesBefore = camera.moves.length;

      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 32.776665,
          longitude: -96.796989,
          accuracyMeters: 12,
        ),
      );
      expect(find.text('32.77667, -96.79699'), findsOneWidget);
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      expect(snack('Feeder 2 added'), findsOneWidget);
      final stored = (await map.stored()).singleWhere(
        (f) => f.name == 'Feeder 2',
      );
      expect(
        stored.geometry,
        '{"type":"Point","coordinates":[-96.796989,32.776665]}',
      );
      expect(
        map.surface.scene.points.map((point) => point.point),
        contains(p(32.776665, -96.796989)),
      );
      // It wasn't in view; the camera moved once, to center it, at the
      // same zoom.
      final bounds = boundsBefore;
      expect(
        32.776665 <= bounds.northEast.latitude &&
            32.776665 >= bounds.southWest.latitude &&
            -96.796989 <= bounds.northEast.longitude &&
            -96.796989 >= bounds.southWest.longitude,
        isFalse,
      );
      expect(camera.center, p(32.776665, -96.796989));
      expect(camera.zoom, zoomBefore);
      expect(camera.moves, hasLength(movesBefore + 1));
    });
  });

  group('QA S03-9 AC5 AC6: lengths, trimming, stamps and GeoJSON', () {
    testWidgets('QA S03-9 AC5: the name counts user-perceived characters: '
        '100 emoji (each several code units) pass, 101 block Save; spaces '
        "around it don't count and are trimmed", (tester) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');

      const family = '\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}';
      await tester.enterText(nameField, family * 101);
      await tester.pump();
      expect(find.text('Use 100 characters or fewer'), findsOneWidget);
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(await map.stored(), isEmpty);

      await tester.enterText(nameField, '  ${family * 100}  ');
      await tester.pump();
      expect(find.text('Use 100 characters or fewer'), findsNothing);
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect((await map.stored()).single.name, family * 100);
    });

    testWidgets('QA S03-9 AC5: notes of 2,001 characters block Save even '
        'with every other field valid; advice (a rough fix) never does', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.75,
          longitude: -98.68,
          accuracyMeters: 1000,
        ),
      );
      expect(find.text('Accurate to about 3,281 ft'), findsOneWidget);
      expect(find.byType(FieldWarning), findsOneWidget);
      await choose(tester, typeField, 'Water source');
      await tester.enterText(notesField, 'n' * 2001);
      await tester.pump();
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(await map.stored(), isEmpty);
      await tester.enterText(notesField, '\n\n  ');
      await tester.pump();
      await save(tester);
      expect(find.byType(FeatureFormScreen), findsNothing);
      final stored = (await map.stored()).single;
      expect(stored.notes, isNull);
      expect(stored.type, 'waterSource');
    });

    testWidgets('QA S03-9 AC6 (D2, D15): the saved row has a UUID v4, both '
        "stamps from the clock and this install's user, no delete, and "
        'canonical GeoJSON rounded to 6 decimals with no trailing zero', (
      tester,
    ) async {
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      await pointAtMyLocation(tester);
      await answer(
        tester,
        map,
        const LocationFound(
          latitude: 30.12345650000001,
          longitude: -98.0000004,
          accuracyMeters: 5,
        ),
      );
      expect(find.text('30.12346, -98.00000'), findsOneWidget);
      await choose(tester, typeField, 'Gate');
      await save(tester);
      final row = (await map.stored()).single;
      expect(row.geometry, '{"type":"Point","coordinates":[-98,30.123457]}');
      expect(
        row.id,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
            r'[0-9a-f]{12}$',
          ),
        ),
      );
      expect(row.createdAt, map.app.now);
      expect(row.updatedAt, map.app.now);
      final user = await map.app.settings.currentUserId();
      expect(user, startsWith('local:'));
      expect(row.createdBy, user);
      expect(row.updatedBy, user);
      expect(row.deletedAt, isNull);
      expect(row.activity, isNull);
      expect(row.practiceKey, isNull);
    });
  });

  group('QA S03-9 (NFR-8): GPS only while adding', () {
    testWidgets('QA S03-9 (NFR-8): opening the map, switching tabs, a '
        'long-press, the crosshair, placing, saving and the form ask for no '
        'position; "Point at my location" and "Go to my location" ask once '
        'each', (tester) async {
      final platform = FakeGeolocatorPlatform();
      final map = await pumpWithGeolocator(tester, platform);
      await tester.tap(navTab('Home'));
      await tester.pumpAndSettle();
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();
      await choose(tester, typeField, 'Feeder');
      await save(tester);
      await waitOutSnackBar(tester);
      await openSheet(tester);
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, CrosshairTexts.placePoint),
      );
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(platform.calls, isEmpty);

      await tapPointAtMyLocation(tester);
      await tester.pumpAndSettle();
      expect(
        platform.calls.where((c) => c == 'getCurrentPosition'),
        hasLength(1),
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await waitOutSnackBar(tester);
      await tester.tap(find.byTooltip('Go to my location'));
      await tester.pumpAndSettle();
      expect(
        platform.calls.where((c) => c == 'getCurrentPosition'),
        hasLength(2),
      );
      expect(platform.calls, isNot(contains('getPositionStream')));
    });
  });

  group('QA S03-9 AC7: the form at 2.0x text on a 320 dp phone', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S03-9 AC5 AC7: at 2.0x on 320 x 568 (${brightness.name}) '
          'the form has no overflow, its menus open, every control is 48 dp, '
          'and the guidelines pass top to bottom', (tester) async {
        final semantics = tester.ensureSemantics();
        final fonts = materialFonts();
        if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf');
        await tester.runAsync(() => loadRoboto(fonts));
        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        final map = PointTestApp();
        await map.property('Rocking R');
        await map.pump(tester);
        await openMap(tester);
        await pointAtMyLocation(tester);
        await answer(
          tester,
          map,
          const LocationFound(
            latitude: 30.751024,
            longitude: -98.675413,
            accuracyMeters: 48.77,
          ),
        );
        expect(tester.takeException(), isNull);
        await choose(tester, typeField, 'Nest box or bird house');
        expect(tester.takeException(), isNull);
        await choose(tester, activityField(), 'Supplemental shelter');
        expect(tester.takeException(), isNull);
        await tester.enterText(notesField, 'By the windmill ' * 8);
        await tester.pumpAndSettle();

        final save = find.widgetWithText(FilledButton, FeatureFormTexts.save);
        expect(tester.getSize(save).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(save).width, greaterThanOrEqualTo(48));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        for (final field in [typeField, activityField(), nameField]) {
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          expect(tester.getSize(field).height, greaterThanOrEqualTo(48));
        }
        await tester.ensureVisible(find.byType(FieldWarning));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Your position is only accurate to about 160 ft'),
          findsOneWidget,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    for (final phone in const [Size(320, 568), Size(360, 740)]) {
      testWidgets('QA S03-9 AC1 AC7: "Add to the map" at 2.0x on a '
          '${phone.width.toInt()} dp phone: both rows are 56 dp, reachable '
          'by scrolling, and the guidelines pass', (tester) async {
        final semantics = tester.ensureSemantics();
        await useLargeText(tester, phone: phone, scale: 2);
        await pumpMap(tester, Mode.feature);
        await openSheet(tester);
        for (final key in const [
          'add-point-at-my-location',
          'add-point-at-center',
        ]) {
          final row = find.byKey(ValueKey(key));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          expect(tester.getSize(row).height, greaterThanOrEqualTo(56));
          expect(visibleRect(tester, row), tester.getRect(row));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        }
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }
  });

  group('QA S03-9 AC4 (D03-140): the crosshair offline', () {
    for (final phone in const [
      Size(320, 568),
      Size(360, 740),
      Size(412, 915),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'QA S03-9 AC4 (D03-140): offline, at ${scale}x on a '
          '${phone.width.toInt()} x ${phone.height.toInt()} dp phone, no '
          'overlay covers the crosshair, and a drag on it pans the map',
          (tester) async {
            await useLargeText(tester, phone: phone, scale: scale);
            await pumpMap(tester, Mode.placing);
            final mapRect = tester.getRect(find.byType(MapSurface));
            final cross = Rect.fromCenter(
              center: mapRect.center,
              width: MapCrosshair.size,
              height: MapCrosshair.size,
            );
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
              banner.overlaps(cross),
              isFalse,
              reason: 'the banner $banner covers the crosshair $cross',
            );
            for (final tip in ['Zoom in', 'Zoom out', 'Go to my location']) {
              expect(
                tester.getRect(find.byTooltip(tip)).overlaps(cross),
                isFalse,
                reason: tip,
              );
            }
            final controller = tester
                .widget<MapSurface>(find.byType(MapSurface))
                .controller;
            final before = controller.center;
            await tester.dragFrom(mapRect.center, const Offset(20, -30));
            await tester.pumpAndSettle();
            expect(controller.center, isNot(before));
          },
          skip: false, // D03-140
        );
      }
    }
  });
}
