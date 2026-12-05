// S04-35 AC8 (v0.4.0 observation 17): S03-14 AC8's "huge numbers never
// throw" test takes the wall-clock path since S04-26 AC1 ("-14:00" is out
// of range), so this one pins the instant path at the top of the range.
// S03-14's own test (photo_metadata_test.dart) stays as it is.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

void main() {
  test('S04-35 AC8: "9999:12:31 23:59:59" with "-12:00" reads as an instant '
      'in year 10000, with nothing thrown', () {
    late PhotoMetadata metadata;
    expect(
      () => metadata = photoMetadataFromExif(
        const ExifValues(
          dateTimeOriginal: '9999:12:31 23:59:59',
          offsetTimeOriginal: '-12:00',
        ),
      ),
      returnsNormally,
    );
    final takenAt = metadata.takenAt!;
    expect(takenAt.isInstant, isTrue);
    expect(takenAt.value, DateTime.utc(10000, 1, 1, 11, 59, 59));
    expect(takenAt.value.year, 10000);
    expect(
      takenAt,
      PhotoTakenAt.instant(DateTime.utc(10000, 1, 1, 11, 59, 59)),
    );
  });
}
