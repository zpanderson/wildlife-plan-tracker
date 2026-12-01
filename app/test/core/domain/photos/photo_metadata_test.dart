import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

import 'photo_fixtures.dart';

PhotoMetadata read(ExifValues values) => photoMetadataFromExif(values);

ExifValues dates({
  String? original,
  String? originalOffset,
  String? digitized,
  String? digitizedOffset,
}) => ExifValues(
  dateTimeOriginal: original,
  offsetTimeOriginal: originalOffset,
  dateTimeDigitized: digitized,
  offsetTimeDigitized: digitizedOffset,
);

ExifValues gps({
  String? latRef = 'N',
  List<ExifRational>? lat = fixtureLatitude,
  String? lngRef = 'W',
  List<ExifRational>? lng = fixtureLongitude,
}) => ExifValues(
  gpsLatitudeRef: latRef,
  gpsLatitude: lat,
  gpsLongitudeRef: lngRef,
  gpsLongitude: lng,
);

void main() {
  group('S03-14 AC2: the fixture', () {
    test('S03-14 AC2: takenAt is 2026-03-14 20:42:07Z, the location (30.751024, -98.675413), orientation 6', () {
      final metadata = read(exifFixture);
      expect(
        metadata.takenAt,
        PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
      );
      expect(metadata.takenAt!.isInstant, isTrue);
      expect(metadata.location, GeoPoint(30.751024, -98.675413));
      expect(metadata.location!.latitudeE6, 30751024);
      expect(metadata.location!.longitudeE6, -98675413);
      expect(metadata.orientation, 6);
    });
  });

  group('S03-14 AC3: date and time', () {
    test('S03-14 AC3: without OffsetTimeOriginal the wall-clock time 15:42:07, with no offset', () {
      final takenAt = read(dates(original: '2026:03:14 15:42:07')).takenAt!;
      expect(takenAt.isInstant, isFalse);
      expect(takenAt.value, DateTime.utc(2026, 3, 14, 15, 42, 7));
      expect(takenAt, PhotoTakenAt.wallClock(DateTime(2026, 3, 14, 15, 42, 7)));
    });

    test(
      'S03-14 AC3: "+00:00" gives 15:42:07Z and "-05:00" gives 20:42:07Z',
      () {
        expect(
          read(dates(original: '2026:03:14 15:42:07', originalOffset: '+00:00'))
              .takenAt,
          PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 15, 42, 7)),
        );
        expect(
          read(dates(original: '2026:03:14 15:42:07', originalOffset: '-05:00'))
              .takenAt,
          PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
        );
        expect(
          read(dates(original: '2026:03:14 15:42:07', originalOffset: '+05:30'))
              .takenAt,
          PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 10, 12, 7)),
        );
      },
    );

    test('S03-14 AC3: a malformed offset ("05:00", "-5") is ignored, leaving the wall-clock time', () {
      for (final offset in [
        '05:00',
        '-5',
        '+5:00',
        '-05',
        'Z',
        '-05:00:00',
        '+25:00',
      ]) {
        final takenAt = read(
          dates(original: '2026:03:14 15:42:07', originalOffset: offset),
        ).takenAt!;
        expect(takenAt.isInstant, isFalse, reason: offset);
        expect(
          takenAt.value,
          DateTime.utc(2026, 3, 14, 15, 42, 7),
          reason: offset,
        );
      }
    });

    test('S03-14 AC3: DateTimeDigitized with OffsetTimeDigitized is used when DateTimeOriginal is missing', () {
      expect(
        read(dates(digitized: '2026:03:14 15:42:07', digitizedOffset: '-05:00'))
            .takenAt,
        PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
      );
      expect(
        read(dates(digitized: '2026:03:14 15:42:07')).takenAt,
        PhotoTakenAt.wallClock(DateTime(2026, 3, 14, 15, 42, 7)),
      );
      // The original's offset doesn't apply to the digitized time.
      expect(
        read(dates(digitized: '2026:03:14 15:42:07', originalOffset: '-05:00'))
            .takenAt!
            .isInstant,
        isFalse,
      );
    });

    test('S03-14 AC3: DateTimeOriginal wins over DateTimeDigitized', () {
      expect(
        read(
          dates(
            original: '2026:03:14 15:42:07',
            digitized: '2026:03:15 09:00:00',
          ),
        ).takenAt!.value,
        DateTime.utc(2026, 3, 14, 15, 42, 7),
      );
    });

    test(
      'S03-14 AC3: IFD0 DateTime is never used: ExifValues has no field for it',
      () {
        // Only the Exif IFD's dates are carried; with neither there is no date.
        expect(read(const ExifValues(orientation: 1)).takenAt, isNull);
      },
    );

    test('S03-14 AC3: zeros, blanks, impossible dates and other formats give no date', () {
      for (final text in [
        '0000:00:00 00:00:00',
        '',
        '    ',
        '2026:02:30 10:00:00',
        '2026:03:14 25:00:00',
        '2026-03-14 15:42:07',
        '2026:03:14 15:60:00',
        '2026:03:14 15:42:60',
        '2026:13:01 10:00:00',
        '2026:03:14',
        '2026:03:14T15:42:07',
      ]) {
        expect(read(dates(original: text)).takenAt, isNull, reason: '"$text"');
      }
    });

    test(
      'S03-14 AC3: a bad DateTimeOriginal falls back to DateTimeDigitized',
      () {
        expect(
          read(
            dates(
              original: '0000:00:00 00:00:00',
              digitized: '2026:03:14 15:42:07',
            ),
          ).takenAt!.value,
          DateTime.utc(2026, 3, 14, 15, 42, 7),
        );
      },
    );

    test('S03-14 AC3: 29 February is read in a leap year only', () {
      expect(read(dates(original: '2028:02:29 12:00:00')).takenAt, isNotNull);
      expect(read(dates(original: '2026:02:29 12:00:00')).takenAt, isNull);
    });
  });

  group('S03-14 AC4: GPS', () {
    test('S03-14 AC4: any denominators: (30/1, 4506144/100000, 0/1) also gives 30.751024', () {
      final location = read(
        gps(lat: const [(30, 1), (4506144, 100000), (0, 1)]),
      ).location!;
      expect(location.latitudeE6, 30751024);
    });

    test(
      'S03-14 AC4: S and W give negative values, references read ignoring case',
      () {
        expect(
          read(gps(latRef: 'S', lngRef: 'E')).location,
          GeoPoint(-30.751024, 98.675413),
        );
        expect(
          read(gps(latRef: 's', lngRef: 'w')).location,
          GeoPoint(-30.751024, -98.675413),
        );
        expect(
          read(gps(latRef: 'n', lngRef: 'e')).location,
          GeoPoint(30.751024, 98.675413),
        );
      },
    );

    test('S03-14 AC4: a missing reference or value gives no location', () {
      expect(read(gps(latRef: null)).location, isNull);
      expect(read(gps(lngRef: null)).location, isNull);
      expect(read(gps(lat: null)).location, isNull);
      expect(read(gps(lng: null)).location, isNull);
      expect(read(gps(latRef: 'X')).location, isNull);
      expect(read(gps(latRef: 'E')).location, isNull);
      expect(read(gps(lngRef: 'N')).location, isNull);
      expect(read(gps(latRef: '')).location, isNull);
    });

    test('S03-14 AC4: a value without exactly 3 parts gives no location', () {
      expect(read(gps(lat: const [(30, 1), (45, 1)])).location, isNull);
      expect(
        read(gps(lng: const [(98, 1), (40, 1), (31, 1), (0, 1)])).location,
        isNull,
      );
      expect(read(gps(lat: const [])).location, isNull);
    });

    test(
      'S03-14 AC4: a zero denominator or a negative part gives no location',
      () {
        expect(
          read(gps(lat: const [(30, 0), (45, 1), (0, 1)])).location,
          isNull,
        );
        expect(
          read(gps(lat: const [(30, 1), (45, 1), (3, 0)])).location,
          isNull,
        );
        expect(
          read(gps(lng: const [(-98, 1), (40, 1), (0, 1)])).location,
          isNull,
        );
        expect(
          read(gps(lng: const [(98, 1), (40, -1), (0, 1)])).location,
          isNull,
        );
      },
    );

    test('S03-14 AC4: a latitude over 90 or a longitude over 180 gives no location', () {
      expect(read(gps(lat: const [(90, 1), (0, 1), (1, 1)])).location, isNull);
      expect(read(gps(lng: const [(180, 1), (0, 1), (1, 1)])).location, isNull);
      expect(
        read(
          gps(
            lat: const [(90, 1), (0, 1), (0, 1)],
            lng: const [(180, 1), (0, 1), (0, 1)],
          ),
        ).location,
        GeoPoint(90, -180),
      );
    });

    test('S03-14 AC4: exactly (0, 0) gives no location (Q66)', () {
      const zero = [(0, 1), (0, 1), (0, 1)];
      expect(read(gps(lat: zero, lng: zero)).location, isNull);
      expect(read(gps(latRef: 'S', lat: zero, lng: zero)).location, isNull);
      // Only one of them zero is a real place.
      expect(read(gps(lat: zero)).location, GeoPoint(0, -98.675413));
    });
  });

  group('S03-14 AC5: orientation', () {
    test('S03-14 AC5: 1 to 8 are read as written', () {
      for (var o = 1; o <= 8; o++) {
        expect(read(ExifValues(orientation: o)).orientation, o);
      }
    });

    test('S03-14 AC5: 0, 9 or a missing tag give 1', () {
      expect(read(const ExifValues(orientation: 0)).orientation, 1);
      expect(read(const ExifValues(orientation: 9)).orientation, 1);
      expect(read(const ExifValues(orientation: -3)).orientation, 1);
      expect(read(const ExifValues()).orientation, 1);
    });
  });

  group('S03-14 AC6: EXIF pixel dimensions', () {
    test('S03-14 AC6: two whole numbers from 1 to 100,000 give the size, e.g. 4032 × 3024', () {
      expect(
        read(const ExifValues(pixelWidth: 4032, pixelHeight: 3024)).size,
        PixelSize(4032, 3024),
      );
      expect(
        read(const ExifValues(pixelWidth: 1, pixelHeight: 100000)).size,
        PixelSize(1, 100000),
      );
    });

    test('S03-14 AC6: anything else gives none', () {
      for (final (w, h) in [
        (0, 3024),
        (4032, 0),
        (100001, 10),
        (10, 100001),
        (-1, 5),
        (null, 3024),
        (4032, null),
      ]) {
        expect(
          read(ExifValues(pixelWidth: w, pixelHeight: h)).size,
          isNull,
          reason: '$w x $h',
        );
      }
    });
  });

  group('S03-14 AC7: empty values', () {
    test('S03-14 AC7: no date, no location, orientation 1 and no size', () {
      final metadata = read(ExifValues.empty);
      expect(ExifValues.empty.isEmpty, isTrue);
      expect(metadata.takenAt, isNull);
      expect(metadata.location, isNull);
      expect(metadata.orientation, 1);
      expect(metadata.size, isNull);
    });
  });

  group('S03-14 AC8: malformed values', () {
    test('S03-14 AC8: text is trimmed of spaces and trailing NULs: "2026:03:14 15:42:07\\0" reads as AC2\'s date', () {
      final metadata = read(
        ExifValues(
          dateTimeOriginal: '2026:03:14 15:42:07\u0000',
          offsetTimeOriginal: ' -05:00\u0000\u0000',
          gpsLatitudeRef: 'N\u0000',
          gpsLatitude: fixtureLatitude,
          gpsLongitudeRef: ' W ',
          gpsLongitude: fixtureLongitude,
        ),
      );
      expect(
        metadata.takenAt,
        PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
      );
      expect(metadata.location, GeoPoint(30.751024, -98.675413));
    });

    test(
      'S03-14 AC8: each bad field is missing and the others are still read',
      () {
        final metadata = read(
          const ExifValues(
            dateTimeOriginal: 'garbage',
            offsetTimeOriginal: '\u0000\u0000',
            gpsLatitudeRef: 'N',
            gpsLatitude: [(30, 0), (45, 1), (0, 1)],
            gpsLongitudeRef: 'W',
            gpsLongitude: fixtureLongitude,
            orientation: 6,
            pixelWidth: 4032,
            pixelHeight: 3024,
          ),
        );
        expect(metadata.takenAt, isNull);
        expect(metadata.location, isNull);
        expect(metadata.orientation, 6);
        expect(metadata.size, PixelSize(4032, 3024));
      },
    );

    test('S03-14 AC8: huge numbers never throw', () {
      final metadata = read(
        const ExifValues(
          dateTimeOriginal: '9999:12:31 23:59:59',
          offsetTimeOriginal: '-14:00',
          gpsLatitudeRef: 'N',
          gpsLatitude: [(0x7FFFFFFF, 1), (0x7FFFFFFF, 1), (0x7FFFFFFF, 1)],
          gpsLongitudeRef: 'W',
          gpsLongitude: [(1, 0x7FFFFFFF), (0, 1), (0, 1)],
          orientation: 0x7FFFFFFF,
          pixelWidth: 0x7FFFFFFF,
          pixelHeight: 0x7FFFFFFF,
        ),
      );
      expect(metadata.takenAt, isNotNull);
      expect(metadata.location, isNull);
      expect(metadata.orientation, 1);
      expect(metadata.size, isNull);
    });
  });
}
