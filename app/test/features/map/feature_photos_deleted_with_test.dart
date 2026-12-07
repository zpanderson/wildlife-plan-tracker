// S04-36 on the feature sheet: the delete dialog counts the photos being
// prepared, and photos saved after their feature is deleted go with it,
// with no message.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _sheet = find.byType(FeatureSheet);

Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);

final _add = _inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));

Finder _dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

FeatureService _service(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(featureServiceProvider);

/// Feeder 4 on Home Ranch with [saved] photos (camera ones with a copy in
/// the gallery when [camera]), and the Map tab open.
Future<(PhotoTestApp, Property, StoredMapFeature)> _feeder(
  WidgetTester tester, {
  required int saved,
  bool camera = false,
}) async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final feeder = await photos.map.feeder(
    property.id,
    'Feeder 4',
    at: gp(30.751024, -98.675413),
  );
  await photos.photos.addAll([
    for (var i = 0; i < saved; i++)
      preparedPhoto(
        property.id,
        origin: camera ? PhotoOrigin.camera : PhotoOrigin.gallery,
      ),
  ], featureId: feeder.id);
  await photos.pump(tester);
  await openMapTab(tester);
  return (photos, property, feeder);
}

Future<void> _openSheet(
  WidgetTester tester,
  PhotoTestApp photos,
  String featureId,
) async {
  photos.map.surface.tapFeature(featureId);
  await _frames(tester);
  await tester.scrollUntilVisible(
    _add,
    100,
    scrollable: _inSheet(find.byType(Scrollable)).first,
  );
  await _frames(tester);
}

Future<void> _pick(
  WidgetTester tester,
  PhotoTestApp photos,
  List<String> names,
) async {
  photos.galleryGives(names);
  await tester.tap(_add);
  await _frames(tester);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester);
}

Future<void> _closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(_sheet)).pop();
  await _frames(tester);
}

