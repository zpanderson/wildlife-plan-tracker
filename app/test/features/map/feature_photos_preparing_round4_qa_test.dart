// QA round 4 (v0.4.0), S04-26 AC4 and AC5 on the feature sheet: the
// count of photos being prepared, kept by feature id, through several
// closes and reopens, other features, picks that end without photos, an
// intake that throws, a refusal while the reopened sheet is open, and a
// feature deleted while its photos are being prepared.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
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

/// How many "being prepared" placeholders the open sheet shows.
int _placeholders(WidgetTester tester) {
  var count = 0;
  while (_inSheet(find.byKey(ValueKey('photo-preparing-$count')))
      .evaluate()
      .isNotEmpty) {
    count++;
  }
  return count;
}

FeatureService _service(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(featureServiceProvider);

Future<(PhotoTestApp, Property, StoredMapFeature)> _feeder(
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

/// [_pick], with "Add photos" tapped in a zone that collects the errors
/// escaping from the pick into [errors] (the intake's own error escapes
/// unhandled, as before S04-34), so the test can check them.
Future<void> _pickCatching(
  WidgetTester tester,
  PhotoTestApp photos,
  List<String> names,
  List<Object> errors,
) async {
  photos.galleryGives(names);
  await runZonedGuarded(
    () => tester.tap(_add),
    (error, _) => errors.add(error),
  );
  await _frames(tester);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester);
}

Future<void> _closeSheet(WidgetTester tester) async {
  Navigator.of(tester.element(_sheet)).pop();
  await _frames(tester);
}

Future<int> _live(PhotoTestApp photos, String featureId) async =>
    (await (photos.db.select(
          photos.db.photos,
        )..where((p) => p.mapFeatureId.equals(featureId))).get())
        .where((row) => row.deletedAt == null)
        .length;

List<String?> _snackbarTexts() => [
  for (final element
      in find
          .descendant(of: find.byType(SnackBar), matching: find.byType(Text))
          .evaluate())
    (element.widget as Text).data,
];

void main() {
  group('QA S04-26 AC4: closed and opened again several times', () {
    testWidgets(
      'QA S04-26 AC4: 12 saved; 2, 3 and 3 picked on three sheets each '
      'closed while preparing: each reopened sheet shows all the photos '
      'being prepared and offers only what is left (8, 6, 3), the fourth '
      'is full, and all 20 are saved with nothing refused',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 12);
        photos.intake.hold = Completer<void>();

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 0);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        await _closeSheet(tester);

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 2);
        await _pick(tester, photos, ['c.jpg', 'd.jpg', 'e.jpg']);
        expect(_placeholders(tester), 5);
        await _closeSheet(tester);

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 5);
        await _pick(tester, photos, ['f.jpg', 'g.jpg', 'h.jpg']);
        await _closeSheet(tester);

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 8);
        expect(_service(tester).photosPreparing(feeder.id), 8);
        await tester.tap(_add);
        await _frames(tester);
        expect(
          find.text('A map feature can have up to 20 photos.'),
          findsOneWidget,
        );
        final rows = tester.widgetList<ListTile>(
          find.ancestor(
            of: find.text('Choose from gallery'),
            matching: find.byType(ListTile),
          ),
        );
        expect(rows.single.enabled, isFalse);
        final camera = tester.widget<ListTile>(
          find.ancestor(
            of: find.text('Take photo'),
            matching: find.byType(ListTile),
          ),
        );
        expect(camera.enabled, isFalse);
        await tester.tap(find.text('Take photo'));
        await _frames(tester);
        expect(photos.source.cameraCalls, 0);
        expect(photos.source.galleryLimits, [8, 6, 3]);
        expect(
          [for (final call in photos.intake.calls) call.reserved],
          [0, 2, 5],
        );

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(await _live(photos, feeder.id), 20);
        expect(photos.intake.discarded, isEmpty);
        expect(_service(tester).photosPreparing(feeder.id), 0);
        expect(_service(tester).featuresPreparingPhotos, isEmpty);
        expect(
          find.textContaining("weren't added"),
          findsNothing,
          reason: '${_snackbarTexts()}',
        );
      },
    );

    testWidgets(
      'QA S04-26 AC4: counted by feature id: photos being prepared for '
      "Feeder 4 never show on, or take room from, Blind 1's sheet",
      (tester) async {
        final (photos, property, feeder) = await _feeder(tester, saved: 18);
        final blind = await photos.map.feeder(
          property.id,
          'Blind 1',
          at: gp(30.752, -98.676),
        );
        await _frames(tester);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        await _closeSheet(tester);

        await _openSheet(tester, photos, blind.id);
        expect(_placeholders(tester), 0);
        await _pick(tester, photos, ['c.jpg']);
        expect(photos.source.galleryLimits, [2, 20]);
        expect(photos.intake.calls.last.reserved, 0);
        expect(_placeholders(tester), 1);
        expect(_service(tester).photosPreparing(feeder.id), 2);
        expect(_service(tester).photosPreparing(blind.id), 1);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await _live(photos, feeder.id), 20);
        expect(await _live(photos, blind.id), 1);
        expect(_service(tester).featuresPreparingPhotos, isEmpty);
      },
    );

    testWidgets(
      'QA S04-26 AC4: another writer fills the feature while the reopened '
      'sheet shows the closed sheet\'s 2: they are refused with "A map '
      "feature can have up to 20 photos, so 2 weren't added.\", their "
      'placeholders go, and the feature stays at 20',
      (tester) async {
        final (photos, property, feeder) = await _feeder(tester, saved: 18);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        await _closeSheet(tester);
        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 2);
        await photos.photos.addAll([
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ], featureId: feeder.id);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_sheet, findsOneWidget);
        expect(_placeholders(tester), 0);
        expect(await _live(photos, feeder.id), 20);
        expect(photos.intake.discarded, hasLength(2));
        expect(
          find.text(
            "A map feature can have up to 20 photos, so 2 weren't added.",
          ),
          findsOneWidget,
          reason: '${_snackbarTexts()}',
        );
        expect(find.text('2 photos added'), findsNothing);
        expect(_service(tester).photosPreparing(feeder.id), 0);
      },
    );
  });

  group('QA S04-26 AC5: picks that end without photos never count', () {
    for (final (name, result) in [
      ('a canceled gallery', PhotoSourceResult.canceled),
      (
        'a refused gallery',
        const PhotoSourceResult.failed(PhotoSourceFailure.galleryDenied),
      ),
      (
        'a failed gallery',
        const PhotoSourceResult.failed(PhotoSourceFailure.failed),
      ),
    ]) {
      testWidgets('QA S04-26 AC5: $name: nothing is counted, no placeholder, '
          'and the next pick has all the room', (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 10);
        await _openSheet(tester, photos, feeder.id);
        photos.source.gallery = result;
        await tester.tap(_add);
        await _frames(tester);
        await tester.tap(find.text('Choose from gallery'));
        await _frames(tester);
        expect(_placeholders(tester), 0);
        expect(_service(tester).featuresPreparingPhotos, isEmpty);
        expect(photos.intake.calls, isEmpty);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        await tester.ensureVisible(_add);
        await tester.pumpAndSettle();
        await _pick(tester, photos, ['a.jpg']);
        await tester.pumpAndSettle();
        expect(photos.source.galleryLimits, [10, 10]);
        expect(await _live(photos, feeder.id), 11);
      });
    }

    testWidgets(
      'QA S04-26 AC5: the "Add photos" sheet closed without a choice: '
      'nothing is counted',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 10);
        await _openSheet(tester, photos, feeder.id);
        await tester.tap(_add);
        await _frames(tester);
        expect(find.text('Choose from gallery'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await _frames(tester);
        expect(find.text('Choose from gallery'), findsNothing);
        expect(_service(tester).featuresPreparingPhotos, isEmpty);
        expect(_placeholders(tester), 0);
      },
    );

    testWidgets(
      'QA S04-26 AC5: the intake itself throws: its error escapes as before '
      '(S04-34), and the count still goes to 0 and the placeholders go',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 10);
        photos.intake.hold = Completer<void>();
        photos.intake.next = (_, _, _) => throw StateError('intake broke');
        await _openSheet(tester, photos, feeder.id);
        final errors = <Object>[];
        await _pickCatching(tester, photos, ['a.jpg', 'b.jpg'], errors);
        expect(_placeholders(tester), 2);
        expect(_service(tester).photosPreparing(feeder.id), 2);

        photos.intake.hold!.complete();
        await _frames(tester);
        expect(errors, [isA<StateError>()]);
        expect(tester.takeException(), isNull);
        expect(_service(tester).photosPreparing(feeder.id), 0);
        expect(_service(tester).featuresPreparingPhotos, isEmpty);
        expect(_placeholders(tester), 0);
        expect(await _live(photos, feeder.id), 10);
      },
    );

    testWidgets(
      'QA S04-26 AC5: the intake throws for a sheet closed meanwhile: the '
      'reopened sheet gets its room back',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 18);
        photos.intake.hold = Completer<void>();
        photos.intake.next = (_, _, _) => throw StateError('intake broke');
        await _openSheet(tester, photos, feeder.id);
        final errors = <Object>[];
        await _pickCatching(tester, photos, ['a.jpg', 'b.jpg'], errors);
        await _closeSheet(tester);
        expect(_service(tester).photosPreparing(feeder.id), 2);
        photos.intake.hold!.complete();
        await _frames(tester);
        expect(errors, [isA<StateError>()]);
        expect(_service(tester).photosPreparing(feeder.id), 0);
        photos.intake
          ..hold = null
          ..next = null;

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholders(tester), 0);
        await _pick(tester, photos, ['c.jpg', 'd.jpg']);
        await tester.pumpAndSettle();
        expect(photos.source.galleryLimits, [2, 2]);
        expect(await _live(photos, feeder.id), 20);
      },
    );

    // Changed on 2026-12-04 by S04-36 (AC5, v0.4.0 observation 15): the 2
    // were stored as live rows on the deleted feature and "2 photos added"
    // showed; they are now stored with the feature's `deleted_at`, and
    // nothing is said of them (S04-36 AC1, AC4).
    testWidgets('QA S04-26 AC5: a feature deleted while its photos are being '
        'prepared: the count still goes to 0 (since S04-36 the 2 are stored '
        "with the feature's `deleted_at` and no message shows, observation "
        '15)', (tester) async {
      final (photos, _, feeder) = await _feeder(tester, saved: 3);
      photos.intake.hold = Completer<void>();
      await _openSheet(tester, photos, feeder.id);
      await _pick(tester, photos, ['a.jpg', 'b.jpg']);
      await _closeSheet(tester);
      final deletedAt = await _service(tester).softDelete(feeder.id);
      expect(deletedAt, isNotNull);
      expect(await _live(photos, feeder.id), 0);
      expect(_service(tester).photosPreparing(feeder.id), 2);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_service(tester).photosPreparing(feeder.id), 0);
      expect(_service(tester).featuresPreparingPhotos, isEmpty);
      // Since S04-36: stored deleted with the feature, and nothing shows.
      expect(await _live(photos, feeder.id), 0);
      final rows = await (photos.db.select(
        photos.db.photos,
      )..where((p) => p.mapFeatureId.equals(feeder.id))).get();
      expect(rows, hasLength(5));
      expect(rows.map((row) => row.deletedAt), everyElement(deletedAt));
      expect(find.text('2 photos added'), findsNothing);
      expect(
        find.byType(SnackBar),
        findsNothing,
        reason: '${_snackbarTexts()}',
      );
    });
  });
}
