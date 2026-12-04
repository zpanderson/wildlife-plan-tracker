// S04-39 on the feature sheet: a camera photo that wasn't saved (a failed
// save, or a refusal by the limit) never says it was added, and the sheet
// keeps its once-only messages to once while it is open.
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
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import 'add_photos_messages_test.dart' show appMessenger, messengerOf;
import 'map_messages_test.dart' show mapTabSnack;

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _sheet = find.byType(FeatureSheet);

Finder _inSheet(Finder finder) => find.descendant(of: _sheet, matching: finder);

final _add = _inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));

FeatureService _service(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(featureServiceProvider);

/// Feeder 4 on Home Ranch with [saved] gallery photos, and the Map tab
/// open.
Future<(PhotoTestApp, Property, StoredMapFeature)> _feeder(
  WidgetTester tester, {
  required int saved,
}) async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final feeder = await photos.map.feeder(property.id, 'Feeder 4');
  await photos.photos.addAll([
    for (var i = 0; i < saved; i++) preparedPhoto(property.id),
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

Future<void> _takePhoto(WidgetTester tester, PhotoTestApp photos) async {
  photos.cameraGives('IMG_0002.jpg');
  await tester.tap(_add);
  await _frames(tester);
  await tester.tap(find.text('Take photo'));
  await _frames(tester);
}

Future<void> _closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(_sheet)).pop();
  await _frames(tester);
}

/// Lets the snack bar showing go, so the next one shows.
Future<void> _snackGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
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

/// [text] is the one snack bar, in the Map tab's messenger (D04-10).
void _onlyInMapTab(WidgetTester tester, String text) {
  expect(mapTabSnack(text), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(find.byType(SnackBar), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(messengerOf(tester, text), isNot(appMessenger(tester)));
}

/// Nothing says the photo was added (S04-39).
void _nothingSaysAdded() =>
    expect(find.textContaining('The photo was added'), findsNothing);

/// A camera photo, its gallery copy not saved, with the id [id] when given
/// (a saved photo's id, so its row can't be written).
PreparedPhoto _camera(String propertyId, {String? id}) {
  final photo = preparedPhoto(
    propertyId,
    origin: PhotoOrigin.camera,
    galleryCopy: GalleryCopyState.failed,
  );
  return PreparedPhoto(
    id: id ?? photo.id,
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
}

PhotoIntakeResult Function(List<PickedPhoto>, PhotoIntakeTarget, PhotoOrigin)
_cameraWith({
  bool refused = false,
  bool failed = false,
  bool locationOff = false,
  String? id,
}) =>
    (_, target, _) => PhotoIntakeResult(
      photos: [_camera(target.propertyId, id: id)],
      galleryRefused: refused,
      galleryFailed: failed,
      locationOff: locationOff,
    );

String _gallery(bool failed) =>
    failed ? galleryFailedMessage : galleryRefusedMessage;

void main() {
  group('S04-39 AC2: a save that fails', () {
    for (final failed in [false, true]) {
      for (final deleted in [false, true]) {
        testWidgets('S04-39 AC2: gallery copy ${failed ? 'failed' : 'refused'}'
            ', on a ${deleted ? 'deleted' : 'live'} feature: "The photo '
            'couldn\'t be added. Try again." alone, in the Map tab\'s '
            'messenger; the file discarded, no row, the count at 0', (
          tester,
        ) async {
          final (photos, _, feeder) = await _feeder(tester, saved: 1);
          final saved = (await _rows(photos, feeder.id)).single;
          photos.intake
            ..hold = Completer<void>()
            ..next = _cameraWith(
              refused: !failed,
              failed: failed,
              id: saved.id,
            );
          await _openSheet(tester, photos, feeder.id);
          await _takePhoto(tester, photos);
          await _closeSheet(tester);
          if (deleted) {
            expect(await _service(tester).softDelete(feeder.id), isNotNull);
          }
          expect(_service(tester).photosPreparing(feeder.id), 1);

          photos.intake.hold!.complete();
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          _onlyInMapTab(tester, photoFailedMessage);
          _nothingSaysAdded();
          expect(photos.intake.discarded, hasLength(1));
          expect(await _rows(photos, feeder.id), hasLength(1));
          expect(_service(tester).photosPreparing(feeder.id), 0);
        });
      }
    }

    testWidgets('S04-39 AC2: with location off as well, the location-off '
        'notice is on the next line', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake.next = _cameraWith(
        refused: true,
        failed: true,
        locationOff: true,
        id: saved.id,
      );
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();

      _onlyInMapTab(
        tester,
        '$photoFailedMessage\n'
        '${locationOffForPhotosMessage(PhotoTarget.feature)}',
      );
      _nothingSaysAdded();
      expect(photos.intake.discarded, hasLength(1));
    });
  });

  group('S04-39 AC3: refused by the limit', () {
    for (final failed in [false, true]) {
      for (final deleted in [false, true]) {
        testWidgets('S04-39 AC3: gallery copy ${failed ? 'failed' : 'refused'}'
            ', on a ${deleted ? 'deleted' : 'live'} feature filled '
            'meanwhile: the limit message alone; the file discarded, 20 '
            'photos kept, the count at 0', (tester) async {
          final (photos, property, feeder) = await _feeder(tester, saved: 19);
          photos.intake
            ..hold = Completer<void>()
            ..next = _cameraWith(refused: !failed, failed: failed);
          await _openSheet(tester, photos, feeder.id);
          await _takePhoto(tester, photos);
          await _closeSheet(tester);
          await photos.photos.addAll([
            preparedPhoto(property.id),
          ], featureId: feeder.id);
          if (deleted) {
            expect(await _service(tester).softDelete(feeder.id), isNotNull);
          }

          photos.intake.hold!.complete();
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          _onlyInMapTab(tester, overLimitMessage(PhotoTarget.feature, 1));
          _nothingSaysAdded();
          expect(photos.intake.discarded, hasLength(1));
          expect(await _rows(photos, feeder.id), hasLength(20));
          expect(_service(tester).photosPreparing(feeder.id), 0);
        });
      }
    }
  });

  group('S04-39 AC4: stored photos, as before', () {
    for (final failed in [false, true]) {
      testWidgets('S04-39 AC4: gallery copy ${failed ? 'failed' : 'refused'}'
          ': "1 photo added" with the gallery message on a live feature; '
          'nothing when stored deleted with its feature', (tester) async {
        final (photos, property, feeder) = await _feeder(tester, saved: 0);
        photos.intake.next = _cameraWith(refused: !failed, failed: failed);
        await _openSheet(tester, photos, feeder.id);
        await _takePhoto(tester, photos);
        await tester.pumpAndSettle();
        expect(
          mapTabSnack('${photosAddedMessage(1)}\n${_gallery(failed)}'),
          findsOneWidget,
          reason: '${_snackbarTexts()}',
        );
        await _closeSheet(tester);
        await _snackGone(tester);

        final other = await photos.map.feeder(property.id, 'Feeder 5');
        await _frames(tester);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, other.id);
        await _takePhoto(tester, photos);
        await _closeSheet(tester);
        expect(await _service(tester).softDelete(other.id), isNotNull);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: '${_snackbarTexts()}',
        );
        final rows = await _rows(photos, other.id);
        expect(rows.single.deletedAt, isNotNull);
      });
    }
  });

  group('S04-39 AC5: once while the sheet is open', () {
    testWidgets('S04-39 AC5: two camera photos one after the other, gallery '
        'copy refused and location off: the first says all three, the '
        'second "1 photo added" alone', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.next = _cameraWith(refused: true, locationOff: true);
      await _openSheet(tester, photos, feeder.id);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(
        tester,
        [
          photosAddedMessage(1),
          locationOffForPhotosMessage(PhotoTarget.feature),
          galleryRefusedMessage,
        ].join('\n'),
      );
      await _snackGone(tester);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, photosAddedMessage(1));
      expect(await _rows(photos, feeder.id), hasLength(2));
    });

    testWidgets('S04-39 AC5: after a failed save on the sheet, the next '
        'photo stored from it still gets the gallery message, once', (
      tester,
    ) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake.next = _cameraWith(refused: true, id: saved.id);
      await _openSheet(tester, photos, feeder.id);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, photoFailedMessage);
      _nothingSaysAdded();
      await _snackGone(tester);

      photos.intake.next = _cameraWith(refused: true);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, '${photosAddedMessage(1)}\n$galleryRefusedMessage');
      await _snackGone(tester);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, photosAddedMessage(1));
      expect(await _rows(photos, feeder.id), hasLength(3));
    });

    testWidgets('S04-39 AC5: a sheet opened again starts afresh: its first '
        'such photo gets the location notice and the gallery message', (
      tester,
    ) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.next = _cameraWith(refused: true, locationOff: true);
      final all = [
        photosAddedMessage(1),
        locationOffForPhotosMessage(PhotoTarget.feature),
        galleryRefusedMessage,
      ].join('\n');
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, all);
      await _closeSheet(tester);
      await _snackGone(tester);

      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();

      _onlyInMapTab(tester, all);
      expect(await _rows(photos, feeder.id), hasLength(2));
    });
  });
}
