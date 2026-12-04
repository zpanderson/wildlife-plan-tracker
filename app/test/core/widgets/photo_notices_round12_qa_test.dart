// QA round 12 (v0.4.0): S04-39 AC1 in the shared "Add photos" flow,
// beyond the developer's tests. `PreparedOutcome.notStored` through the
// messenger nearest the context (no `onMessage`, as one snack bar); an
// outcome with no messages; `notStored` and `storedDeleted` taken in turn
// with one `PhotoNotices`; and the outcome's forms (reading 1: the
// two-argument form unchanged).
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
/// `onPrepared` with the next of [outcomes]. With [collect], the flow's
/// text goes to [shown] (`onMessage`); without it, to the messenger.
class _Flow {
  _Flow(this.outcomes, {this.collect = true});

  final List<PreparedOutcome> outcomes;
  final bool collect;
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
                    onMessage: collect ? shown.add : null,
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
    await tester.tap(find.text(takePhotoLabel));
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

String get _locationOff => locationOffForPhotosMessage(PhotoTarget.feature);

void main() {
  group('QA S04-39 AC1: the outcome (reading 1)', () {
    test('QA S04-39 AC1: the two-argument form and storedDeleted() are as '
        'in round 11, never notStored; notStored has its messages and is '
        'not about stored photos', () {
      const both = PreparedOutcome(['x'], true);
      expect(both.messages, ['x']);
      expect(both.storedDeleted, isTrue);
      expect(both.notStored, isFalse);
      expect(both.aboutStoredPhotos, isFalse);
      const live = PreparedOutcome(['x']);
      expect(live.storedDeleted, isFalse);
      expect(live.notStored, isFalse);
      expect(live.aboutStoredPhotos, isTrue);
      const deleted = PreparedOutcome.storedDeleted();
      expect(deleted.messages, isEmpty);
      expect(deleted.storedDeleted, isTrue);
      expect(deleted.notStored, isFalse);
      final notStored = PreparedOutcome.notStored([
        overLimitMessage(PhotoTarget.feature, 1),
      ]);
      expect(notStored.messages, [overLimitMessage(PhotoTarget.feature, 1)]);
      expect(notStored.storedDeleted, isFalse);
      expect(notStored.notStored, isTrue);
      expect(notStored.aboutStoredPhotos, isFalse);
    });
  });

  group('QA S04-39 AC1: addPhotos', () {
    testWidgets('QA S04-39 AC1: without onMessage, one snack bar in the '
        "messenger: the outcome's message, the intake's, the location "
        'notice; nothing starting "The photo was added"', (tester) async {
      final flow = _Flow(const [
        PreparedOutcome.notStored([photoFailedMessage]),
      ], collect: false);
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

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(
          [
            photoFailedMessage,
            "c.jpg couldn't be added.",
            _locationOff,
          ].join('\n'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('The photo was added'), findsNothing);
    });

    testWidgets('QA S04-39 AC1: notStored with no messages and only gallery '
        'flags shows nothing at all (no empty snack bar), and leaves them '
        'for a later stored photo', (tester) async {
      final flow = _Flow(const [
        PreparedOutcome.notStored([]),
        PreparedOutcome(),
        PreparedOutcome(),
      ]);
      await flow.pump(tester);

      await flow.takePhoto(tester, _camera(refused: true, failed: true));
      expect(flow.shown, isEmpty);
      await flow.takePhoto(tester, _camera(refused: true, failed: true));
      await flow.takePhoto(tester, _camera(refused: true, failed: true));

      expect(flow.shown, ['$galleryRefusedMessage\n$galleryFailedMessage']);
    });

    testWidgets('QA S04-39 AC1: notStored, then storedDeleted, then stored '
        'live, with one PhotoNotices: the location notice once, with the '
        'first; the gallery messages only with the live one', (tester) async {
      final flow = _Flow([
        const PreparedOutcome.notStored([photoFailedMessage]),
        const PreparedOutcome.storedDeleted(),
        PreparedOutcome([photosAddedMessage(1)]),
        PreparedOutcome([photosAddedMessage(1)]),
      ]);
      await flow.pump(tester);

      for (var i = 0; i < 4; i++) {
        await flow.takePhoto(
          tester,
          _camera(refused: true, failed: true, locationOff: true),
        );
      }

      expect(flow.shown, [
        '$photoFailedMessage\n$_locationOff',
        [
          photosAddedMessage(1),
          galleryRefusedMessage,
          galleryFailedMessage,
        ].join('\n'),
        photosAddedMessage(1),
      ]);
    });
  });
}
