// S06-12 AC5: the report copies' sizes (core/domain/report/report_copies.dart):
// 1,280 px and 320 px on the long edge at quality 75, never enlarged.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_copies.dart';

void main() {
  test('S06-12 AC5: the copies are 1,280 px and 320 px at quality 75', () {
    expect(reportPhotoLongEdge, 1280);
    expect(reportThumbnailLongEdge, 320);
    expect(reportCopyJpegQuality, 75);
  });

  test('S06-12 AC5: a copy is its long edge, keeps its shape, rounds its '
      'short edge, and is never enlarged', () {
    expect(reportCopySize(PixelSize(2048, 1536), 1280), PixelSize(1280, 960));
    expect(reportCopySize(PixelSize(1536, 2048), 320), PixelSize(240, 320));
    expect(reportCopySize(PixelSize(3000, 2000), 1280), PixelSize(1280, 853));
    expect(reportCopySize(PixelSize(2000, 2000), 320), PixelSize(320, 320));
    expect(reportCopySize(PixelSize(5000, 1), 320), PixelSize(320, 1));
    expect(reportCopySize(PixelSize(800, 600), 1280), PixelSize(800, 600));
    expect(reportCopySize(PixelSize(1280, 1), 1280), PixelSize(1280, 1));
  });
}
