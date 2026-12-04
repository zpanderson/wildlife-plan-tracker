// S04-26 AC3 (observation 193): with room for one photo and a pick of A, B
// and a copy of B, the snackbar counts B and its copy as over the limit and
// never says the copy is "already on this entry". The real PhotoIntake on
// real files, behind the "Add photos" sheet and a fake gallery.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';

import '../../support/photo_fakes.dart';

const _propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late PhotoIntake intake;
  late FakePhotoSource source;

  setUp(() {
    root = Directory.systemTemp.createTempSync('s04_26_store');
    pickedDir = Directory.systemTemp.createTempSync('s04_26_picked');
    picked = PickedFolder(pickedDir);
    source = FakePhotoSource();
    intake = PhotoIntake(
      store: LocalFileStore(() async => root),
      exif: FakeExifReader(),
      sizes: FakeImageSizeReader(PixelSize(4032, 3024)),
      displayCopies: FakeDisplayCopyMaker(),
      gallery: FakeGallerySaver(),
      location: FakePhotoLocation(),
      clock: () => DateTime.utc(2026, 3, 14, 20, 42, 7),
    );
  });
  tearDown(() {
    root.deleteSync(recursive: true);
    pickedDir.deleteSync(recursive: true);
  });

  /// "Add photos" for [kind] with [existing] live photos, then "Choose from
  /// gallery"; returns what was prepared once the snackbar shows.
  Future<List<PreparedPhoto>> pick(
    WidgetTester tester, {
    required PhotoTarget kind,
    required int existing,
  }) async {
    final results = <List<PreparedPhoto>>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          photoSourceProvider.overrideWithValue(source),
          photoIntakeProvider.overrideWithValue(intake),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async => results.add(
                    await addPhotos(
                      context,
                      ref,
                      target: PhotoIntakeTarget(
                        kind: kind,
                        propertyId: _propertyId,
                        existing: [
                          for (var i = 0; i < existing; i++)
                            (contentHash: 'h$i', isDeleted: false),
                        ],
                      ),
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    // The intake reads real files: give it real time.
    for (var i = 0; i < 200 && results.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(results, hasLength(1), reason: 'the pick never finished');
    return results.single;
  }

  String snackbar() =>
      (find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Text),
                  )
                  .evaluate()
                  .single
                  .widget
              as Text)
          .data!;

  testWidgets(
    'S04-26 AC3: room for one photo and a pick of A, B and a copy of B: A '
    'is added, and the message counts B and its copy as over the limit, '
    'with no "already on this entry"',
    (tester) async {
      source.gallery = PhotoSourceResult.picked([
        picked.photo('A.jpg', jpegBytes(seed: 1)),
        picked.photo('B.jpg', jpegBytes(seed: 2)),
        picked.photo('B copy.jpg', jpegBytes(seed: 2)),
      ]);
      final added = await pick(tester, kind: PhotoTarget.entry, existing: 19);
      expect(added.map((photo) => photo.fileName), ['A.jpg']);
      expect(
        snackbar(),
        "An entry can have up to 20 photos, so 2 weren't added.",
      );
      expect(find.textContaining('already on'), findsNothing);
    },
  );

  testWidgets(
    'S04-26 AC3: only accepted photos count as repeats: a copy of A, which '
    'was added, is still "already on this map feature"',
    (tester) async {
      source.gallery = PhotoSourceResult.picked([
        picked.photo('A.jpg', jpegBytes(seed: 1)),
        picked.photo('A copy.jpg', jpegBytes(seed: 1)),
        picked.photo('B.jpg', jpegBytes(seed: 2)),
      ]);
      final added = await pick(tester, kind: PhotoTarget.feature, existing: 19);
      expect(added.map((photo) => photo.fileName), ['A.jpg']);
      expect(
        snackbar(),
        "A copy.jpg is already on this map feature, so it wasn't added "
        'again. A map feature can have up to 20 photos, so 1 wasn\'t added.',
      );
    },
  );
}
