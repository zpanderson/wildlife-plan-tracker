// QA round 25 (S04-34 and D04-13's fix) on the Map tab, with the fake
// surface:
// - D04-13: another property becomes current while the offer reads the
//   property after the boundary's write (`_offerBoundaryAcres`' second
//   check); and "Edit shape" from the boundary's sheet while the boundary
//   is read (`_openBoundary`, which reads `widget.property` after an
//   await).
// - AC6: the filter sheet's chips after two overlapping saves that fail,
//   and a save that fails once the sheet has closed; an error that isn't a
//   refusal still surfaces.
// - AC7: `SheetMessenger` takes no taps or drags, and a screen reader gets
//   the message and the sheet's buttons.
// - AC8: a refusal by the limit of two prepared photos keeps its own
//   message.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'dart:async';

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
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart'
    show photoIntakeProvider;
import 'package:wildlife_plan_tracker/core/data/place_writes.dart'
    show PlaceChange, ShownDates;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show Placement;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart'
    show PhotoTarget, overLimitMessage;
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';

import '../../support/boundary_box_helpers.dart'
    show GatedBoundaryPlaces, boundaryDeleteBox, removeFromEveryYear, tapBox;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart'
    show
        boundaryArea,
        dialogButton,
        openBoundary,
        sheetButton,
        stored,
        tapSheet;
import 'draw_shapes_test.dart' show editBar;
import 'feature_sheet_test.dart' show inSheet, openFeature, ranch, sheet;
import 'map_filters_test.dart'
    show activityChip, closeSheet, drawn, filtersSheet, openFilters, tapChip;
import 'map_messages_test.dart'
    show RefusingProperties, mapTabSnackBar, sheetSnackBar;
import 'shape_edit_round24_qa_test.dart'
    show GatedProperties, frames, offerTitle;

/// A filter store whose saves wait for the next gate in [gates] (one per
/// save, in order) and then throw [error].
class _HeldRefusingStore extends MapFilterStore {
  _HeldRefusingStore(super.settings, {required this.error});

  final Object error;
  final gates = <Completer<void>>[];

  @override
  Future<void> save(String propertyId, MapFilter filter) async {
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    throw error;
  }
}

/// The boundary's place writes, arming [_HeldReads]' next `getById` once
/// each has written, as its `setBoundary` does. Added on 2026-12-06 by
/// S05-8: the boundary's "Edit shape" saves through them
/// (`boundaryPlaces.fix`), not `setBoundary`.
class _ArmingPlaces extends GatedBoundaryPlaces {
  _ArmingPlaces(this.reads) : super(reads);

  final _HeldReads reads;

  @override
  Future<List<Placement>> change(
    String parentId,
    ShownDates? shown,
    List<Placement> Function(PlaceChange c) rowsAfter,
  ) async {
    final rows = await super.change(parentId, shown, rowsAfter);
    reads._holdNextGetById = true;
    return rows;
  }
}

/// A property repository whose next `getById` (armed by the boundary's
/// write) or next `getBoundary` (armed by [holdBoundaryRead]) waits for
/// its gate.
class _HeldReads extends GatedProperties {
  _HeldReads(super.db, {required super.clock});

  late final _arming = _ArmingPlaces(this);

  @override
  _ArmingPlaces get boundaryPlaces => _arming;

  Completer<void>? readGate;
  var _holdNextGetById = false;
  Completer<void>? boundaryReadGate;

  @override
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final saved = await super.setBoundary(propertyId, area);
    _holdNextGetById = true;
    return saved;
  }

  @override
  Future<Property?> getById(String id) async {
    if (_holdNextGetById) {
      _holdNextGetById = false;
      readGate = Completer<void>();
      await readGate!.future;
    }
    return super.getById(id);
  }

  void holdBoundaryRead() => boundaryReadGate = Completer<void>();

  @override
  Future<BoundaryReading> getBoundary(String propertyId) async {
    final gate = boundaryReadGate;
    if (gate != null) {
      boundaryReadGate = null;
      await gate.future;
    }
    return super.getBoundary(propertyId);
  }
}

