// QA round 9 (v0.4.0) for S04-36 on the feature sheet: the delete dialog's
// count with photos being prepared (some then failing, picks from two
// sheets, one photo), a canceled delete, photos finishing while the dialog
// is open, and which messages still show when the feature is gone (D04-11).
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

/// Feeder 4 on Home Ranch with [saved] gallery photos, and the Map tab
/// open.
Future<(PhotoTestApp, StoredMapFeature)> _feeder(
  WidgetTester tester, {
  required int saved,
}) async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final feeder = await photos.map.feeder(
    property.id,
    'Feeder 4',
    at: gp(30.751024, -98.675413),
  );
  await photos.photos.addAll([
    for (var i = 0; i < saved; i++) preparedPhoto(property.id),
  ], featureId: feeder.id);
  await photos.pump(tester);
  await openMapTab(tester);
  return (photos, feeder);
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

/// Taps the sheet's "Delete", leaving its dialog open.
Future<void> _tapDelete(WidgetTester tester) async {
  final scrollable = _inSheet(find.byType(Scrollable)).first;
  tester.state<ScrollableState>(scrollable).position.jumpTo(0);
  await _frames(tester);
  final delete = _inSheet(
    find.ancestor(
      of: find.text('Delete'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    ),
  );
  await tester.scrollUntilVisible(delete, 100, scrollable: scrollable);
  await _frames(tester);
  await tester.tap(delete);
  await _frames(tester);
}

Future<void> _confirmDelete(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'Delete'));
  await _frames(tester);
}

// Read with `.get()`: awaiting a drift `watch…().first` in a widget test's
// body waits on fake time.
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

/// A camera pick whose one photo is prepared with its gallery copy refused
/// (storage access off) or failed, and the phone's location off.
PhotoIntakeResult Function(List<PickedPhoto>, PhotoIntakeTarget, PhotoOrigin)
_cameraWith({
  bool refused = false,
  bool failed = false,
  bool locationOff = false,
}) =>
    (picked, target, origin) => PhotoIntakeResult(
      photos: [
        preparedPhoto(
          target.propertyId,
          origin: origin,
          galleryCopy: GalleryCopyState.failed,
        ),
      ],
      galleryRefused: refused,
      galleryFailed: failed,
      locationOff: locationOff,
    );

