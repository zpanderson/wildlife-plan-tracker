// S04-39 AC1: in the shared "Add photos" flow, an `onPrepared` that says
// none of its photos was stored (`PreparedOutcome.notStored`) shows its
// messages, the intake's own and the location-off notice, and neither
// gallery copy message, which stay unshown for a later photo stored live.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart' show lightTheme;
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';

import '../../support/photo_fakes.dart';
import 'add_photos_sheet_test.dart'
    show FakePhotoIntake, pickedPhoto, preparedPhoto, propertyId;

/// One "Add" button running `addPhotos` with shared [notices], answering
/// `onPrepared` with the next of [outcomes], and collecting the flow's
/// text in [shown] (`onMessage`).
class _Flow {
  _Flow(this.outcomes);

  final List<PreparedOutcome> outcomes;
  final source = FakePhotoSource();
  final intake = FakePhotoIntake();
  final notices = PhotoNotices();
  final shown = <String>[];
  var prepared = 0;

  Future<void> pump(WidgetTester tester) async {
    source.camera = PhotoSourceResult.picked([pickedPhoto('IMG_0002.jpg')]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          photoSourceProvider.overrideWithValue(source),
          photoIntakeProvider.overrideWithValue(intake),
        ],
        child: MaterialApp(
          theme: lightTheme,
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => addPhotos(
                    context,
                    ref,
                    target: const PhotoIntakeTarget(
                      kind: PhotoTarget.feature,
                      propertyId: propertyId,
                    ),
                    notices: notices,
                    onPrepared: (_) async => outcomes[prepared++],
                    onMessage: shown.add,
                  ),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> takePhoto(WidgetTester tester, PhotoIntakeResult result) async {
    intake.result = result;
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
  }
}

PhotoIntakeResult _camera({
  bool refused = false,
  bool failed = false,
  bool locationOff = false,
  List<String> messages = const [],
}) => PhotoIntakeResult(
  photos: [preparedPhoto(PhotoOrigin.camera)],
  messages: messages,
  galleryRefused: refused,
  galleryFailed: failed,
  locationOff: locationOff,
);

void main() {
  group('S04-39 AC1: PreparedOutcome', () {
    test('S04-39 AC1: notStored keeps its messages and says the photos '
        'were not stored; the other forms are as before', () {
      const notStored = PreparedOutcome.notStored([photoFailedMessage]);
      expect(notStored.messages, [photoFailedMessage]);
      expect(notStored.notStored, isTrue);
      expect(notStored.storedDeleted, isFalse);
      expect(notStored.aboutStoredPhotos, isFalse);

      const plain = PreparedOutcome();
      expect(plain.messages, isEmpty);
      expect(plain.notStored, isFalse);
      expect(plain.aboutStoredPhotos, isTrue);
      const added = PreparedOutcome(['1 photo added']);
      expect(added.aboutStoredPhotos, isTrue);
      const deleted = PreparedOutcome.storedDeleted();
      expect(deleted.notStored, isFalse);
      expect(deleted.aboutStoredPhotos, isFalse);
      expect(const PreparedOutcome([], true).aboutStoredPhotos, isFalse);
    });
  });

  group('S04-39 AC1: addPhotos with photos not stored', () {
    testWidgets('S04-39 AC1: its messages, then the intake\'s, then the '
        'location-off notice, and neither gallery message', (tester) async {
      final flow = _Flow([
        const PreparedOutcome.notStored([photoFailedMessage]),
      ]);
      await flow.pump(tester);

      await flow.takePhoto(
        tester,
        _camera(
          refused: true,
          failed: true,
          locationOff: true,
          messages: ["c.jpg couldn't be added."],
        ),
      );

      expect(flow.shown, [
        [
          photoFailedMessage,
          "c.jpg couldn't be added.",
          locationOffForPhotosMessage(PhotoTarget.feature),
        ].join('\n'),
      ]);
    });

    testWidgets('S04-39 AC1: the gallery messages stay unshown, so a later '
        'photo stored live with the same notices gets them once', (
      tester,
    ) async {
      final flow = _Flow([
        PreparedOutcome.notStored([overLimitMessage(PhotoTarget.feature, 1)]),
        PreparedOutcome([photosAddedMessage(1)]),
        PreparedOutcome([photosAddedMessage(1)]),
      ]);
      await flow.pump(tester);

      await flow.takePhoto(tester, _camera(refused: true, failed: true));
      await flow.takePhoto(tester, _camera(refused: true, failed: true));
      await flow.takePhoto(tester, _camera(refused: true, failed: true));

      expect(flow.shown, [
        overLimitMessage(PhotoTarget.feature, 1),
        [
          photosAddedMessage(1),
          galleryRefusedMessage,
          galleryFailedMessage,
        ].join('\n'),
        photosAddedMessage(1),
      ]);
    });

    testWidgets('S04-39 AC1: PreparedOutcome() and storedDeleted() behave as '
        'before: the gallery message with the first, none with the second', (
      tester,
    ) async {
      final flow = _Flow([
        const PreparedOutcome.storedDeleted(),
        PreparedOutcome([photosAddedMessage(1)]),
      ]);
      await flow.pump(tester);

      await flow.takePhoto(tester, _camera(refused: true));
      await flow.takePhoto(tester, _camera(refused: true));

      expect(flow.shown, ['${photosAddedMessage(1)}\n$galleryRefusedMessage']);
    });
  });
}