/// Taps the sheet's "Delete", leaving its dialog open. The sheet's list is
/// lazy, so it goes back to the top, where the buttons are, first.
Future<void> _tapDelete(WidgetTester tester) async {
  final scrollable = _inSheet(find.byType(Scrollable)).first;
  tester.state<ScrollableState>(scrollable).position.jumpTo(0);
  await _frames(tester);
  // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box, opens
  // today's dialog, unchanged.
  final delete = _inSheet(
    find.ancestor(
      of: find.text('Remove'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    ),
  );
  await tester.scrollUntilVisible(delete, 100, scrollable: scrollable);
  await _frames(tester);
  await tester.tap(delete);
  await _frames(tester);
  await tester.tap(find.byKey(const ValueKey('remove-delete')));
  await _frames(tester);
}

Future<List<Photo>> _rows(PhotoTestApp photos, String featureId) =>
    (photos.db.select(
      photos.db.photos,
    )..where((p) => p.mapFeatureId.equals(featureId))).get();

List<String?> _snackbarTexts() => [
  for (final element
      in find
          .descendant(of: find.byType(SnackBar), matching: find.byType(Text))
          .evaluate())
    (element.widget as Text).data,
];

/// [photo] with the id [id].
PreparedPhoto _withId(PreparedPhoto photo, String id) => PreparedPhoto(
  id: id,
  propertyId: photo.propertyId,
  origin: photo.origin,
  fileName: photo.fileName,
  type: photo.type,
  sizeBytes: photo.sizeBytes,
  contentHash: photo.contentHash,
  size: photo.size,
  displaySizeBytes: photo.displaySizeBytes,
  galleryCopy: photo.galleryCopy,
);

void main() {
  group('S04-36 AC3: the delete dialog counts the photos being prepared', () {
    testWidgets('S04-36 AC3: 3 saved and 2 being prepared from this sheet: '
        '"Its 5 photos are deleted with it."', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 5 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('S04-36 AC3: 3 saved and 2 being prepared from a sheet closed '
        'meanwhile: "Its 5 photos are deleted with it."', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      await _openSheet(tester, photos, feeder.id);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 5 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('S04-36 AC3: none being prepared: "Its 3 photos are deleted '
        'with it." as before', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      await _openSheet(tester, photos, feeder.id);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 3 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('S04-36 AC3: none saved and 2 being prepared: "Its 2 photos '
        'are deleted with it."', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 2 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets("S04-36 AC3: \"Copies in the phone's gallery stay.\" follows "
        'the saved photos only: with saved camera photos it shows', (
      tester,
    ) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3, camera: true);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 5 photos are deleted with '
          "it. Copies in the phone's gallery stay.",
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets("S04-36 AC3: \"Copies in the phone's gallery stay.\" follows "
        'the saved photos only: camera photos being prepared, with a copy '
        'in the gallery, add no gallery line', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      photos.cameraGives('IMG_0002.jpg');
      await tester.tap(_add);
      await _frames(tester);
      await tester.tap(find.text('Take photo'));
      await _frames(tester);
      expect(_service(tester).photosPreparing(feeder.id), 1);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 4 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('S04-36 AC4: photos that finish after their feature is deleted', () {
    testWidgets('S04-36 AC4: deleted from the same sheet while 2 are being '
        'prepared: when they finish, no message shows, they are stored with '
        "the feature's `deleted_at`, listed nowhere, the count goes to 0, "
        'and their files stay', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _tapDelete(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await _frames(tester);
      expect(_sheet, findsNothing);
      final deletedAt = (await photos.map.row(feeder.id)).deletedAt;
      expect(deletedAt, isNotNull);
      expect(_service(tester).photosPreparing(feeder.id), 2);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byType(SnackBar),
        findsNothing,
        reason: '${_snackbarTexts()}',
      );
      expect(find.text('2 photos added'), findsNothing);
      expect(_service(tester).photosPreparing(feeder.id), 0);
      expect(_service(tester).featuresPreparingPhotos, isEmpty);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(5));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      // Listed nowhere: none is live, so no photo list shows them.
      expect(rows.where((row) => row.deletedAt == null), isEmpty);
      expect(photos.intake.discarded, isEmpty);
    });

    testWidgets('S04-36 AC4: from a sheet closed meanwhile, the feature '
        'deleted on a sheet opened again: no message shows when they '
        'finish', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      await _openSheet(tester, photos, feeder.id);
      await _tapDelete(tester);
      expect(
        _dialogText(
          'It will be removed from the map. Its 3 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await _frames(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(
        find.byType(SnackBar),
        findsNothing,
        reason: '${_snackbarTexts()}',
      );
      expect(_service(tester).photosPreparing(feeder.id), 0);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(3));
      expect(rows.every((row) => row.deletedAt != null), isTrue);
      expect(photos.intake.discarded, isEmpty);
    });
  });

  group('S04-36 AC4 (D04-11): the gallery copy messages', () {
    for (final failed in [false, true]) {
      testWidgets('S04-36 AC4 (D04-11): a live feature\'s camera photo with '
          'its gallery copy ${failed ? 'failed' : 'refused'} still gets "1 '
          'photo added" and the gallery message', (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 1);
        photos.intake.next = (_, target, origin) => PhotoIntakeResult(
          photos: [
            preparedPhoto(
              target.propertyId,
              origin: origin,
              galleryCopy: GalleryCopyState.failed,
            ),
          ],
          galleryRefused: !failed,
          galleryFailed: failed,
        );
        await _openSheet(tester, photos, feeder.id);
        photos.cameraGives('IMG_0002.jpg');
        await tester.tap(_add);
        await _frames(tester);
        await tester.tap(find.text('Take photo'));
        await tester.pumpAndSettle();

        expect(_snackbarTexts(), [
          '${photosAddedMessage(1)}\n'
              '${failed ? galleryFailedMessage : galleryRefusedMessage}',
        ]);
        final rows = await _rows(photos, feeder.id);
        expect(rows.where((row) => row.deletedAt == null), hasLength(2));
      });
    }

    testWidgets('S04-36 AC4 (D04-11): stored deleted with its feature, the '
        'gallery message is left out but the location-off notice still '
        'shows', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = (_, target, origin) => PhotoIntakeResult(
          photos: [preparedPhoto(target.propertyId, origin: origin)],
          galleryRefused: true,
          locationOff: true,
        );
      await _openSheet(tester, photos, feeder.id);
      photos.cameraGives('IMG_0002.jpg');
      await tester.tap(_add);
      await _frames(tester);
      await tester.tap(find.text('Take photo'));
      await _frames(tester);
      await _tapDelete(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await _frames(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(_snackbarTexts(), [
        locationOffForPhotosMessage(PhotoTarget.feature),
      ]);
      final rows = await _rows(photos, feeder.id);
      expect(rows.every((row) => row.deletedAt != null), isTrue);
    });
  });

  group('S04-36 AC5: a refusal or a failed save behaves as before', () {
    testWidgets('S04-36 AC5: refused (its restore would pass 20): the files '
        'are discarded and the limit message shows', (tester) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 18);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      await photos.photos.addAll([
        preparedPhoto(property.id),
      ], featureId: feeder.id);
      expect(await _service(tester).softDelete(feeder.id), isNotNull);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, hasLength(2));
      expect(
        find.text(
          "A map feature can have up to 20 photos, so 2 weren't added.",
        ),
        findsOneWidget,
        reason: '${_snackbarTexts()}',
      );
      expect(await _rows(photos, feeder.id), hasLength(19));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    // Changed on 2026-12-05 by S04-34 AC8 (v0.4.0 observation 46): the
    // save of these two prepared photos said "The photo couldn't be added.
    // Try again." in the singular; with two or more it now says "The
    // photos couldn't be added. Try again.".
    testWidgets('S04-36 AC5, S04-34 AC8: a save of two that fails: the '
        'files are discarded and "The photos couldn\'t be added. Try '
        'again." shows', (tester) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake
        ..hold = Completer<void>()
        // The second has a saved photo's id, so its row can't be written.
        ..next = (_, target, origin) => PhotoIntakeResult(
          photos: [
            preparedPhoto(target.propertyId),
            _withId(preparedPhoto(target.propertyId), saved.id),
          ],
        );
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      expect(await _service(tester).softDelete(feeder.id), isNotNull);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, hasLength(2));
      expect(
        find.text("The photos couldn't be added. Try again."),
        findsOneWidget,
        reason: '${_snackbarTexts()}',
      );
      expect(
        find.text("The photo couldn't be added. Try again."),
        findsNothing,
      );
      expect(await _rows(photos, feeder.id), hasLength(1));
      expect(_service(tester).photosPreparing(feeder.id), 0);
      expect(property.id, saved.propertyId);
    });
  });
}
