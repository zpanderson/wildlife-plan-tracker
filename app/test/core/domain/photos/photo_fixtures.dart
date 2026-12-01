import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';

/// S03-14's GPSLatitude: 30° 45' 3.6864" (30.751024).
const fixtureLatitude = <ExifRational>[(30, 1), (45, 1), (36864, 10000)];

/// S03-14's GPSLongitude: 98° 40' 31.4868" (98.675413).
const fixtureLongitude = <ExifRational>[(98, 1), (40, 1), (314868, 10000)];

/// S03-14's fixture: DateTimeOriginal "2026:03:14 15:42:07",
/// OffsetTimeOriginal "-05:00", S03-6 AC1's point and Orientation 6.
const exifFixture = ExifValues(
  dateTimeOriginal: '2026:03:14 15:42:07',
  offsetTimeOriginal: '-05:00',
  gpsLatitudeRef: 'N',
  gpsLatitude: fixtureLatitude,
  gpsLongitudeRef: 'W',
  gpsLongitude: fixtureLongitude,
  orientation: 6,
);
