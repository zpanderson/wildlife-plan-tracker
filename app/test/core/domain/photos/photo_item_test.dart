// S03-16 and S03-17: the photo item's labels, the dialogs' texts, and the
// fallback place of an entry's photos.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_item.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';
const photoId = '0b6f3c1e-2a4d-4e5f-8a7b-9c0d1e2f3a4b';

void main() {
  group('S03-16 AC14: thumbnail semantics', () {
    test('S03-16 AC14: "Photo 2 of 5, taken in app, Mar 14, 2026"', () {
      expect(
        photoSemanticsLabel(
          2,
          5,
          PhotoOrigin.camera,
          DateTime(2026, 3, 14, 15),
        ),
        'Photo 2 of 5, taken in app, Mar 14, 2026',
      );
    });

    test('S03-16 AC14: "Photo 2 of 5, imported from gallery, Mar 14, 2026", and no date when it has none', () {
      expect(
        photoSemanticsLabel(2, 5, PhotoOrigin.gallery, DateTime(2026, 3, 14)),
        'Photo 2 of 5, imported from gallery, Mar 14, 2026',
      );
      expect(
        photoSemanticsLabel(1, 1, PhotoOrigin.gallery, null),
        'Photo 1 of 1, imported from gallery',
      );
    });
  });

  group('S03-16 AC6: the viewer', () {
    test('S03-16 AC6: the title is "2 of 5"', () {
      expect(viewerTitle(2, 5), '2 of 5');
    });

    test(
      "S03-16 AC6: the origin line: also in, or not in, the phone's gallery",
      () {
        expect(
          photoOriginLine(PhotoOrigin.camera, GalleryCopyState.saved),
          "Taken in app · Also in the phone's gallery",
        );
        expect(
          photoOriginLine(PhotoOrigin.camera, GalleryCopyState.failed),
          "Taken in app · Not in the phone's gallery",
        );
        expect(photoOriginLine(PhotoOrigin.camera, null), 'Taken in app');
        expect(
          photoOriginLine(PhotoOrigin.gallery, null),
          'Imported from gallery',
        );
      },
    );
  });

  group('S03-16 AC5, AC8, AC13 and S03-17 AC2, AC3, AC5: texts', () {
    test('S03-16 AC5: "Discard 3 new photos?" and its text', () {
      expect(discardNewTitle(3), 'Discard 3 new photos?');
      expect(discardNewTitle(1), 'Discard 1 new photo?');
      expect(discardNewText(3), "They haven't been saved with the entry.");
      expect(
        photosYouTookStayText,
        "Photos you took are still in the phone's gallery.",
      );
    });

    test('S03-16 AC8, S03-17 AC3: "It will be removed from this entry." or "… from Feeder 4."', () {
      expect(
        photoRemovedFromText('this entry'),
        'It will be removed from this entry.',
      );
      expect(
        photoRemovedFromText('Feeder 4'),
        'It will be removed from Feeder 4.',
      );
      expect(deletePhotoTitle, 'Delete this photo?');
    });

    test('S03-16 AC13, S03-17 AC5: "Its 3 photos are deleted with it.", with the gallery line when any has a copy', () {
      expect(deletedWithText(3), 'Its 3 photos are deleted with it.');
      expect(deletedWithText(1), 'Its 1 photo is deleted with it.');
      expect(
        deletedWithText(2, anyInGallery: true),
        "Its 2 photos are deleted with it. Copies in the phone's gallery stay.",
      );
      expect(deletedWithText(0), '');
    });

    test('S07-7 AC9: a census entry\'s line names its counts or harvest '
        'details first, with its photos and files', () {
      expect(
        deletedWithText(0, census: 'counts'),
        'Its counts are deleted with it.',
      );
      expect(
        deletedWithText(2, census: 'counts'),
        'Its counts and 2 photos are deleted with it.',
      );
      expect(
        deletedWithText(0, census: 'harvest details'),
        'Its harvest details are deleted with it.',
      );
      expect(
        deletedWithText(1, census: 'harvest details'),
        'Its harvest details and 1 photo are deleted with it.',
      );
      expect(
        deletedWithText(0, files: 1, census: 'counts'),
        'Its counts and 1 file are deleted with it.',
      );
      expect(
        deletedWithText(2, files: 1, census: 'counts'),
        'Its counts, 2 photos and 1 file are deleted with it.',
      );
      expect(
        deletedWithText(1, census: 'counts', anyInGallery: true),
        "Its counts and 1 photo are deleted with it. Copies in the phone's "
        'gallery stay.',
      );
    });

    test('S03-17 AC2: "2 photos added", "1 photo added"', () {
      expect(photosAddedMessage(2), '2 photos added');
      expect(photosAddedMessage(1), '1 photo added');
    });
  });

  group('S03-16: PhotoItem', () {
    final prepared = PreparedPhoto(
      id: photoId,
      propertyId: propertyId,
      origin: PhotoOrigin.camera,
      fileName: 'IMG_0001.heic',
      type: PhotoType.heic,
      sizeBytes: 10,
      contentHash: 'a' * 64,
      displaySizeBytes: 5,
      location: GeoPoint(30.75, -98.67),
      locationSource: PhotoValueSource.device,
      locationAccuracyMeters: 8,
      galleryCopy: GalleryCopyState.saved,
    );

    test('S03-16: a prepared photo is new, with its keys, position and gallery copy', () {
      final item = PhotoItem.prepared(prepared, includeInReport: true);
      expect(item.isNew, isTrue);
      expect(item.hasDisplay, isTrue);
      expect(item.hasGalleryCopy, isTrue);
      expect(
        item.originalKey!.relativePath,
        'photos/$propertyId/$photoId.heic',
      );
      expect(item.displayKey!.kind, FileKind.photoDisplay);
      expect(item.position!.source, PhotoValueSource.device);
      expect(item.contentHash, 'a' * 64);
    });

    test('S03-16 AC2: a photo being prepared has no files', () {
      const item = PhotoItem.preparing('preparing-0', propertyId: propertyId);
      expect(item.isPreparing, isTrue);
      expect(item.originalKey, isNull);
      expect(item.displayKey, isNull);
    });

    test('S03-16: copyWith changes only the caption and the setting', () {
      final item = PhotoItem.prepared(prepared, includeInReport: true);
      final changed = item.copyWith(
        caption: () => 'Dawn',
        includeInReport: false,
      );
      expect(changed.caption, 'Dawn');
      expect(changed.includeInReport, isFalse);
      expect(changed.id, item.id);
      expect(changed.copyWith(caption: () => null).caption, isNull);
    });
  });

  group('S03-16 AC11: an entry photo\'s place', () {
    // One place from the beginning each (S05-7 AC4 reads it on a date).
    final feeder = PhotoFeature.always(
      'Feeder 4',
      PointGeometry(GeoPoint(30.75102, -98.67541)),
    );
    final plot = PhotoFeature.always(
      'Food plot 2',
      AreaGeometry([
        AreaPart([
          GeoPoint(30.00, -98.00),
          GeoPoint(30.00, -97.99),
          GeoPoint(30.01, -97.99),
          GeoPoint(30.01, -98.00),
        ]),
      ]),
    );
    final boundary = AreaGeometry([
      AreaPart([
        GeoPoint(30.0, -99.0),
        GeoPoint(30.0, -98.0),
        GeoPoint(31.0, -98.0),
        GeoPoint(31.0, -99.0),
      ]),
    ]);

    test('S03-16 AC11: one linked feature is the fallback; its position or centroid', () {
      expect(
        photoLocationIn(null, entryPhotoPlace(linked: [feeder])).label,
        '30.75102, -98.67541 · From Feeder 4, since the photo has no location',
      );
      expect(
        photoLocationIn(null, entryPhotoPlace(linked: [plot])).label,
        '30.00500, -97.99500 · From Food plot 2, since the photo has no location',
      );
    });

    test('S03-16 AC11: two features, or none, give the position logged on site, or "No location"', () {
      final logged = GeoPoint(30.5, -98.5);
      for (final linked in [
        [feeder, plot],
        <PhotoFeature>[],
      ]) {
        final onSite = entryPhotoPlace(
          linked: linked,
          loggedAt: logged,
          loggedAccuracyMeters: 8,
          boundary: boundary,
        );
        expect(onSite.logged!.status, LoggedSiteStatus.onSite);
        expect(
          photoLocationIn(null, onSite).kind,
          PhotoLocationKind.loggedOnSite,
        );
        final rough = entryPhotoPlace(
          linked: linked,
          loggedAt: logged,
          loggedAccuracyMeters: 200,
          boundary: boundary,
        );
        expect(photoLocationIn(null, rough).label, 'No location');
        expect(
          photoLocationIn(null, entryPhotoPlace(linked: linked)).label,
          'No location',
        );
      }
    });

    test('S03-16 AC11: a photo with its own GPS keeps it throughout', () {
      final own = PhotoPosition(GeoPoint(30.1, -98.1), PhotoValueSource.exif);
      for (final place in [
        entryPhotoPlace(linked: [feeder]),
        entryPhotoPlace(linked: [plot]),
        noPhotoPlace,
      ]) {
        expect(
          photoLocationIn(own, place).label,
          '30.10000, -98.10000 · From the photo',
        );
      }
    });
  });
}
