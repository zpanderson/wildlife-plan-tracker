// QA round 27 (S04-47 AC4) on real files: the real PhotoIntake on a
// LocalFileStore feeds the entry form's FormPhotoList. Photos are prepared
// for real (their copies written), and their delivery to the list is held,
// as a photo still being prepared when "Discard" is chosen. After
// `discardNew()` and the releases, nothing is left in the app's folders,
// the gallery copies stay, and the list holds no new photo.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_list.dart';

import '../../support/photo_fakes.dart';

const _propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';

void main() {
  late Directory root;
  late Directory pickedDir;
  late PickedFolder picked;
  late FakeGallerySaver gallery;
  late PhotoIntake intake;
  late FormPhotoList photos;
  var seed = 1;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('qa27_store');
    pickedDir = await Directory.systemTemp.createTemp('qa27_picked');
    picked = PickedFolder(pickedDir);
    gallery = FakeGallerySaver();
    intake = PhotoIntake(
      store: LocalFileStore(() async => root),
      exif: FakeExifReader(),
      sizes: FakeImageSizeReader(PixelSize(4032, 3024)),
      displayCopies: FakeDisplayCopyMaker(),
      gallery: gallery,
      location: FakePhotoLocation(),
      clock: () => DateTime.utc(2026, 3, 14, 20, 42, 7),
    );
    photos = FormPhotoList(
      propertyId: _propertyId,
      discardFiles: intake.discard,
    );
  });
  tearDown(() async {
    photos.dispose();
    await root.delete(recursive: true);
    await pickedDir.delete(recursive: true);
  });

  /// Every file in the app's folder.
  List<String> files() => [
    for (final entity in root.listSync(recursive: true))
      if (entity is File) entity.path.substring(root.path.length),
  ];

  /// Prepares one photo for real (its copies are written now).
  Future<List<PreparedPhoto>> prepare(PhotoOrigin origin) async {
    final result = await intake.prepare(
      [picked.photo('IMG_${seed++}.jpg', jpegBytes(seed: seed))],
      PhotoIntakeTarget(
        kind: PhotoTarget.entry,
        propertyId: _propertyId,
        existing: photos.existing,
      ),
      origin: origin,
    );
    expect(result.photos, hasLength(1));
    return result.photos;
  }

  test(
    'QA S04-47 AC4: "Discard" with one photo on the form and two still '
    'being delivered (a camera one and a gallery one): the copies on the '
    'form are deleted at once, each held one when it is delivered, and '
    'nothing is left in the app\'s folders; the gallery copy stays',
    () async {
      // Changed on 2026-12-05 by S04-35 AC3: `FormPhotoList.addPrepared` is
      // gone (no caller in lib/); the photo is added as the app adds it.
      photos.preparing(1, Future.value(await prepare(PhotoOrigin.gallery)));
      await photos.idle;
      final camera = Completer<List<PreparedPhoto>>();
      final gallery1 = Completer<List<PreparedPhoto>>();
      photos
        ..preparing(1, camera.future, origin: PhotoOrigin.camera)
        ..preparing(1, gallery1.future);
      final cameraPhoto = await prepare(PhotoOrigin.camera);
      final galleryPhoto = await prepare(PhotoOrigin.gallery);
      expect(files(), hasLength(6), reason: 'an original and a display copy');
      expect(gallery.saves, hasLength(1), reason: 'the camera photo');

      await photos.discardNew();
      expect(files(), hasLength(4), reason: 'the form\'s photo, at once');
      expect(photos.newPhotos, isEmpty);
      expect(photos.isPreparing, isTrue, reason: 'not waited for');

      camera.complete(cameraPhoto);
      await photos.idle.timeout(const Duration(seconds: 1), onTimeout: () {});
      await pumpEventQueue();
      expect(files(), hasLength(2), reason: 'the camera photo once delivered');
      gallery1.complete(galleryPhoto);
      await photos.idle;
      await pumpEventQueue();
      expect(files(), isEmpty, reason: 'no copy is left');
      expect(photos.newPhotos, isEmpty, reason: 'none is put on the list');
      // The photo that was on the form keeps its tile until the form closes,
      // as before S04-47 (`discardNew` empties the new photos, not the
      // tiles); the held ones never get one.
      expect(
        photos.items.map((item) => item.id),
        isNot(
          anyElement(isIn([cameraPhoto.single.id, galleryPhoto.single.id])),
        ),
      );
      expect(photos.items, hasLength(1), reason: 'as built (observation 113)');
      expect(photos.preparingCount, 0);
      expect(gallery.saves, hasLength(1), reason: 'the gallery copy stays');
    },
  );

  test('QA S04-47 AC4: a preparation that fails after "Discard" leaves '
      'nothing and throws nothing; one delivered afterwards with nothing '
      '(every photo skipped) is fine too', () async {
    final failing = Completer<List<PreparedPhoto>>();
    final empty = Completer<List<PreparedPhoto>>();
    photos
      ..preparing(1, failing.future)
      ..preparing(2, empty.future);
    expect(photos.preparingCount, 3);
    await photos.discardNew();
    failing.completeError(StateError('QA: preparation failed'));
    empty.complete(const []);
    await photos.idle;
    expect(files(), isEmpty);
    expect(photos.items, isEmpty);
    expect(photos.preparingCount, 0);
  });

  test('QA S04-47 AC4: a photo delivered after the list is disposed is '
      'deleted as before (S03-16), "Discard" or not', () async {
    final held = Completer<List<PreparedPhoto>>();
    photos.preparing(1, held.future);
    final photo = await prepare(PhotoOrigin.gallery);
    expect(files(), hasLength(2));
    final list = photos;
    photos = FormPhotoList(
      propertyId: _propertyId,
      discardFiles: intake.discard,
    );
    list.dispose();
    held.complete(photo);
    await pumpEventQueue();
    // The deletions are real file I/O: under load they can take longer
    // than the event queue's 20 turns (QA round 28 saw it once in a full
    // run, observation 119), so wait up to 2 seconds for them.
    for (var i = 0; i < 200 && files().isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(files(), isEmpty);
  });
}
