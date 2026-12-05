// QA round 12 (v0.4.0): S04-39 on the feature sheet, beyond the
// developer's tests. The developer's readings 2 (one `PhotoNotices` per
// open sheet: a flow that ends after its sheet closed uses that sheet's
// notices; a sheet opened again, or another feature's sheet, starts
// afresh) and 3 (the location-off notice still shows with a failed save
// or a refusal, once per open sheet); a failed save on a deleted feature
// with location off; and a gallery pick of three where one can't be read,
// stored, failed and refused by the limit, so each message is checked
// against what was stored.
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
  await tester.tap(find.text(takePhotoLabel));
  await _frames(tester);
}

Future<void> _pickFromGallery(
  WidgetTester tester,
  PhotoTestApp photos,
  List<String> names,
) async {
  photos.galleryGives(names);
  await tester.tap(_add);
  await _frames(tester);
  await tester.tap(find.text(chooseFromGalleryLabel));
  await _frames(tester);
}

Future<void> _closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(_sheet)).pop();
  await _frames(tester);
}

/// Lets the snack bar showing go, so the next one is alone.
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

/// [lines] are the one snack bar, in the Map tab's messenger (D04-10).
void _onlyInMapTab(WidgetTester tester, List<String> lines) {
  final text = lines.join('\n');
  expect(mapTabSnack(text), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(find.byType(SnackBar), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(messengerOf(tester, text), isNot(appMessenger(tester)));
}

/// A camera photo, its gallery copy not saved, with the id [id] when given
/// (a saved photo's id, so its row can't be written).
PreparedPhoto _camera(String propertyId, {String? id}) => _withId(
  preparedPhoto(
    propertyId,
    origin: PhotoOrigin.camera,
    galleryCopy: GalleryCopyState.failed,
  ),
  id,
);

PreparedPhoto _withId(PreparedPhoto photo, String? id) => PreparedPhoto(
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

/// A gallery pick: every picked photo but the last is prepared (the first
/// with the id [firstId] when given); the last can't be read, as the
/// intake says of a file it can't open.
PhotoIntakeResult Function(List<PickedPhoto>, PhotoIntakeTarget, PhotoOrigin)
_galleryLastUnreadable({String? firstId}) =>
    (picked, target, origin) => PhotoIntakeResult(
      photos: [
        for (final (i, photo) in picked.indexed.take(picked.length - 1))
          _withId(
            preparedPhoto(target.propertyId, origin: origin, name: photo.name),
            i == 0 ? firstId : null,
          ),
      ],
      messages: [couldNotAddMessage(picked.last.name)],
    );

String get _locationOff => locationOffForPhotosMessage(PhotoTarget.feature);

void main() {
  group('QA S04-39 AC5 (reading 2): one PhotoNotices per open sheet', () {
    testWidgets('QA S04-39 AC5: a photo that finishes after its sheet '
        "closed uses that sheet's notices: the gallery message, already "
        'shown from it, is not repeated', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.next = _cameraWith(refused: true, locationOff: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [
        photosAddedMessage(1),
        _locationOff,
        galleryRefusedMessage,
      ]);
      await _snackGone(tester);

      photos.intake.hold = Completer<void>();
      await _takePhoto(tester, photos);
      await _closeSheet(tester);
      expect(_sheet, findsNothing);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _onlyInMapTab(tester, [photosAddedMessage(1)]);
      expect(await _rows(photos, feeder.id), hasLength(2));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    testWidgets('QA S04-39 AC5: a sheet opened again while the closed '
        "sheet's photo is prepared: that photo uses the closed sheet's "
        'notices and the new sheet has its own, so each says the gallery '
        'message once', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(refused: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _closeSheet(tester);
      await _openSheet(tester, photos, feeder.id);
      expect(_sheet, findsOneWidget);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photosAddedMessage(1), galleryRefusedMessage]);
      await _snackGone(tester);

      photos.intake.hold = null;
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photosAddedMessage(1), galleryRefusedMessage]);
      await _snackGone(tester);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photosAddedMessage(1)]);
      expect(await _rows(photos, feeder.id), hasLength(3));
    });

    testWidgets("QA S04-39 AC5: another feature's sheet starts afresh: its "
        'first camera photo gets the location notice and the gallery '
        'message again', (tester) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 0);
      final other = await photos.map.feeder(property.id, 'Feeder 5');
      await _frames(tester);
      photos.intake.next = _cameraWith(failed: true, locationOff: true);
      final all = [photosAddedMessage(1), _locationOff, galleryFailedMessage];
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, all);
      await _closeSheet(tester);
      await _snackGone(tester);

      await _openSheet(tester, photos, other.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, all);
      await _snackGone(tester);

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photosAddedMessage(1)]);
      expect(await _rows(photos, feeder.id), hasLength(1));
      expect(await _rows(photos, other.id), hasLength(2));
    });
  });

  group('QA S04-39 (reading 3): the location-off notice', () {
    testWidgets('QA S04-39 AC3: refused by the limit with location off and '
        'the gallery copy refused: the limit message, then the location '
        'notice, and nothing says it was added', (tester) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 19);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(refused: true, locationOff: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await photos.photos.addAll([
        preparedPhoto(property.id),
      ], featureId: feeder.id);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      _onlyInMapTab(tester, [
        overLimitMessage(PhotoTarget.feature, 1),
        _locationOff,
      ]);
      expect(find.textContaining('The photo was added'), findsNothing);
      expect(photos.intake.discarded, hasLength(1));
      expect(await _rows(photos, feeder.id), hasLength(20));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    testWidgets('QA S04-39 AC2: a failed save on a deleted feature, the '
        'sheet closed, with location off and both gallery flags: the failed '
        'message, then the location notice', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(
          refused: true,
          failed: true,
          locationOff: true,
          id: saved.id,
        );
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _closeSheet(tester);
      expect(await _service(tester).softDelete(feeder.id), isNotNull);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _onlyInMapTab(tester, [photoFailedMessage, _locationOff]);
      expect(find.textContaining('The photo was added'), findsNothing);
      expect(photos.intake.discarded, hasLength(1));
      expect(await _rows(photos, feeder.id), hasLength(1));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    testWidgets('QA S04-39 AC5: the location notice shown with a failed '
        'save is once for the open sheet; the gallery message, left '
        'unshown, comes with the next stored photo', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake.next = _cameraWith(
        failed: true,
        locationOff: true,
        id: saved.id,
      );
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photoFailedMessage, _locationOff]);
      await _snackGone(tester);

      photos.intake.next = _cameraWith(failed: true, locationOff: true);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, [photosAddedMessage(1), galleryFailedMessage]);
      expect(await _rows(photos, feeder.id), hasLength(2));
    });
  });

  group('QA S04-39: a gallery pick of three, one unreadable', () {
    testWidgets('QA S04-39: stored: "2 photos added", then "c.jpg couldn\'t '
        'be added."; 2 rows, nothing discarded', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.next = _galleryLastUnreadable();
      await _openSheet(tester, photos, feeder.id);
      await _pickFromGallery(tester, photos, ['a.jpg', 'b.jpg', 'c.jpg']);
      await tester.pumpAndSettle();

      _onlyInMapTab(tester, [
        photosAddedMessage(2),
        couldNotAddMessage('c.jpg'),
      ]);
      final rows = await _rows(photos, feeder.id);
      expect(rows.map((row) => row.fileName).toSet(), {'a.jpg', 'b.jpg'});
      expect(photos.intake.discarded, isEmpty);
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    // Changed on 2026-12-05 by S04-34 AC8 (v0.4.0 observation 46): the
    // save of the two prepared photos said "The photo couldn't be added.
    // Try again." in the singular; with two or more it now says "The
    // photos couldn't be added. Try again.", still before "c.jpg couldn't
    // be added.".
    testWidgets('QA S04-39, S04-34 AC8: the save fails: "The photos '
        'couldn\'t be added. Try again.", then "c.jpg couldn\'t be added."; '
        'neither prepared photo is stored (one transaction) and both are '
        'discarded', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      final saved = (await _rows(photos, feeder.id)).single;
      photos.intake.next = _galleryLastUnreadable(firstId: saved.id);
      await _openSheet(tester, photos, feeder.id);
      await _pickFromGallery(tester, photos, ['a.jpg', 'b.jpg', 'c.jpg']);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _onlyInMapTab(tester, [photosFailedMessage, couldNotAddMessage('c.jpg')]);
      expect(find.text(photoFailedMessage), findsNothing);
      expect(find.textContaining('photos added'), findsNothing);
      final rows = await _rows(photos, feeder.id);
      expect(rows.single.id, saved.id);
      expect(photos.intake.discarded.map((p) => p.fileName), [
        'a.jpg',
        'b.jpg',
      ]);
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    testWidgets('QA S04-39: refused by the limit (filled meanwhile): "… so 2 '
        'weren\'t added.", then "c.jpg couldn\'t be added."; the feature '
        'keeps its 20', (tester) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 17);
      photos.intake
        ..hold = Completer<void>()
        ..next = _galleryLastUnreadable();
      await _openSheet(tester, photos, feeder.id);
      await _pickFromGallery(tester, photos, ['a.jpg', 'b.jpg', 'c.jpg']);
      expect(_service(tester).photosPreparing(feeder.id), 3);
      await photos.photos.addAll([
        for (var i = 0; i < 3; i++) preparedPhoto(property.id),
      ], featureId: feeder.id);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      _onlyInMapTab(tester, [
        overLimitMessage(PhotoTarget.feature, 2),
        couldNotAddMessage('c.jpg'),
      ]);
      expect(await _rows(photos, feeder.id), hasLength(20));
      expect(photos.intake.discarded, hasLength(2));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });
  });
}
