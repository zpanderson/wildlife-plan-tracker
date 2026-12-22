// S04-34 on the Map tab: a refused or failed write shows a message.
// - AC2: the Move save, refused with an `ArgumentError` or a `StateError`.
// - AC4: "Delete boundary", refused with a `StateError` (or an
//   `ArgumentError`).
// - AC6: "Show" (the sheet's), a chip in the filter sheet, its "Show
//   everything", and the filter bar's "Clear", when the filter can't be
//   saved.
// - AC7: a feature sheet's failed "Delete" shows over the open sheet.
// - AC8: a failed save of prepared photos: plural for two or more.
// S05-21 AC2 (D45): "Add photos" chooses the limit's message by the
// refusal's reason (`WriteRefused`, `limit`), never by the error's class.
// With the fake map surface and fake repositories that throw.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_providers.dart'
    show attachmentServiceProvider;
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart'
    show photoIntakeProvider;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart'
    show PhotoTarget, overLimitMessage;
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/boundary_box_helpers.dart'
    show removeFromEveryYear, tapBox;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/place_write_fakes.dart';
import 'boundary_test.dart'
    show boundaryArea, dialogButton, openBoundary, setStoredBoundary, tapSheet;
import 'feature_sheet_test.dart'
    show inSheet, openFeature, ranch, sheet, sheetButton, tapSheetButton;
import 'map_filters_test.dart'
    show
        activityChip,
        drawn,
        filterBar,
        filtersSheet,
        openFilters,
        storedFilter,
        tapChip;
import 'map_messages_test.dart' show expectOverSheet, mapTabSnack;
import 'show_hidden_feature_test.dart'
    show hiddenLine, hiddenShow, openFromEntry;

/// The errors a refused or failed write gives.
final _refusals = <(String, Object Function())>[
  ('an Exception', () => Exception('disk full')),
  ('an ArgumentError', () => ArgumentError('refused')),
  ('a StateError', () => StateError('gone')),
];

/// A feature repository whose shape writes throw [error].
///
/// Changed on 2026-12-06 by S05-4: "Move" saves through the place writes
/// (`places.fix`, `places.moved`), not `setGeometry`, so those are what
/// throw and are counted.
class _RefusingFeatures extends GatedPlacesFeatures {
  _RefusingFeatures(super.db, {required super.clock, required Object error}) {
    places.error = error;
  }

  int get writes => places.writes;
}

/// A property repository whose boundary delete throws [error].
class _RefusingProperties extends PropertyRepository {
  _RefusingProperties(super.db, {required super.clock, required this.error})
    : super(currentUserId: () async => 'local:test-user');

  final Object error;

  @override
  Future<Property> clearBoundary(String propertyId) async => throw error;
}

/// A filter store whose saves throw [error].
class _RefusingStore extends MapFilterStore {
  _RefusingStore(super.settings, {required this.error});

  final Object error;
  var saves = 0;

  @override
  Future<void> save(String propertyId, MapFilter filter) async {
    saves++;
    throw error;
  }
}