void main() {
  group('QA S04-36 AC3: the delete dialog with photos being prepared', () {
    testWidgets('QA S04-36 AC3: 3 saved and 3 being prepared, of which 1 then '
        'fails: the dialog says 6; after Delete the 2 prepared go with the '
        "feature, \"c.jpg couldn't be added.\" still shows and \"2 photos "
        'added" doesn\'t', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 3);
      photos.intake
        ..hold = Completer<void>()
        ..next = (picked, target, origin) => PhotoIntakeResult(
          photos: [
            for (final photo in picked.take(2))
              preparedPhoto(target.propertyId, name: photo.name),
          ],
          messages: [couldNotAddMessage(picked.last.name)],
        );
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg', 'c.jpg']);
      expect(_service(tester).photosPreparing(feeder.id), 3);

      await _tapDelete(tester);
      expect(
        _dialogText(
          'It will be removed from the map. Its 6 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await _confirmDelete(tester);
      final deletedAt = (await photos.map.row(feeder.id)).deletedAt;
      expect(deletedAt, isNotNull);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(_snackbarTexts(), ["c.jpg couldn't be added."]);
      expect(find.text('2 photos added'), findsNothing);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(5));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(rows.map((row) => row.position).toSet(), {1, 2, 3, 4, 5});
      expect(_service(tester).photosPreparing(feeder.id), 0);
      expect(photos.intake.discarded, isEmpty);
    });

    testWidgets('QA S04-36 AC3: none saved and one being prepared: "Its 1 '
        'photo is deleted with it."', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 0);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg']);

      await _tapDelete(tester);

      expect(
        _dialogText(
          'It will be removed from the map. Its 1 photo is deleted with it.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('QA S04-36 AC3: 3 saved, 2 being prepared from a sheet '
        'closed meanwhile and 1 from the sheet opened again: "Its 6 photos '
        'are deleted with it."; after Delete all 6 share its `deleted_at`, '
        '1 to 6', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['c.jpg']);
      expect(_service(tester).photosPreparing(feeder.id), 3);

      await _tapDelete(tester);
      expect(
        _dialogText(
          'It will be removed from the map. Its 6 photos are deleted with '
          'it.',
        ),
        findsOneWidget,
      );
      await _confirmDelete(tester);
      final deletedAt = (await photos.map.row(feeder.id)).deletedAt;
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byType(SnackBar),
        findsNothing,
        reason: '${_snackbarTexts()}',
      );
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(6));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(rows.map((row) => row.position).toSet(), {1, 2, 3, 4, 5, 6});
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });

    testWidgets('QA S04-36 AC3, AC4: Delete canceled: when they finish, "2 '
        'photos added" shows and they are live, as before', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _tapDelete(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _frames(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(find.text('2 photos added'), findsOneWidget);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(5));
      expect(rows.where((row) => row.deletedAt != null), isEmpty);
      expect((await photos.map.row(feeder.id)).deletedAt, isNull);
    });

    testWidgets('QA S04-36 AC3: photos that finish while the dialog is open '
        'are saved live ("2 photos added"); then Delete takes all 5 with '
        'one `deleted_at`', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 3);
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

      photos.intake.hold!.complete();
      await _frames(tester);
      expect(find.text('2 photos added'), findsOneWidget);
      expect(
        (await _rows(photos, feeder.id)).where((row) => row.deletedAt == null),
        hasLength(5),
      );
      await _confirmDelete(tester);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final deletedAt = (await photos.map.row(feeder.id)).deletedAt;
      expect(deletedAt, isNotNull);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(5));
      expect(rows.map((row) => row.deletedAt).toSet(), {deletedAt});
      expect(_service(tester).photosPreparing(feeder.id), 0);
    });
  });

  group('QA S04-36 AC4 (reading 3): messages when the feature is gone', () {
    testWidgets('QA S04-36 AC4 (D04-11, today): a camera photo whose gallery '
        'copy was refused, its feature deleted while it was prepared: "The '
        'photo was added, but it wasn\'t saved to the phone\'s gallery …" '
        'still shows, about a photo stored deleted', (tester) async {
      final (photos, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(refused: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _tapDelete(tester);
      await _confirmDelete(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(_snackbarTexts(), [galleryRefusedMessage]);
      final rows = await _rows(photos, feeder.id);
      expect(rows, hasLength(2));
      expect(rows.every((row) => row.deletedAt != null), isTrue);
    });

    testWidgets('QA S04-36 AC4 (D04-11, today): the same with the gallery '
        'copy failed: "The photo was added, but it couldn\'t be saved to the '
        'phone\'s gallery. It\'s kept in the app." still shows', (
      tester,
    ) async {
      final (photos, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(failed: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _tapDelete(tester);
      await _confirmDelete(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(_snackbarTexts(), [galleryFailedMessage]);
    });

    for (final failed in [false, true]) {
      testWidgets('QA S04-36 AC4 (D04-11): a camera photo stored deleted with '
          'its feature, its gallery copy ${failed ? 'failed' : 'refused'}: '
          'no message about it shows', (tester) async {
        final (photos, feeder) = await _feeder(tester, saved: 1);
        photos.intake
          ..hold = Completer<void>()
          ..next = _cameraWith(refused: !failed, failed: failed);
        await _openSheet(tester, photos, feeder.id);
        await _takePhoto(tester, photos);
        await _tapDelete(tester);
        await _confirmDelete(tester);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: '${_snackbarTexts()}',
        );
      }, skip: true); // D04-11
    }

    testWidgets('QA S04-36 AC4 (reading 3): the location-off notice, about '
        'the phone, still shows; nothing says the photo was added', (
      tester,
    ) async {
      final (photos, feeder) = await _feeder(tester, saved: 1);
      photos.intake
        ..hold = Completer<void>()
        ..next = _cameraWith(locationOff: true);
      await _openSheet(tester, photos, feeder.id);
      await _takePhoto(tester, photos);
      await _tapDelete(tester);
      await _confirmDelete(tester);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(_snackbarTexts(), [
        locationOffForPhotosMessage(PhotoTarget.feature),
      ]);
      expect(find.text('1 photo added'), findsNothing);
    });
  });
}