/// A feature service whose photo saves throw [error].
class _RefusingPhotos extends FeatureService {
  _RefusingPhotos(FeatureTestApp map, {required this.error})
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

/// "Hilltop Ranch" (264.3 total acres, S03-6 AC5's rectangle as its
/// boundary) current on the Map tab, "Creek Place" (100 total acres,
/// no boundary) beside it, and the property reads held by [_HeldReads].
Future<(FeatureTestApp, Property, Property, _HeldReads)> _heldHilltop(
  WidgetTester tester,
) async {
  final map = FeatureTestApp();
  final hilltop = await map.app.addProperty('Hilltop Ranch', totalAcres: 264.3);
  final creek = await map.app.addProperty('Creek Place', totalAcres: 100);
  await map.app.setLastProperty(hilltop.id);
  await map.feeder(hilltop.id, 'Feeder 1', at: gp(30.005, -97.995));
  await map.db.customStatement(
    'UPDATE properties SET boundary = ? WHERE id = ?',
    [toGeoJson(boundaryArea), hilltop.id],
  );
  final properties = _HeldReads(map.db, clock: map.app.clock);
  await _pump(tester, map, [
    propertyRepositoryProvider.overrideWithValue(properties),
  ]);
  return (map, hilltop, creek, properties);
}

bool _selected(WidgetTester tester, Activity activity) =>
    tester.widget<FilterChip>(activityChip(activity)).selected;

Finder get _changeFailed => find.text(photoChangeFailedMessage);

void main() {
  group('QA S04-34 D04-13 (retest): the offer\'s second check', () {
    testWidgets('QA S04-34 D04-13: Creek Place becomes current (S04-5\'s '
        'route) while the offer reads Hilltop Ranch after the boundary\'s '
        'write: nothing is offered, and Creek Place\'s total acres stay', (
      tester,
    ) async {
      final (map, hilltop, creek, properties) = await _heldHilltop(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, 'Edit shape');
      map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.98)]);
      await tester.pump();
      await tester.tap(
        find.descendant(of: editBar, matching: find.text('Save')),
      );
      await frames(tester);
      expect(properties.readGate, isNotNull, reason: 'the offer reads');
      expect(find.text(offerTitle), findsNothing);

      await map.app.setLastProperty(creek.id);
      await frames(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
      properties.readGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text(offerTitle), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await stored(map, creek.id)).totalAcres, 100);
      expect((await stored(map, hilltop.id)).totalAcres, 264.3);
      expect(
        (await stored(map, hilltop.id)).boundary,
        isNot(toGeoJson(boundaryArea)),
        reason: "Hilltop's boundary is saved",
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-34 (D04-14): "Edit shape" while the boundary is read', () {
    /// "Edit shape" tapped on Hilltop Ranch's boundary sheet with the
    /// boundary's read held, and Creek Place made current (S04-5's route)
    /// meanwhile; returns the read's gate.
    Future<(FeatureTestApp, Property, Property, Completer<void>)>
    switchDuringRead(WidgetTester tester) async {
      final (map, hilltop, creek, properties) = await _heldHilltop(tester);
      await openBoundary(tester, map);
      properties.holdBoundaryRead();
      final gate = properties.boundaryReadGate!;
      await tapSheet(tester, 'Edit shape');
      expect(find.byType(BoundarySheet), findsNothing);
      // Changed on 2026-12-06 by S05-8: "Edit shape" starts from the outline
      // the view draws (a past year's included), read with no wait, so
      // there is no read to hold: the edit starts at once, and Creek Place
      // becoming current right after it ends it (D25). Was "the read
      // waits", with the gate taken.
      expect(properties.boundaryReadGate, isNotNull, reason: 'no read');
      expect(editBar, findsOneWidget, reason: 'the edit starts at once');
      await map.app.setLastProperty(creek.id);
      await frames(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(editBar, findsNothing);
      return (map, hilltop, creek, gate);
    }

    testWidgets('QA S04-34 D04-14: when Creek Place becomes current while '
        '"Edit shape" reads Hilltop Ranch\'s boundary, no edit opens on '
        'Creek Place\'s map', (tester) async {
      final (map, _, creek, gate) = await switchDuringRead(tester);
      gate.complete();
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect((await stored(map, creek.id)).boundary, isNull);
      // D04-14 fixed (2026-12-05, S04-47's batch): unskipped, and the "(as
      // built)" test that showed the edit opening on Creek Place's map was
      // deleted.
    });
  });

  group('QA S04-34 AC6: the filter sheet\'s chips', () {
    // Changed on 2026-12-05 by S04-35 AC15 (observation 96): the chips now
    // end showing the filter last known to be stored. Was "(as built,
    // observation 96): … the second save's failure puts the chips back to
    // the first tap, which was never stored", expecting Supplemental food
    // shown hidden.
    testWidgets(
      'QA S04-34 AC6 (observation 96, S04-35 AC15): two chip taps whose '
      'saves both fail, the first ending first: the chips go back to the '
      'stored filter',
      (tester) async {
        final (map, property, _) = await ranch();
        await map.feeder(property.id, 'Feeder 1');
        final store = _HeldRefusingStore(
          map.app.settings,
          error: Exception('x'),
        );
        await _pump(tester, map, [
          mapFilterStoreProvider.overrideWithValue(store),
        ]);
        await openFilters(tester);
        await tapChip(tester, activityChip(Activity.supplementalFood));
        await tapChip(tester, activityChip(Activity.habitatControl));
        expect(store.gates, hasLength(2));
        expect(_selected(tester, Activity.supplementalFood), isFalse);
        expect(_selected(tester, Activity.habitatControl), isFalse);

        store.gates[0].complete();
        await tester.pumpAndSettle();
        store.gates[1].complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_changeFailed, findsOneWidget);
        expect(
          await MapFilterStore(map.app.settings).load(property.id),
          MapFilter.none(),
        );
        // The stored filter hides nothing, and so do the chips.
        expect(_selected(tester, Activity.supplementalFood), isTrue);
        expect(_selected(tester, Activity.habitatControl), isTrue);
      },
    );

    testWidgets('QA S04-34 AC6: two chip taps whose saves both fail, the '
        'second ending first: the chips go back to the stored filter', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      await map.feeder(property.id, 'Feeder 1');
      final store = _HeldRefusingStore(map.app.settings, error: Exception('x'));
      await _pump(tester, map, [
        mapFilterStoreProvider.overrideWithValue(store),
      ]);
      await openFilters(tester);
      await tapChip(tester, activityChip(Activity.supplementalFood));
      await tapChip(tester, activityChip(Activity.habitatControl));
      store.gates[1].complete();
      await tester.pumpAndSettle();
      store.gates[0].complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_selected(tester, Activity.supplementalFood), isTrue);
      expect(_selected(tester, Activity.habitatControl), isTrue);
    });