/// A feature service whose deletes and photo saves throw [error].
class _RefusingFeatureService extends FeatureService {
  _RefusingFeatureService(FeatureTestApp map, {required this.error})
    : super(
        db: map.db,
        features: map.features,
        photos: PhotoRepository(
          map.db,
          clock: map.app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );

  final Object error;
  final saved = <int>[];

  @override
  Future<DateTime?> softDelete(String featureId) async => throw error;

  @override
  Future<List<Photo>> addPhotos(
    String featureId,
    List<PreparedPhoto> prepared, {
    PhotoPreparation? preparation,
  }) async {
    saved.add(prepared.length);
    preparation?.end();
    throw error;
  }
}

/// A feature service whose photo save first fills the feature to 20 with
/// photos stored meanwhile (another writer), then saves as the app does,
/// so the repository's own limit refuses it (S05-21 AC2).
class _FilledMeanwhile extends FeatureService {
  _FilledMeanwhile(FeatureTestApp map)
    : super(
        db: map.db,
        features: map.features,
        photos: PhotoRepository(
          map.db,
          clock: map.app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );

  Object? refusal;

  @override
  Future<List<Photo>> addPhotos(
    String featureId,
    List<PreparedPhoto> prepared, {
    PhotoPreparation? preparation,
  }) async {
    final feature = (await features.getFeature(featureId))!;
    await photos.addAll([
      for (var i = 0; i < 20; i++) preparedPhoto(feature.propertyId),
    ], featureId: featureId);
    try {
      return await super.addPhotos(
        featureId,
        prepared,
        preparation: preparation,
      );
    } catch (error) {
      refusal = error;
      rethrow;
    }
  }
}

/// [map] pumped with [extra] overrides, on the Map tab.
Future<void> _pump(
  WidgetTester tester,
  FeatureTestApp map,
  List<Override> extra,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        ...extra,
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
}

/// "The change couldn't be saved." in the Map tab's own messenger.
Finder get _mapTabChangeFailed => mapTabSnack(photoChangeFailedMessage);

void main() {
  group('S04-34 AC2: the Move save refused', () {
    for (final (name, error) in _refusals) {
      // Renamed on 2026-12-06 by S05-4: the write is the place write
      // ("Move" on the day a feature was added is a fix), not setGeometry.
      testWidgets('S04-34 AC2: when the Move write refuses with $name, "The '
          'point couldn\'t be moved." shows, nothing is thrown, and the point '
          'stays where it was stored', (tester) async {
        final (map, property, _) = await ranch();
        final feeder = await map.feeder(
          property.id,
          'Feeder 4',
          at: gp(30.75, -98.67),
        );
        final features = _RefusingFeatures(
          map.db,
          clock: map.app.clock,
          error: error(),
        );
        await _pump(tester, map, [
          mapFeatureRepositoryProvider.overrideWithValue(features),
        ]);
        final stored = (await map.row(feeder.id)).geometry;
        await openFeature(tester, map, feeder.id);
        await tapSheetButton(tester, 'Move');
        map.surface.dragMarker(feeder.id, gp(30.76, -98.68));
        await tester.pump();
        map.surface.endMarkerDrag(feeder.id);
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
        await tester.pumpAndSettle();

        expect(features.writes, 1);
        expect(tester.takeException(), isNull);
        expect(mapTabSnack(MoveTexts.saveFailed), findsOneWidget);
        expect(
          (await map.row(feeder.id)).geometry,
          stored,
          reason: 'nothing was written',
        );
      });
    }
  });

  group('S04-34 AC4: "Delete boundary" refused', () {
    for (final (name, error) in _refusals.skip(1)) {
      testWidgets('S04-34 AC4: when clearBoundary refuses with $name, "The '
          'boundary couldn\'t be deleted." shows over the open sheet, nothing '
          'is thrown, and the boundary stays', (tester) async {
        final map = FeatureTestApp();
        final property = await map.app.addProperty(
          'Hilltop Ranch',
          totalAcres: 264.3,
        );
        await map.app.setLastProperty(property.id);
        await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
        await setStoredBoundary(map, property.id, toGeoJson(boundaryArea));
        await _pump(tester, map, [
          propertyRepositoryProvider.overrideWithValue(
            _RefusingProperties(map.db, clock: map.app.clock, error: error()),
          ),
        ]);
        await openBoundary(tester, map);
        await tapSheet(tester, BoundaryTexts.delete);
        // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
        // asks "No boundary from" or "Remove it from every year"; the old
        // "Delete" is "Remove it from every year", which removes every row.
        await tapBox(tester, removeFromEveryYear);

        expect(tester.takeException(), isNull);
        expect(find.byType(BoundarySheet), findsOneWidget);
        expectOverSheet(
          tester,
          find.byType(BoundarySheet),
          BoundaryTexts.deleteFailed,
        );
        expect(map.surface.scene.boundary, isNotEmpty);
      });
    }
  });

  group('S04-34 AC6: a filter that can\'t be saved', () {
    for (final (name, error) in _refusals) {
      testWidgets('S04-34 AC6: a chip in the filter sheet whose save fails '
          'with $name: "The change couldn\'t be saved." shows over the sheet, '
          'the chip goes back, and the map and the stored filter stay as '
          'they were', (tester) async {
        final (map, property, _) = await ranch();
        final feeder = await map.feeder(property.id, 'Feeder 1');
        final store = _RefusingStore(map.app.settings, error: error());
        await _pump(tester, map, [
          mapFilterStoreProvider.overrideWithValue(store),
        ]);
        expect(drawn(map), contains(feeder.id));
        await openFilters(tester);
        final chip = activityChip(Activity.supplementalFood);
        expect(tester.widget<FilterChip>(chip).selected, isTrue);

        await tapChip(tester, chip);
        expect(store.saves, 1);
        expect(tester.takeException(), isNull);
        expectOverSheet(tester, filtersSheet, photoChangeFailedMessage);
        expect(_mapTabChangeFailed, findsNothing);
        expect(
          tester.widget<FilterChip>(chip).selected,
          isTrue,
          reason: 'the chip shows what is stored',
        );
        expect(drawn(map), contains(feeder.id));
        expect(await storedFilter(map, property.id), MapFilter.none());
      });
    }

    testWidgets('S04-34 AC6: "Show everything" whose save fails says so over '
        'the sheet, and the chips and the map stay as they were', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final hiding = MapFilter(hiddenActivities: [Activity.supplementalFood]);
      await MapFilterStore(map.app.settings).save(property.id, hiding);
      final store = _RefusingStore(map.app.settings, error: StateError('x'));
      await _pump(tester, map, [
        mapFilterStoreProvider.overrideWithValue(store),
      ]);
      expect(drawn(map), isNot(contains(feeder.id)));
      await openFilters(tester);
      await tapChip(
        tester,
        find.widgetWithText(OutlinedButton, MapFilterTexts.showEverything),
      );
      expect(store.saves, 1);
      expectOverSheet(tester, filtersSheet, photoChangeFailedMessage);
      expect(
        tester
            .widget<FilterChip>(activityChip(Activity.supplementalFood))
            .selected,
        isFalse,
      );
      expect(drawn(map), isNot(contains(feeder.id)));
      expect(await storedFilter(map, property.id), hiding);
    });

    for (final (name, error) in _refusals) {
      testWidgets('S04-34 AC6: the filter bar\'s "Clear" whose save fails '
          'with $name says "The change couldn\'t be saved." in the Map tab, '
          'and the bar, the map and the stored filter stay', (tester) async {
        final (map, property, _) = await ranch();
        final feeder = await map.feeder(property.id, 'Feeder 1');
        await map.feeder(property.id, 'Feeder 2');
        await map.add(
          property.id,
          'Gate',
          PointGeometry(gp(30.75, -98.66)),
          type: MapFeatureType.gate,
        );
        final hiding = MapFilter(hiddenActivities: [Activity.supplementalFood]);
        await MapFilterStore(map.app.settings).save(property.id, hiding);
        final store = _RefusingStore(map.app.settings, error: error());
        await _pump(tester, map, [
          mapFilterStoreProvider.overrideWithValue(store),
        ]);
        expect(filterBar, findsOneWidget);
        await tester.tap(
          find.descendant(of: filterBar, matching: find.text('Clear')),
        );
        await tester.pumpAndSettle();

        expect(store.saves, 1);
        expect(tester.takeException(), isNull);
        expect(_mapTabChangeFailed, findsOneWidget);
        expect(filterBar, findsOneWidget);
        expect(drawn(map), isNot(contains(feeder.id)));
        expect(await storedFilter(map, property.id), hiding);
      });
    }

    for (final (name, error) in _refusals.skip(1)) {
      testWidgets('S04-34 AC6: the sheet\'s "Show" whose save fails with '
          '$name says so over the open sheet; the line, the map and the '
          'stored filter stay', (tester) async {
        final (map, property, practices) = await ranch();
        final feeder = await map.feeder(property.id, 'Feeder 1');
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2025, 6, 1),
        );
        await map.links.setFeatures(entry.id, [feeder.id]);
        final hiding = MapFilter(hiddenActivities: [Activity.supplementalFood]);
        await MapFilterStore(map.app.settings).save(property.id, hiding);
        final store = _RefusingStore(map.app.settings, error: error());
        await _pump(tester, map, [
          mapFilterStoreProvider.overrideWithValue(store),
        ]);
        await openFromEntry(tester, entry.id, 'Feeder 1');
        expect(hiddenLine, findsOneWidget);
        await tester.tap(hiddenShow);
        await tester.pumpAndSettle();

        expect(store.saves, 1);
        expect(tester.takeException(), isNull);
        expectOverSheet(tester, sheet, photoChangeFailedMessage);
        expect(hiddenLine, findsOneWidget);
        expect(drawn(map), isNot(contains(feeder.id)));
        expect(await storedFilter(map, property.id), hiding);
      });
    }
  });

  group('S04-34 AC7: a feature sheet\'s failed delete', () {
    testWidgets('S04-34 AC7: "The feature couldn\'t be deleted." shows over '
        'the open sheet, where it can be read, not under it in the Map tab; '
        'it goes with the sheet', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await _pump(tester, map, [
        featureServiceProvider.overrideWithValue(
          _RefusingFeatureService(map, error: Exception('disk full')),
        ),
      ]);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(sheet, findsOneWidget);
      expectOverSheet(tester, sheet, FeatureSheetTexts.deleteFailed);
      expect(mapTabSnack(FeatureSheetTexts.deleteFailed), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      // The sheet still works under the message: "Delete" takes a tap and
      // asks again (S05-5, 2026-12-06: the button is "Remove", and its
      // box asks).
      // 2026-12-21 (S09-2): "Remove" is under "Edit".
      expect(sheetButton('Edit').hitTestable(), findsOneWidget);
      await removeFromSheet(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();

      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(drawn(map), contains(feeder.id));
    });
  });

  group('S04-34 AC8: a failed save of prepared photos', () {
    Future<(PhotoTestApp, _RefusingFeatureService, StoredMapFeature)> open(
      WidgetTester tester,
      Object error,
    ) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Home Ranch');
      final feeder = await photos.map.feeder(property.id, 'Feeder 4');
      final service = _RefusingFeatureService(photos.map, error: error);
      await _pump(tester, photos.map, [
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(photos.attachments),
        featureServiceProvider.overrideWithValue(service),
      ]);
      await openFeature(tester, photos.map, feeder.id);
      return (photos, service, feeder);
    }

    Future<void> pick(
      WidgetTester tester,
      PhotoTestApp photos,
      List<String> names,
    ) async {
      photos.galleryGives(names);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text(chooseFromGalleryLabel));
      await tester.pumpAndSettle();
    }

    for (final (name, error) in [_refusals[0], _refusals[2]]) {
      testWidgets('S04-34 AC8: a gallery pick of two whose save fails with '
          '$name says "The photos couldn\'t be added. Try again."; nothing '
          'says a photo was added, the files are discarded and none is '
          'being prepared', (tester) async {
        final (photos, service, feeder) = await open(tester, error());
        await pick(tester, photos, ['a.jpg', 'b.jpg']);

        expect(service.saved, [2]);
        expect(tester.takeException(), isNull);
        expect(mapTabSnack(photosFailedMessage), findsOneWidget);
        expect(find.text(photoFailedMessage), findsNothing);
        expect(find.textContaining('photos added'), findsNothing);
        expect(photos.intake.discarded.map((p) => p.fileName), [
          'a.jpg',
          'b.jpg',
        ]);
        expect(service.photosPreparing(feeder.id), 0);
      });

      testWidgets('S04-34 AC8: a gallery pick of one whose save fails with '
          '$name still says "The photo couldn\'t be added. Try again."', (
        tester,
      ) async {
        final (photos, service, feeder) = await open(tester, error());
        await pick(tester, photos, ['a.jpg']);

        expect(service.saved, [1]);
        expect(tester.takeException(), isNull);
        expect(mapTabSnack(photoFailedMessage), findsOneWidget);
        expect(find.text(photosFailedMessage), findsNothing);
        expect(photos.intake.discarded.map((p) => p.fileName), ['a.jpg']);
        expect(service.photosPreparing(feeder.id), 0);
      });
    }

    testWidgets('S04-34 AC8: a pick of three where only one could be read, '
        'whose save fails, says the photo in the singular, then the '
        'unreadable ones\' lines', (tester) async {
      final (photos, service, _) = await open(tester, Exception('disk full'));
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [preparedPhoto(target.propertyId, name: picked.first.name)],
        messages: [for (final p in picked.skip(1)) couldNotAddMessage(p.name)],
      );
      await pick(tester, photos, ['a.jpg', 'b.jpg', 'c.jpg']);

      expect(service.saved, [1]);
      expect(
        mapTabSnack(
          [
            photoFailedMessage,
            couldNotAddMessage('b.jpg'),
            couldNotAddMessage('c.jpg'),
          ].join('\n'),
        ),
        findsOneWidget,
      );
    });
  });

  group('S05-21 AC2: "Add photos" chooses the limit\'s message by the '
      'reason', () {
    Future<void> pick(
      WidgetTester tester,
      PhotoTestApp photos,
      List<String> names,
    ) async {
      photos.galleryGives(names);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text(chooseFromGalleryLabel));
      await tester.pumpAndSettle();
    }

    Future<(PhotoTestApp, _RefusingFeatureService)> open(
      WidgetTester tester,
      Object error,
    ) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Home Ranch');
      final feeder = await photos.map.feeder(property.id, 'Feeder 4');
      final service = _RefusingFeatureService(photos.map, error: error);
      await _pump(tester, photos.map, [
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(photos.attachments),
        featureServiceProvider.overrideWithValue(service),
      ]);
      await openFeature(tester, photos.map, feeder.id);
      return (photos, service);
    }

    testWidgets('S05-21 AC2: a pick of two the repository refuses by its '
        'limit (the feature filled meanwhile) says the limit\'s message; '
        'nothing is stored and the files are discarded', (tester) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Home Ranch');
      final feeder = await photos.map.feeder(property.id, 'Feeder 4');
      final service = _FilledMeanwhile(photos.map);
      await _pump(tester, photos.map, [
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(photos.attachments),
        featureServiceProvider.overrideWithValue(service),
      ]);
      await openFeature(tester, photos.map, feeder.id);
      await pick(tester, photos, ['a.jpg', 'b.jpg']);

      expect(
        service.refusal,
        isA<WriteRefused>().having(
          (e) => e.reason,
          'reason',
          WriteRefusalReason.limit,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.text(overLimitMessage(PhotoTarget.feature, 2)),
        findsOneWidget,
      );
      expect(find.text(photosFailedMessage), findsNothing);
      expect(photos.intake.discarded.map((p) => p.fileName), [
        'a.jpg',
        'b.jpg',
      ]);
      final stored = await (photos.db.select(
        photos.db.photos,
      )..where((p) => p.mapFeatureId.equals(feeder.id))).get();
      expect(stored, hasLength(20), reason: "the other writer's only");
      expect(service.photosPreparing(feeder.id), 0);
    });

    testWidgets('S05-21 AC2: a WriteRefused with the reason limit says the '
        'limit\'s message', (tester) async {
      final (photos, service) = await open(
        tester,
        const WriteRefused(WriteRefusalReason.limit),
      );
      await pick(tester, photos, ['a.jpg', 'b.jpg']);

      expect(service.saved, [2]);
      expect(tester.takeException(), isNull);
      expect(
        find.text(overLimitMessage(PhotoTarget.feature, 2)),
        findsOneWidget,
      );
      expect(find.text(photosFailedMessage), findsNothing);
      expect(photos.intake.discarded, hasLength(2));
    });

    for (final (name, error) in <(String, Object Function())>[
      (
        'a WriteRefused with another reason (invalid)',
        () => const WriteRefused(WriteRefusalReason.invalid),
      ),
      (
        "an ArgumentError (a caption too long, as the repository's caption "
            'check throws it)',
        () => ArgumentError.value('a' * 201, 'captions', 'Too long'),
      ),
    ]) {
      testWidgets('S05-21 AC2: a refusal that isn\'t the limit, $name, says '
          '"The photos couldn\'t be added. Try again.", not the limit\'s '
          'message', (tester) async {
        final (photos, service) = await open(tester, error());
        await pick(tester, photos, ['a.jpg', 'b.jpg']);

        expect(service.saved, [2]);
        expect(tester.takeException(), isNull);
        expect(mapTabSnack(photosFailedMessage), findsOneWidget);
        expect(
          find.text(overLimitMessage(PhotoTarget.feature, 2)),
          findsNothing,
        );
        expect(photos.intake.discarded, hasLength(2));
      });
    }
  });
}
