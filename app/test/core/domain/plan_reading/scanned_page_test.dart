import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart'
    show PixelSize;
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';

void main() {
  test('S14-7: a Letter or Legal page is drawn at 200 dots an inch', () {
    expect(pdfPictureSize(612, 792), PixelSize(1700, 2200));
    expect(pdfPictureSize(792, 612), PixelSize(2200, 1700));
    expect(pdfPictureSize(612, 1008), PixelSize(1700, 2800));
  });

  test('S14-7: a page or photo past the pixel cap is shrunk to fit it, in '
      'its own shape', () {
    for (final size in [
      pdfPictureSize(1224, 1584)!, // four Letter pages, 14.9 million
      photoPictureSize(PixelSize(3024, 4032)), // a 12-megapixel photo
    ]) {
      expect(size.width * size.height, lessThanOrEqualTo(maxPagePixels));
      expect(size.width * size.height, greaterThan(maxPagePixels * 0.99));
    }
    final photo = photoPictureSize(PixelSize(3024, 4032));
    expect(photo.width / photo.height, closeTo(3024 / 4032, 0.001));
  });

  test('S14-7: a photo within the cap keeps its size', () {
    expect(photoPictureSize(PixelSize(1500, 2000)), PixelSize(1500, 2000));
    expect(photoPictureSize(PixelSize(1, 1)), PixelSize(1, 1));
  });

  test('S14-7: a page with a strange size stays within the cap or has no '
      'picture', () {
    for (final (width, height) in [
      (0.001, 1e12),
      (1e12, 0.001),
      (1e300, 1e300),
      (0.0001, 0.0001),
    ]) {
      final size = pdfPictureSize(width, height)!;
      expect(size.width * size.height, inInclusiveRange(1, maxPagePixels));
    }
    for (final (width, height) in [
      (0.0, 792.0),
      (612.0, -1.0),
      (double.nan, 792.0),
      (612.0, double.infinity),
    ]) {
      expect(pdfPictureSize(width, height), isNull);
    }
  });
}