    // Changed on 2026-12-05 by S04-35 AC15 (observation 97): the failure
    // now shows in the Map tab's messenger. Was "(as built, observation
    // 97): … says nothing, in the sheet or the Map tab", expecting no snack
    // bar.
    testWidgets('QA S04-34 AC6 (observation 97, S04-35 AC15): a chip\'s save '
        'that fails after the filter sheet has closed says so in the Map '
        'tab; the map and the stored filter stay', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final store = _HeldRefusingStore(map.app.settings, error: Exception('x'));
      await _pump(tester, map, [
        mapFilterStoreProvider.overrideWithValue(store),
      ]);
      await openFilters(tester);
      await tapChip(tester, activityChip(Activity.supplementalFood));
      await closeSheet(tester);
      expect(filtersSheet, findsNothing);

      store.gates.single.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.widgetWithText(SnackBar, photoChangeFailedMessage),
        findsOneWidget,
      );
      expect(drawn(map), contains(feeder.id));
      expect(
        await MapFilterStore(map.app.settings).load(property.id),
        MapFilter.none(),
      );
    });

    testWidgets('QA S04-34 AC6: a chip\'s save that fails with an error '
        'that isn\'t a refusal (an UnsupportedError) still surfaces, and '
        'says nothing', (tester) async {
      final (map, property, _) = await ranch();
      await map.feeder(property.id, 'Feeder 1');
      final store = _HeldRefusingStore(
        map.app.settings,
        error: UnsupportedError('a bug'),
      );
      await _pump(tester, map, [
        mapFilterStoreProvider.overrideWithValue(store),
      ]);
      await openFilters(tester);
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tester.tap(activityChip(Activity.supplementalFood));
        await tester.pump();
        store.gates.single.complete();
        await tester.pump();
      }, (error, _) => errors.add(error));
      await tester.pumpAndSettle();
      expect(errors, [isUnsupportedError]);
      expect(_changeFailed, findsNothing);
    });
  });

  group('QA S04-34 AC7: SheetMessenger over an open sheet', () {
    testWidgets('QA S04-34 AC7: on a feature sheet showing "The feature '
        'couldn\'t be deleted.", a drag that starts on the message moves '
        'the sheet, and a tap on the message reaches what is under it', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final service = _RefusingDeletes(map);
      await _pump(tester, map, [
        featureServiceProvider.overrideWithValue(service),
      ]);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      final message = sheetSnackBar(sheet);
      expect(message, findsOneWidget);
      // "Delete" was scrolled into view, so the sheet's list is scrolled: a
      // drag down that starts on the message scrolls it back. (S05-5,
      // 2026-12-06: the sheet's button is now "Remove".)
      final delete = find.descendant(of: sheet, matching: find.text('Edit'));
      final before = tester.getTopLeft(delete).dy;
      await tester.dragFrom(tester.getCenter(message), const Offset(0, 80));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(delete).dy,
        greaterThan(before),
        reason: 'the drag reached the sheet\'s list (from $before)',
      );
      expect(sheet, findsOneWidget);
      // Nothing in the message area takes the tap itself.
      final hit = tester.hitTestOnBinding(tester.getCenter(message));
      expect(
        hit.path.any(
          (entry) =>
              entry.target is RenderBox &&
              tester
                  .renderObjectList(message)
                  .contains(entry.target as RenderObject),
        ),
        isFalse,
      );
    });

    testWidgets('QA S04-34 AC7: a screen reader gets the message over the '
        'boundary sheet as a live region, and the sheet\'s buttons keep '
        'their tap action', (tester) async {
      final semantics = tester.ensureSemantics();
      final map = await _refusingHilltop(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, BoundaryTexts.delete);
      // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
      // asks "No boundary from" or "Remove it from every year"; the old
      // "Delete" is "Remove it from every year", which removes every row.
      await tapBox(tester, removeFromEveryYear);
      expect(sheetSnackBar(find.byType(BoundarySheet)), findsOneWidget);
      expect(mapTabSnackBar, findsNothing);

      expect(
        tester.getSemantics(
          find.descendant(
            of: sheetSnackBar(find.byType(BoundarySheet)),
            matching: find.text(BoundaryTexts.deleteFailed),
          ),
        ),
        isSemantics(isLiveRegion: true, label: BoundaryTexts.deleteFailed),
        reason: 'the message is announced',
      );
      for (final label in ['Edit shape', BoundaryTexts.delete]) {
        expect(
          tester.getSemantics(sheetButton(label)),
          isSemantics(isButton: true, hasTapAction: true),
          reason: label,
        );
      }
      semantics.dispose();
    });
    testWidgets('QA S04-34 AC7 (as built, observation 98): at 360 x 640 dp, '
        '"The boundary couldn\'t be deleted." over the boundary sheet covers '
        '"Delete boundary" for its 4 seconds; a tap there still reaches '
        'the button and asks again', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final map = await _refusingHilltop(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, BoundaryTexts.delete);
      // Changed on 2026-12-06 by S05-8 AC2: "Delete the property boundary?"
      // asks "No boundary from" or "Remove it from every year"; the old
      // "Delete" is "Remove it from every year", which removes every row.
      await tapBox(tester, removeFromEveryYear);
      final message = tester.getRect(sheetSnackBar(find.byType(BoundarySheet)));
      final delete = tester.getRect(sheetButton(BoundaryTexts.delete));
      expect(delete.overlaps(message), isTrue, reason: '$delete $message');
      expect(
        tester.getRect(sheetButton('Edit shape')).overlaps(message),
        isFalse,
      );
      await tester.tapAt(delete.intersect(message).center);
      await tester.pumpAndSettle();
      // Changed on 2026-12-06 by S05-8 AC2: it asks again with the box,
      // whose "Remove it from every year" was the dialog's "Delete".
      expect(boundaryDeleteBox, findsOneWidget);
      expect(removeFromEveryYear, findsOneWidget);
    });
  });

  group('QA S04-34 AC8: a refusal by the limit', () {
    testWidgets('QA S04-34 AC8: a pick of two refused by the limit (a '
        'WriteRefused with the reason limit since S05-21) keeps the limit\'s '
        'message, not "The photos couldn\'t be added."', (tester) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Home Ranch');
      final feeder = await photos.map.feeder(property.id, 'Feeder 4');
      // S05-21 AC2 (2026-12-06, D45): the limit's refusal is a WriteRefused
      // with the reason limit, and the sheet reads the reason; an
      // ArgumentError (as here before) now says "couldn't be added".
      final service = _RefusingPhotos(
        photos.map,
        error: const WriteRefused(WriteRefusalReason.limit, 'over the limit'),
      );
      await _pump(tester, photos.map, [
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(photos.attachments),
        featureServiceProvider.overrideWithValue(service),
      ]);
      await openFeature(tester, photos.map, feeder.id);
      photos.galleryGives(['a.jpg', 'b.jpg']);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text(chooseFromGalleryLabel));
      await tester.pumpAndSettle();

      expect(service.saved, [2]);
      expect(tester.takeException(), isNull);
      expect(
        find.text(overLimitMessage(PhotoTarget.feature, 2)),
        findsOneWidget,
      );
      expect(find.text(photosFailedMessage), findsNothing);
      expect(find.text(photoFailedMessage), findsNothing);
      expect(photos.intake.discarded, hasLength(2));
      expect(service.photosPreparing(feeder.id), 0);
    });
  });
}

/// A feature service whose deletes throw.
class _RefusingDeletes extends FeatureService {
  _RefusingDeletes(FeatureTestApp map)
    : super(
        db: map.db,
        features: map.features,
        photos: PhotoRepository(
          map.db,
          clock: map.app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );

  @override
  Future<DateTime?> softDelete(String featureId) async =>
      throw Exception('disk full');
}

/// "Hilltop Ranch" with its boundary, whose boundary delete refuses.
Future<FeatureTestApp> _refusingHilltop(WidgetTester tester) async {
  final map = FeatureTestApp();
  final property = await map.app.addProperty('Hilltop Ranch', totalAcres: 250);
  await map.app.setLastProperty(property.id);
  await map.feeder(property.id, 'Feeder 1', at: gp(30.005, -97.995));
  await map.db.customStatement(
    'UPDATE properties SET boundary = ? WHERE id = ?',
    [toGeoJson(boundaryArea), property.id],
  );
  await _pump(tester, map, [
    propertyRepositoryProvider.overrideWithValue(
      RefusingProperties(map.db, clock: map.app.clock),
    ),
  ]);
  return map;
}
