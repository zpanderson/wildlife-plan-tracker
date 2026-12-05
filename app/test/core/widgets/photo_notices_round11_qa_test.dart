// QA round 11 (v0.4.0): the D04-11 retest (S04-36 AC4) in the shared
// "Add photos" flow. `PhotoNotices.take(aboutStoredPhotos: false)` leaves
// out the two gallery copy messages without marking them shown, so a later
// live photo still gets them once; the location-off notice is shown and
// marked as before. Through `addPhotos`: an `onPrepared` that says its
// photos were stored deleted drops only the gallery messages (the intake's
// own messages and the location notice still show, through `onMessage`
// when given), and a flow with no `onPrepared` (the entry form) is
// unchanged.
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

const _all = PhotoIntakeResult(
  locationOff: true,
  galleryRefused: true,
  galleryFailed: true,
);

/// One "Add" button running `addPhotos` with shared [notices], answering
/// `onPrepared` with the next of [outcomes] (none: no `onPrepared`, as the
/// entry form) and collecting the flow's text in [shown] when [routed].
class _Flow {
  _Flow({this.outcomes, this.routed = true});

  final List<PreparedOutcome>? outcomes;
  final bool routed;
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
                    onPrepared: outcomes == null
                        ? null
                        : (_) async => outcomes![prepared++],
                    onMessage: routed ? shown.add : null,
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
  group('QA S04-36 AC4 (D04-11 retest): PhotoNotices.take', () {
    test('QA S04-36 AC4 (D04-11 retest): with aboutStoredPhotos off, only '
        'the location-off notice; a later take gives the two gallery '
        'messages once, and the location notice not again', () {
      final notices = PhotoNotices();
      expect(
        notices.take(_all, PhotoTarget.feature, aboutStoredPhotos: false),
        [locationOffForPhotosMessage(PhotoTarget.feature)],
      );
      expect(notices.take(_all, PhotoTarget.feature), [
        galleryRefusedMessage,
        galleryFailedMessage,
      ]);
      expect(notices.take(_all, PhotoTarget.feature), isEmpty);
    });

    test('QA S04-36 AC4 (D04-11 retest): taken with aboutStoredPhotos off '
        'any number of times, the gallery messages are never marked shown', () {
      final notices = PhotoNotices();
      for (var i = 0; i < 3; i++) {
        expect(
          notices.take(
            const PhotoIntakeResult(galleryRefused: true, galleryFailed: true),
            PhotoTarget.feature,
            aboutStoredPhotos: false,
          ),
          isEmpty,
        );
      }
      expect(
        notices.take(
          const PhotoIntakeResult(galleryRefused: true),
          PhotoTarget.feature,
        ),
        [galleryRefusedMessage],
      );
      expect(
        notices.take(
          const PhotoIntakeResult(galleryFailed: true),
          PhotoTarget.feature,
        ),
        [galleryFailedMessage],
      );
    });

    test('QA S04-36 AC4 (D04-11 retest): the default is unchanged: '
        'location, refused, failed, in that order, each once', () {
      final notices = PhotoNotices();
      expect(notices.take(_all, PhotoTarget.entry), [
        locationOffForPhotosMessage(PhotoTarget.entry),
        galleryRefusedMessage,
        galleryFailedMessage,
      ]);
      expect(notices.take(_all, PhotoTarget.entry), isEmpty);
      expect(
        notices.take(_all, PhotoTarget.entry, aboutStoredPhotos: false),
        isEmpty,
      );
    });

    test('QA S04-36 AC4 (D04-11 retest): PreparedOutcome: the default says '
        'nothing and is not stored deleted; storedDeleted() has no '
        'messages', () {
      const plain = PreparedOutcome();
      expect(plain.messages, isEmpty);
      expect(plain.storedDeleted, isFalse);
      const deleted = PreparedOutcome.storedDeleted();
      expect(deleted.messages, isEmpty);
      expect(deleted.storedDeleted, isTrue);
      expect(const PreparedOutcome(['1 photo added']).storedDeleted, isFalse);
    });
  });

  group('QA S04-36 AC4 (D04-11 retest): addPhotos', () {
    testWidgets('QA S04-36 AC4 (D04-11 retest): stored deleted, then a live '
        'photo with the same notices: the first says only the intake\'s '
        'message and the location notice; the second "1 photo added" and '
        'the gallery message, once', (tester) async {
      final flow = _Flow(
        outcomes: [
          const PreparedOutcome.storedDeleted(),
          PreparedOutcome([photosAddedMessage(1)]),
          PreparedOutcome([photosAddedMessage(1)]),
        ],
      );
      await flow.pump(tester);

      await flow.takePhoto(
        tester,
        _camera(
          refused: true,
          locationOff: true,
          messages: const ["c.jpg couldn't be added."],
        ),
      );
      expect(flow.shown, [
        "c.jpg couldn't be added.\n"
            '${locationOffForPhotosMessage(PhotoTarget.feature)}',
      ]);

      await flow.takePhoto(tester, _camera(refused: true, locationOff: true));
      expect(
        flow.shown.last,
        '${photosAddedMessage(1)}\n$galleryRefusedMessage',
      );

      await flow.takePhoto(tester, _camera(refused: true, locationOff: true));
      expect(flow.shown.last, photosAddedMessage(1));
      expect(flow.shown, hasLength(3));
      // Routed through onMessage (D04-10): the messenger shows none.
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final failed in [false, true]) {
      testWidgets('QA S04-36 AC4 (D04-11 retest): stored deleted with only '
          'its gallery copy ${failed ? 'failed' : 'refused'}: onMessage is '
          'not called at all (no empty message)', (tester) async {
        final flow = _Flow(outcomes: [const PreparedOutcome.storedDeleted()]);
        await flow.pump(tester);
        await flow.takePhoto(tester, _camera(refused: !failed, failed: failed));
        expect(flow.shown, isEmpty);
        expect(find.byType(SnackBar), findsNothing);
      });
    }

    testWidgets('QA S04-36 AC4 (D04-11 retest): stored deleted with no '
        'onMessage: nothing shows in the messenger either', (tester) async {
      final flow = _Flow(
        outcomes: [const PreparedOutcome.storedDeleted()],
        routed: false,
      );
      await flow.pump(tester);
      await flow.takePhoto(tester, _camera(refused: true, failed: true));
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('QA S04-36 AC4 (D04-11 retest): with no onPrepared (the '
        'entry form), the gallery messages show in the messenger as before, '
        'once per notices', (tester) async {
      final flow = _Flow(routed: false);
      await flow.pump(tester);
      await flow.takePhoto(
        tester,
        _camera(refused: true, failed: true, locationOff: true),
      );
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(
            [
              locationOffForPhotosMessage(PhotoTarget.feature),
              galleryRefusedMessage,
              galleryFailedMessage,
            ].join('\n'),
          ),
        ),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.text('Add')))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      await flow.takePhoto(
        tester,
        _camera(refused: true, failed: true, locationOff: true),
      );
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('QA S04-36 AC4 (D04-11 retest): an onPrepared message with a '
        'stored-deleted outcome still shows: only the gallery messages are '
        'dropped', (tester) async {
      final flow = _Flow(
        outcomes: [
          const PreparedOutcome(['Said first.'], true),
        ],
      );
      await flow.pump(tester);
      await flow.takePhoto(tester, _camera(refused: true));
      expect(flow.shown, ['Said first.']);
    });
  });
}
