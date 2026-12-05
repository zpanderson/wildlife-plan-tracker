// QA round 4 (v0.4.0), S04-26 AC3 with the real PhotoIntake on real
// files behind "Add photos" and a fake gallery: copies of A, copies across
// the limit, a copy of a live photo, and the files of every photo left
// out deleted.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';

import '../../support/photo_fakes.dart';

const _propertyId = '0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d';

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late PhotoIntake intake;
  late FakePhotoSource source;

  setUp(() {
    root = Directory.systemTemp.createTempSync('qa_r4_store');
    pickedDir = Directory.systemTemp.createTempSync('qa_r4_picked');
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

  /// The SHA-256 the intake would give [bytes].
  String hashOf(List<int> bytes) {
    final file = File(p.join(pickedDir.path, 'hash_${bytes.hashCode}'))
      ..writeAsBytesSync(bytes);
    final hash = fileSha256(file.path);
    file.deleteSync();
    return hash;
  }

  Future<List<PreparedPhoto>> pick(
    WidgetTester tester, {
    required PhotoTarget kind,
    required List<String> existing,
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
                          for (final hash in existing)
                            (contentHash: hash, isDeleted: false),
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
    for (var i = 0; i < 300 && results.isEmpty; i++) {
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

  List<String> others(int count) => [
    for (var i = 0; i < count; i++) 'other-$i',
  ];

  testWidgets('QA S04-26 AC3: room for one and a pick of A and two copies '
      'of A: A is added and its copies are "already on this entry"', (
    tester,
  ) async {
    source.gallery = PhotoSourceResult.picked([
      picked.photo('A.jpg', jpegBytes(seed: 1)),
      picked.photo('A copy.jpg', jpegBytes(seed: 1)),
      picked.photo('A copy 2.jpg', jpegBytes(seed: 1)),
    ]);
    final added = await pick(
      tester,
      kind: PhotoTarget.entry,
      existing: others(19),
    );
    expect(added.map((photo) => photo.fileName), ['A.jpg']);
    expect(
      snackbar(),
      "2 photos are already on this entry, so they weren't added again.",
    );
    expect(picked.deleted.toSet(), {'A.jpg', 'A copy.jpg', 'A copy 2.jpg'});
  });

  testWidgets(
    'QA S04-26 AC3: copies across the limit: room for two and A, B, C, a '
    'copy of C and a copy of A: A and B are added, the copy of A is '
    '"already on", and C and its copy are over the limit',
    (tester) async {
      source.gallery = PhotoSourceResult.picked([
        picked.photo('A.jpg', jpegBytes(seed: 1)),
        picked.photo('B.jpg', jpegBytes(seed: 2)),
        picked.photo('C.jpg', jpegBytes(seed: 3)),
        picked.photo('C copy.jpg', jpegBytes(seed: 3)),
        picked.photo('A copy.jpg', jpegBytes(seed: 1)),
      ]);
      final added = await pick(
        tester,
        kind: PhotoTarget.feature,
        existing: others(18),
      );
      expect(added.map((photo) => photo.fileName), ['A.jpg', 'B.jpg']);
      expect(
        snackbar(),
        "A copy.jpg is already on this map feature, so it wasn't added "
        "again. A map feature can have up to 20 photos, so 2 weren't "
        'added.',
      );
    },
  );

  testWidgets('QA S04-26 AC3: room for one and a copy of a live photo, '
      'then New and New 2: the copy is "already on this entry" and takes no '
      'room, New is added and New 2 is over the limit', (tester) async {
    final liveBytes = jpegBytes(seed: 7);
    source.gallery = PhotoSourceResult.picked([
      picked.photo('Live copy.jpg', liveBytes),
      picked.photo('New.jpg', jpegBytes(seed: 8)),
      picked.photo('New 2.jpg', jpegBytes(seed: 10)),
    ]);
    final added = await pick(
      tester,
      kind: PhotoTarget.entry,
      existing: [...others(18), hashOf(liveBytes)],
    );
    expect(added.map((photo) => photo.fileName), ['New.jpg']);
    expect(
      snackbar(),
      "Live copy.jpg is already on this entry, so it wasn't added again. "
      "An entry can have up to 20 photos, so 1 wasn't added.",
    );
  });

  testWidgets('QA S04-26 AC3: room for one, B, a copy of B and a copy of a '
      'live photo: B is added, its copy and the live copy are "already '
      'on"', (tester) async {
    final liveBytes = jpegBytes(seed: 9);
    source.gallery = PhotoSourceResult.picked([
      picked.photo('B.jpg', jpegBytes(seed: 2)),
      picked.photo('B copy.jpg', jpegBytes(seed: 2)),
      picked.photo('Live copy.jpg', liveBytes),
    ]);
    final added = await pick(
      tester,
      kind: PhotoTarget.entry,
      existing: [...others(18), hashOf(liveBytes)],
    );
    expect(added.map((photo) => photo.fileName), ['B.jpg']);
    expect(
      snackbar(),
      "2 photos are already on this entry, so they weren't added again.",
    );
  });
}
