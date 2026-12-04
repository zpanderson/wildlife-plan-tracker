// D04-10 (S04-32 AC1): every message of "Add photos" started from a
// feature's sheet shows in the Map tab's own messenger; the entry form's
// add-photos messages still show where they did, in the app's messenger
// over the form. With the fake map surface, a fake camera and gallery and
// a scripted intake.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../log/entry_photos_test.dart' show openLogForm, ranch;
import 'feature_photos_test.dart'
    show
        addFromSheet,
        inSheet,
        openSheet,
        ranchWithFeeder,
        scrollToPhotos,
        sheet;
import 'map_messages_test.dart' show mapTabSnack, mapTabSnackBar;

/// The messenger that shows the snack bar with [text].
ScaffoldMessengerState messengerOf(WidgetTester tester, String text) => tester
    .element(
      find.ancestor(of: find.text(text), matching: find.byType(SnackBar)),
    )
    .findAncestorStateOfType<ScaffoldMessengerState>()!;

/// The app's own messenger, MaterialApp's, the first in the tree.
ScaffoldMessengerState appMessenger(WidgetTester tester) =>
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);

void main() {
  group("D04-10: the feature sheet's add-photos messages", () {
    testWidgets('D04-10: a refused camera says so in the Map tab\'s '
        'messenger, and nowhere else', (tester) async {
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      photos.source.camera = const PhotoSourceResult.failed(
        PhotoSourceFailure.cameraDenied,
      );
      await addFromSheet(tester, 'Take photo');
      expect(mapTabSnack(cameraDeniedMessage), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        messengerOf(tester, cameraDeniedMessage),
        isNot(appMessenger(tester)),
      );
    });

    testWidgets('D04-10: "1 photo added" and a once-only message, shown '
        "together, are in the Map tab's messenger", (tester) async {
      final (photos, property, feeder) = await ranchWithFeeder();
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [
          for (final p in picked)
            preparedPhoto(property.id, origin: origin, name: p.name),
        ],
        galleryRefused: true,
      );
      await openSheet(tester, photos, feeder.id);
      photos.cameraGives('a.jpg');
      await addFromSheet(tester, 'Take photo');
      final text = '${photosAddedMessage(1)}\n$galleryRefusedMessage';
      expect(mapTabSnack(text), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('D04-10: photos prepared after their sheet closed say "2 '
        "photos added\" in the Map tab's messenger, under nothing", (
      tester,
    ) async {
      final (photos, _, feeder) = await ranchWithFeeder();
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
      // The placeholders spin while the intake waits: no settling.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(mapTabSnack(photosAddedMessage(2)), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group(
    "D04-10: the entry form's add-photos messages stay where they were",
    () {
      testWidgets("D04-10: the entry form's refused camera shows in the app's "
          'messenger, over the form, as before', (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        // The Map tab first, so its own messenger is in the tree too.
        await openMapTab(tester);
        await openLogForm(tester, key);
        expect(find.byType(EntryFormScreen), findsOneWidget);
        photos.source.camera = const PhotoSourceResult.failed(
          PhotoSourceFailure.cameraDenied,
        );
        await addPhotosVia(tester, 'Take photo');
        expect(
          find.descendant(
            of: find.byType(EntryFormScreen),
            matching: find.text(cameraDeniedMessage),
          ),
          findsOneWidget,
        );
        expect(messengerOf(tester, cameraDeniedMessage), appMessenger(tester));
        expect(mapTabSnackBar, findsNothing);
        expect(
          find.descendant(
            of: find.byType(MapScreen),
            matching: find.text(cameraDeniedMessage),
            skipOffstage: false,
          ),
          findsNothing,
        );
      });

      testWidgets("D04-10: the entry form's photo messages after preparing "
          "show in the app's messenger, over the form, as before", (
        tester,
      ) async {
        final (photos, property, key) = await ranch();
        photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
          photos: [
            for (final p in picked)
              preparedPhoto(property.id, origin: origin, name: p.name),
          ],
          galleryRefused: true,
        );
        await photos.pump(tester);
        await openMapTab(tester);
        await openLogForm(tester, key);
        photos.cameraGives('a.jpg');
        await addPhotosVia(tester, 'Take photo');
        expect(
          find.descendant(
            of: find.byType(EntryFormScreen),
            matching: find.text(galleryRefusedMessage),
          ),
          findsOneWidget,
        );
        expect(
          messengerOf(tester, galleryRefusedMessage),
          appMessenger(tester),
        );
        expect(mapTabSnackBar, findsNothing);
      });
    },
  );
}
