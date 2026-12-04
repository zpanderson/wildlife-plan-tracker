// S04-26 AC4 and AC5 on the feature sheet (observation 271): the photos
// being prepared are counted by feature id, so a sheet closed and opened
// again shows them and offers only what is left; a closed sheet's photos
// refused meanwhile still say so; and every ending takes them off the
// count.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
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

Finder _placeholder(int index) =>
    _inSheet(find.byKey(ValueKey('photo-preparing-$index')));

FeatureService _service(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(featureServiceProvider);

/// The app on the Map tab, with Feeder 4 holding [saved] photos.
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

/// Opens Feeder 4's sheet and scrolls to "Add photos".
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

final _add = _inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));

/// "Add photos", then "Choose from gallery", which gives [names].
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

void main() {
  group('S04-26 AC4: a sheet closed and opened again', () {
    testWidgets(
      'S04-26 AC4: with 16 photos and 2 being prepared, the sheet closed and '
      'opened again shows the 2 and offers only the 2 left; when they are '
      'saved the placeholders go',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 16);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        expect(photos.source.galleryLimits, [4]);
        expect(_placeholder(1), findsOneWidget);
        await _closeSheet(tester);

        await _openSheet(tester, photos, feeder.id);
        expect(_placeholder(0), findsOneWidget);
        expect(_placeholder(1), findsOneWidget);
        expect(_placeholder(2), findsNothing);
        await _pick(tester, photos, ['c.jpg', 'd.jpg']);
        expect(photos.source.galleryLimits, [4, 2]);
        expect(photos.intake.calls.last.reserved, 2);
        expect(photos.intake.calls.last.remaining, 2);
        expect(_placeholder(3), findsOneWidget);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(await _live(photos, feeder.id), 20);
        expect(photos.intake.discarded, isEmpty);
        expect(_placeholder(0), findsNothing);
        expect(_service(tester).photosPreparing(feeder.id), 0);
      },
    );

    testWidgets(
      'S04-26 AC4: with 18 photos and 2 being prepared, the reopened sheet '
      'is full: "A map feature can have up to 20 photos." and the gallery '
      "isn't opened",
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 18);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        await _closeSheet(tester);

        await _openSheet(tester, photos, feeder.id);
        await tester.tap(_add);
        await _frames(tester);
        expect(
          find.text('A map feature can have up to 20 photos.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Choose from gallery'));
        await _frames(tester);
        expect(photos.source.galleryLimits, [2]);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await _live(photos, feeder.id), 20);
        expect(find.text('2 photos added'), findsOneWidget);
      },
    );

    testWidgets(
      'S04-26 AC4: a closed sheet\'s 2 photos, refused because the feature '
      'filled meanwhile (another writer): the feature stays at 20, their '
      'files are deleted, and "A map feature can have up to 20 photos, so 2 '
      'weren\'t added." shows',
      (tester) async {
        final (photos, property, feeder) = await _feeder(tester, saved: 18);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        await _closeSheet(tester);
        // Another writer (later, sync) fills the feature meanwhile.
        await photos.photos.addAll([
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ], featureId: feeder.id);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(await _live(photos, feeder.id), 20);
        expect(photos.intake.discarded, hasLength(2));
        expect(
          find.text(
            "A map feature can have up to 20 photos, so 2 weren't added.",
          ),
          findsOneWidget,
        );
        expect(_service(tester).photosPreparing(feeder.id), 0);
      },
    );
  });

  group('S04-26 AC5: every ending takes the photos off the count', () {
    testWidgets(
      'S04-26 AC5: saved, with the sheet open: the count goes to 0 and the '
      'sheet offers the rest again',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 10);
        photos.intake.hold = Completer<void>();
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg', 'b.jpg']);
        expect(_service(tester).photosPreparing(feeder.id), 2);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        photos.intake.hold = null;
        expect(_service(tester).photosPreparing(feeder.id), 0);
        // "2 photos added" goes, so it covers nothing.
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        await tester.ensureVisible(_add);
        await tester.pumpAndSettle();
        await _pick(tester, photos, ['c.jpg']);
        await tester.pumpAndSettle();
        expect(photos.source.galleryLimits, [10, 8]);
        expect(await _live(photos, feeder.id), 13);
      },
    );

    testWidgets(
      'S04-26 AC5: nothing prepared (every photo failed): the count goes to '
      '0 and the placeholders go',
      (tester) async {
        final (photos, _, feeder) = await _feeder(tester, saved: 5);
        photos.intake.hold = Completer<void>();
        photos.intake.next = (_, _, _) =>
            const PhotoIntakeResult(messages: ["a.jpg couldn't be added."]);
        await _openSheet(tester, photos, feeder.id);
        await _pick(tester, photos, ['a.jpg']);
        expect(_placeholder(0), findsOneWidget);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(_placeholder(0), findsNothing);
        expect(_service(tester).photosPreparing(feeder.id), 0);
        expect(find.text("a.jpg couldn't be added."), findsOneWidget);
      },
    );
  });
}
