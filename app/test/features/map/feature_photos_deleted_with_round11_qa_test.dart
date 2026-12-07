// QA round 11 (v0.4.0): the D04-11 retest (S04-36 AC4) on the feature
// sheet. A camera photo stored deleted with its feature shows no gallery
// message, with every once-only flag set; what still shows (the location
// notice) is in the Map tab's messenger only (D04-10); S04-26's count goes
// to 0; a later live camera photo still gets the gallery message; a
// canceled delete behaves as before the fix (AC5); and, since S04-39
// (observations 44 and 45), a failed save and a refusal by the limit show
// their message alone, and the sheet keeps its notices while it is open
// (round 11's observation 45). See the dated notes on the four tests that
// S04-39 changed on 2026-12-04.
// Comment changed on 2026-12-05 by S04-35 AC9 (v0.4.0 observation 47).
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

/// Taps the sheet's "Delete" and then [button] in its dialog.
Future<void> _delete(WidgetTester tester, {String button = 'Delete'}) async {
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
  await tester.tap(find.widgetWithText(TextButton, button));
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

/// [text] is the one snack bar, in the Map tab's messenger (D04-10).
void _onlyInMapTab(WidgetTester tester, String text) {
  expect(mapTabSnack(text), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(find.byType(SnackBar), findsOneWidget, reason: '${_snackbarTexts()}');
  expect(messengerOf(tester, text), isNot(appMessenger(tester)));
}

/// A camera photo, its gallery copy not saved, with an id of [id] when
/// given (a saved photo's id, so its row can't be written).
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

void main() {
  group('QA S04-36 AC4 (D04-11 retest): stored deleted', () {
    testWidgets('QA S04-36 AC4 (D04-11 retest): gallery copy refused and '
        'failed and location off: only the location notice, in the Map '
        "tab's messenger only; the count goes from 1 to 0; the row is "
        'stored deleted and its files kept', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(refused: true, failed: true, locationOff: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      expect(_service(tester).photosPreparing(feeder.id), 1);
      await _delete(tester);
      expect(_service(tester).photosPreparing(feeder.id), 1);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _onlyInMapTab(tester, locationOffForPhotosMessage(PhotoTarget.feature));
      expect(find.textContaining('The photo was added'), findsNothing);
      expect(find.text(photosAddedMessage(1)), findsNothing);
      expect(_service(tester).photosPreparing(feeder.id), 0);
      final deletedAt = (await photos.map.row(feeder.id)).deletedAt;
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(2));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(photos.intake.discarded, isEmpty);
    });

    for (final failed in [false, true]) {
      testWidgets('QA S04-36 AC4 (D04-11 retest): the sheet closed, then the '
          'feature deleted, its camera photo\'s gallery copy '
          '${failed ? 'failed' : 'refused'}: no message; a camera photo on '
          'another, live feature then gets "1 photo added" and the gallery '
          "message, in the Map tab's messenger", (tester) async {
        final (photos, property, feeder) = await _feeder(tester, saved: 1);
        final other = await photos.map.feeder(property.id, 'Feeder 5');
        photos.intake
          ..hold = Completer<void>()
          ..next = _cameraWith(refused: !failed, failed: failed);
        await _openSheet(tester, photos, feeder.id);
        await _takePhoto(tester, photos);
        await _closeSheet(tester);
        expect(await _service(tester).softDelete(feeder.id), isNotNull);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: '${_snackbarTexts()}',
        );
        expect(_service(tester).photosPreparing(feeder.id), 0);

        photos.intake.hold = null;
        await _openSheet(tester, photos, other.id);
        await _takePhoto(tester, photos);
        await tester.pumpAndSettle();

        _onlyInMapTab(
          tester,
          '${photosAddedMessage(1)}\n'
          '${failed ? galleryFailedMessage : galleryRefusedMessage}',
        );
        final rows = await _rows(photos, other.id);
        expect(rows.single.deletedAt, isNull);
      });
    }
  });

  group('QA observation 45 (round 11)', () {
    // Changed on 2026-12-04 by S04-39 (AC5, AC7, v0.4.0 observation 45):
    // the sheet now keeps one `PhotoNotices` while it is open, so the
    // second photo gets "1 photo added" alone (it said the gallery message
    // again). Renamed on 2026-12-05 by S04-35 AC9: "(today)" dropped, as
    // the name already says "(since S04-39)".
    testWidgets('QA observation 45: the sheet keeps its notices '
        'while open (since S04-39), so a second camera photo with its '
        'gallery copy refused, the sheet still open, says "1 photo added" '
        'alone', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 0);
      photos.intake.next = _cameraWith(refused: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, '${photosAddedMessage(1)}\n$galleryRefusedMessage');

      await _takePhoto(tester, photos);
      await tester.pumpAndSettle();
      expect(_snackbarTexts().last, photosAddedMessage(1));
      expect(await _rows(photos, feeder.id), hasLength(2));
    });
  });

  group('QA S04-36 AC4, AC5 (D04-11 retest): unchanged', () {
    testWidgets('QA S04-36 AC4 (D04-11 retest): Delete canceled: the camera '
        'photo is live and "1 photo added" shows with the gallery message, '
        'as before', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(refused: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _delete(tester, button: 'Cancel');

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      _onlyInMapTab(tester, '${photosAddedMessage(1)}\n$galleryRefusedMessage');
      final rows = await _rows(photos, feeder.id);
      expect(rows.where((row) => row.deletedAt == null), hasLength(2));
    });

    // Changed on 2026-12-04 by S04-39 (AC2, AC7, v0.4.0 observation 44):
    // the photo wasn't stored, so the gallery message ("The photo was
    // added, but …") no longer follows "The photo couldn't be added. Try
    // again.".
    for (final deleted in [false, true]) {
      testWidgets('QA S04-36 AC5 (D04-11 retest): a save that fails on a '
          '${deleted ? 'deleted' : 'live'} feature: the file is discarded '
          'and "The photo couldn\'t be added. Try again." shows alone, '
          'without the gallery message (since S04-39)', (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 1);
        final saved = (await _rows(photos, feeder.id)).single;
        photos.intake
          ..hold = Completer<void>()
          ..next = _cameraWith(refused: true, id: saved.id);
        await _openSheet(tester, photos, feeder.id);
        await _takePhoto(tester, photos);
        await _closeSheet(tester);
        if (deleted) {
          expect(await _service(tester).softDelete(feeder.id), isNotNull);
        }

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        _onlyInMapTab(tester, photoFailedMessage);
        expect(photos.intake.discarded, hasLength(1));
        expect(await _rows(photos, feeder.id), hasLength(1));
        expect(_service(tester).photosPreparing(feeder.id), 0);
      });
    }

    // Changed on 2026-12-04 by S04-39 (AC3, AC7, v0.4.0 observation 44):
    // the photo wasn't stored, so the limit message shows alone (the
    // gallery message followed it).
    testWidgets('QA S04-36 AC5 (D04-11 retest): refused by the limit on a '
        'deleted feature (its restore would pass 20): the limit message '
        'shows alone, without the gallery message (since S04-39)', (
      tester,
    ) async {
      final (photos, property, feeder) = await _feeder(tester, saved: 19);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(failed: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _closeSheet(tester);
      await photos.photos.addAll([
        preparedPhoto(property.id),
      ], featureId: feeder.id);
      expect(await _service(tester).softDelete(feeder.id), isNotNull);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _onlyInMapTab(tester, overLimitMessage(PhotoTarget.feature, 1));
      expect(photos.intake.discarded, hasLength(1));
      expect(await _rows(photos, feeder.id), hasLength(20));
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });
  });
}
