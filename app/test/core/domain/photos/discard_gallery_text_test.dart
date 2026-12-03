// S03-33 AC1: the entry form's discard dialog says photos are in the
// phone's gallery only when their copies were saved there.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';

const saved = GalleryCopyState.saved;
const failed = GalleryCopyState.failed;

const one =
    "1 photo you took isn't saved in the phone's gallery, so Discard "
    'deletes it.';
const two =
    "2 photos you took aren't saved in the phone's gallery, so Discard "
    'deletes them.';

void main() {
  group('S03-33 AC1: the discard dialog\'s gallery sentence', () {
    test('S03-33 AC1: every camera copy saved keeps the old sentence', () {
      const old = "Photos you took are still in the phone's gallery.";
      expect(discardGalleryText([saved]), old);
      expect(discardGalleryText([saved, saved, saved]), old);
      expect(photosYouTookStayText, old);
    });

    test('S03-33 AC1: one copy failed gives the sentence for 1', () {
      expect(discardGalleryText([failed]), one);
      expect(discardGalleryText([saved, failed, saved]), one);
    });

    test(
      'S03-33 AC1: 1 saved and 2 failed gives the sentence for 2, alone',
      () {
        final text = discardGalleryText([saved, failed, failed]);
        expect(text, two);
        expect(text, isNot(contains('still in')));
      },
    );

    test('S03-33 AC1: a copy not known yet counts as not saved', () {
      expect(discardGalleryText([null]), one);
      expect(discardGalleryText([saved, null]), one);
      expect(discardGalleryText([null, failed]), two);
    });

    test('S03-33 AC1: receipt photos count with photos, in one count', () {
      // The form passes its camera photos' copies, then its camera
      // receipts'.
      const failedPhoto = [failed], savedPhoto = [saved];
      const failedReceipt = [failed];
      expect(discardGalleryText([...failedPhoto, ...failedReceipt]), two);
      expect(discardGalleryText([...savedPhoto, ...failedReceipt]), one);
    });

    test(
      'S03-33 AC1: none taken with the camera gives no gallery sentence',
      () {
        expect(discardGalleryText(const []), '');
      },
    );

    test('S03-33 AC1: larger counts use the photo count label', () {
      expect(
        discardGalleryText(List.filled(1200, failed)),
        "1,200 photos you took aren't saved in the phone's gallery, so "
        'Discard deletes them.',
      );
    });
  });
}
