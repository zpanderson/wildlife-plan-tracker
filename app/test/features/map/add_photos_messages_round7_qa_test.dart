// QA round 7 (v0.4.0): the D04-10 retest (S04-32 AC1). Every message of
// "Add photos" started from a feature's sheet shows in the Map tab's own
// messenger and in no other: each refusal and failure of the camera or
// gallery, the intake's own message, and a refusal for photos prepared
// after the sheet closed (S04-26 AC4's count kept), with "Add" above it.
// The developer's `add_photos_messages_test.dart` covers a refused camera,
// "1 photo added" with a once-only message, "2 photos added" after the
// sheet closed, and the entry form unchanged.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

import '../../support/photo_widget_helpers.dart';
import 'add_photos_messages_test.dart' show appMessenger, messengerOf;
import 'add_point_test.dart' show addFab;
import 'feature_photos_test.dart'
    show addFromSheet, inSheet, openSheet, ranchWithFeeder, scrollToPhotos;
import 'feature_photos_test.dart' as photo_sheet show sheet;
import 'map_messages_test.dart' show mapTabSnack, mapTabSnackBar;
import 'map_overlays_layout_test.dart' show useLargeText;

/// [text] is in one snack bar, the Map tab's, and not the app's messenger.
void _onlyInMapTab(WidgetTester tester, String text) {
  expect(mapTabSnack(text), findsOneWidget, reason: text);
  expect(find.byType(SnackBar), findsOneWidget, reason: text);
  expect(messengerOf(tester, text), isNot(appMessenger(tester)));
}

void main() {
  group('QA S04-32 AC1 (D04-10 retest)', () {
    for (final (name, row, result, message) in [
      (
        'a refused gallery',
        'Choose from gallery',
        const PhotoSourceResult.failed(PhotoSourceFailure.galleryDenied),
        galleryDeniedMessage,
      ),
      (
        'no camera',
        'Take photo',
        const PhotoSourceResult.failed(PhotoSourceFailure.noCamera),
        noCameraMessage,
      ),
      (
        'a camera that fails',
        'Take photo',
        const PhotoSourceResult.failed(PhotoSourceFailure.failed),
        photoFailedMessage,
      ),
      (
        'a gallery that fails',
        'Choose from gallery',
        const PhotoSourceResult.failed(PhotoSourceFailure.failed),
        photoFailedMessage,
      ),
    ]) {
      testWidgets('QA S04-32 AC1 (D04-10 retest): from the feature sheet, '
          "$name says so in the Map tab's messenger only, and once the "
          'sheet closes "Add" sits above it', (tester) async {
        await useLargeText(tester, phone: const Size(360, 640), scale: 1);
        final (photos, _, feeder) = await ranchWithFeeder();
        await openSheet(tester, photos, feeder.id);
        if (row == 'Take photo') {
          photos.source.camera = result;
        } else {
          photos.source.gallery = result;
        }
        await addFromSheet(tester, row);
        _onlyInMapTab(tester, message);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(photo_sheet.sheet, findsNothing);
        expect(mapTabSnack(message), findsOneWidget);
        expect(
          tester.getRect(mapTabSnackBar).top,
          greaterThanOrEqualTo(tester.getRect(addFab).bottom),
        );
      });
    }

    testWidgets('QA S04-32 AC1 (D04-10 retest): the intake\'s own message '
        '("a.jpg couldn\'t be added.") with "1 photo added" and the '
        "location notice is one message, in the Map tab's messenger only", (
      tester,
    ) async {
      final (photos, property, feeder) = await ranchWithFeeder();
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [preparedPhoto(property.id, origin: origin, name: 'b.jpg')],
        messages: const ["a.jpg couldn't be added."],
        locationOff: true,
      );
      await openSheet(tester, photos, feeder.id);
      photos.cameraGives('a.jpg');
      await addFromSheet(tester, 'Take photo');
      _onlyInMapTab(
        tester,
        [
          photosAddedMessage(1),
          "a.jpg couldn't be added.",
          locationOffForPhotosMessage(PhotoTarget.feature),
        ].join('\n'),
      );
    });

    testWidgets('QA S04-32 AC1 (D04-10 retest): photos refused after their '
        'sheet closed (the feature filled meanwhile) say so in the Map '
        'tab\'s messenger, "Add" above it, and nothing is left counted '
        '(S04-26 AC4, AC5)', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final (photos, property, feeder) = await ranchWithFeeder();
      await photos.photos.addAll([
        for (var i = 0; i < 18; i++) preparedPhoto(property.id),
      ], featureId: feeder.id);
      final gate = Completer<void>();
      photos.intake.hold = gate;
      await openSheet(tester, photos, feeder.id);
      photos.galleryGives(['a.jpg', 'b.jpg']);
      await scrollToPhotos(tester);
      await tester.tap(
        inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final service = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      ).read(featureServiceProvider);
      expect(service.photosPreparing(feeder.id), 2);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(photo_sheet.sheet, findsNothing);
      // Another writer fills the feature meanwhile.
      await photos.photos.addAll([
        preparedPhoto(property.id),
        preparedPhoto(property.id),
      ], featureId: feeder.id);

      gate.complete();
      await tester.pumpAndSettle();
      final message = overLimitMessage(PhotoTarget.feature, 2);
      _onlyInMapTab(tester, message);
      expect(
        tester.getRect(mapTabSnackBar).top,
        greaterThanOrEqualTo(tester.getRect(addFab).bottom),
      );
      expect(service.photosPreparing(feeder.id), 0);
      expect(photos.intake.discarded, hasLength(2));
    });

    testWidgets('QA S04-32 AC1 (D04-10 retest): "Add" can be tapped while '
        '"2 photos added" shows, and the message replaces one already '
        'showing in the Map tab', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: 1);
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      photos.source.camera = const PhotoSourceResult.failed(
        PhotoSourceFailure.cameraDenied,
      );
      await addFromSheet(tester, 'Take photo');
      _onlyInMapTab(tester, cameraDeniedMessage);
      photos.galleryGives(['a.jpg', 'b.jpg']);
      await addFromSheet(tester, 'Choose from gallery');
      await tester.pumpAndSettle();
      _onlyInMapTab(tester, '2 photos added');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(mapTabSnack('2 photos added'), findsOneWidget);
      expect(addFab.hitTestable(), findsOneWidget);
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.text('Add to the map'), findsOneWidget);
    });
  });
}
