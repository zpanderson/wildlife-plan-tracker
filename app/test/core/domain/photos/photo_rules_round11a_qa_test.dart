// QA round 11a, S03-14: probes of the photo rules beyond the developer's
// tests. File types from content (a JPEG named .png, HEIC, HEIF and AVIF
// brands, truncated headers), EXIF values (rational GPS, a missing
// reference, out-of-range values, offsets and offset-less dates across the
// year end), the 2,048-px copy at its edges, the limits and their
// messages, and the location fallbacks with several parts and crossing
// edges (O9, AC11, `partSquareMeters`).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/exif_values.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_screening.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';

import 'photo_fixtures.dart';

GeoPoint p(double lat, double lng) => GeoPoint(lat, lng);

/// A `ftyp` box of [size] bytes with [major], minor version 0 and
/// [compatible], padded with zeros to 32 bytes.
List<int> ftyp(String major, List<String> compatible, {int? size}) {
  final boxSize = size ?? 16 + 4 * compatible.length;
  final bytes = <int>[
    (boxSize >> 24) & 0xFF,
    (boxSize >> 16) & 0xFF,
    (boxSize >> 8) & 0xFF,
    boxSize & 0xFF,
    ...'ftyp'.codeUnits,
    ...major.codeUnits,
    0, 0, 0, 0, //
    for (final brand in compatible) ...brand.codeUnits,
  ];
  while (bytes.length < 32) {
    bytes.add(0);
  }
  return bytes;
}

final class Pick implements PhotoCandidate {
  Pick(
    this.name, {
    this.sizeBytes = 3000000,
    this.type = PhotoType.jpeg,
    String? hash,
  }) : contentHash = hash ?? name;

  @override
  final String name;
  @override
  final int sizeBytes;
  @override
  final PhotoType? type;
  @override
  final String contentHash;
}

List<ExistingPhoto> live(int count) => [
  for (var i = 0; i < count; i++)
    (contentHash: 'existing-$i', isDeleted: false),
];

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

ExifValues date(String? original, [String? offset]) =>
    ExifValues(dateTimeOriginal: original, offsetTimeOriginal: offset);

double metersBetween(GeoPoint a, GeoPoint b) =>
    a == b ? 0 : lengthMeters(LineGeometry([a, b]));

List<GeoPoint> box(double south, double north, double west, double east) => [
  p(south, west),
  p(south, east),
  p(north, east),
  p(north, west),
];

void main() {
  group('QA S03-14 AC1: file types from content', () {
    // A real JPEG's first bytes (JFIF), whatever its name.
    const jfif = [
      0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, //
      0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01,
    ];

    test('QA S03-14 AC1: a JPEG renamed .png is a JPEG, and its screening '
        'keeps the picked name while the type says JPEG', () {
      final type = sniffPhotoType(jfif);
      expect(type, PhotoType.jpeg);
      expect(type!.extension, 'jpg');
      final screening = screenPhotos(
        [Pick('IMG_0001.png', type: type)],
        existing: const [],
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.single.type, PhotoType.jpeg);
      expect(screening.message, isNull);
    });

    test('QA S03-14 AC1: a PNG renamed .heic is a PNG; a GIF renamed .jpg '
        'is refused with its name', () {
      final png = [
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
        0, 0, 0, 13, ...'IHDR'.codeUnits,
      ];
      expect(sniffPhotoType(png), PhotoType.png);
      final gif = [...'GIF89a'.codeUnits, 1, 0, 1, 0, 0, 0, 0, 0];
      expect(sniffPhotoType(gif), isNull);
      expect(
        screenPhotos(
          [Pick('IMG_0001.jpg', type: sniffPhotoType(gif))],
          existing: const [],
          target: PhotoTarget.entry,
        ).message,
        "IMG_0001.jpg wasn't added. Choose JPEG, PNG or HEIC photos.",
      );
    });

    test('QA S03-14 AC1: HEIC brands as phones write them', () {
      // iPhone: heic, compatible mif1 heic.
      expect(sniffPhotoType(ftyp('heic', ['mif1', 'heic'])), PhotoType.heic);
      // Samsung and Pixel: heic, compatible mif1 heic (or miaf, MiHE…).
      expect(
        sniffPhotoType(ftyp('heic', ['mif1', 'miaf', 'MiHE', 'MiPr'])),
        PhotoType.heic,
      );
      // A HEIF container naming HEIC only as a compatible brand.
      expect(sniffPhotoType(ftyp('mif1', ['mif1', 'heic'])), PhotoType.heic);
      // An image sequence (burst).
      expect(sniffPhotoType(ftyp('msf1', ['msf1', 'hevc'])), PhotoType.heic);
      expect(sniffPhotoType(ftyp('hevx', [])), PhotoType.heic);
    });

    test('QA S03-14 AC1: HEIF vs AVIF (Q115 (1)): mif1 alone is HEIF; '
        'avif or avis without a HEIC brand gives null; avif beside heic '
        'is HEIC', () {
      expect(sniffPhotoType(ftyp('mif1', ['mif1', 'miaf'])), PhotoType.heif);
      expect(sniffPhotoType(ftyp('msf1', ['msf1'])), PhotoType.heif);
      expect(PhotoType.heif.mimeType, 'image/heif');
      expect(PhotoType.heif.extension, 'heif');
      // AVIF as Android and libavif write it.
      expect(
        sniffPhotoType(ftyp('avif', ['avif', 'mif1', 'miaf', 'MA1B'])),
        isNull,
      );
      expect(sniffPhotoType(ftyp('mif1', ['avif', 'mif1', 'miaf'])), isNull);
      expect(sniffPhotoType(ftyp('avis', ['avis', 'msf1', 'miaf'])), isNull);
      // A HEIC brand wins over an AVIF one.
      expect(sniffPhotoType(ftyp('mif1', ['avif', 'heic'])), PhotoType.heic);
    });

    test('QA S03-14 AC1: brands are case-sensitive: "HEIC" and "MIF1" are '
        'not brands', () {
      expect(sniffPhotoType(ftyp('HEIC', ['MIF1'])), isNull);
    });

    test('QA S03-14 AC1: video and other ISO files give null', () {
      expect(sniffPhotoType(ftyp('mp42', ['isom', 'mp42'])), isNull);
      expect(sniffPhotoType(ftyp('isom', ['isom', 'avc1'])), isNull);
      expect(sniffPhotoType(ftyp('qt  ', ['qt  '])), isNull);
      expect(sniffPhotoType(ftyp('3gp4', ['3gp4', 'isom'])), isNull);
      // crx (Canon RAW) and jxl containers aren't photos the app takes.
      expect(sniffPhotoType(ftyp('crx ', ['crx ', 'isom'])), isNull);
    });

    test('QA S03-14 AC1: truncated headers', () {
      // 11 bytes of a JPEG: null; 12 bytes: JPEG.
      expect(sniffPhotoType(jfif.sublist(0, 11)), isNull);
      expect(sniffPhotoType(jfif.sublist(0, 12)), PhotoType.jpeg);
      // Just the JPEG marker.
      expect(sniffPhotoType(const [0xFF, 0xD8, 0xFF]), isNull);
      // A PNG cut inside its first 12 bytes.
      expect(
        sniffPhotoType(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
        isNull,
      );
      // A ftyp box cut after its major brand (12 bytes): read from that.
      final heic = ftyp('heic', ['mif1', 'heic']);
      expect(sniffPhotoType(heic.sublist(0, 12)), PhotoType.heic);
      // Cut inside the compatible brands: what is there is read, and a
      // part-brand is never matched.
      final late = ftyp('mif1', ['miaf', 'heic']);
      expect(sniffPhotoType(late.sublist(0, 20)), PhotoType.heif);
      expect(sniffPhotoType(late.sublist(0, 22)), PhotoType.heif);
      expect(sniffPhotoType(late.sublist(0, 24)), PhotoType.heic);
      // A box claiming more than is there reads what is there.
      expect(
        sniffPhotoType(ftyp('mif1', ['heic'], size: 4096).sublist(0, 20)),
        PhotoType.heic,
      );
      // A box size under 16 reads the major brand only.
      expect(sniffPhotoType(ftyp('mif1', ['heic'], size: 12)), PhotoType.heif);
      // Empty and all-zero input.
      expect(sniffPhotoType(const []), isNull);
      expect(sniffPhotoType(List.filled(32, 0)), isNull);
    });

    test('QA S03-14 AC1: a HEIC brand past byte 32 is not seen (AC1 reads '
        'only the first 32 bytes), so that file reads as HEIF', () {
      final bytes = ftyp('mif1', ['mif1', 'miaf', 'MiHB', 'MiHE', 'heic']);
      expect(bytes.length, 36);
      expect(sniffPhotoType(bytes), PhotoType.heif);
    });

    test('QA S03-14 AC1: a JPEG with trailing bytes past 32 and a megabyte '
        'of input read the same', () {
      expect(
        sniffPhotoType([...jfif, ...List.filled(1 << 20, 7)]),
        PhotoType.jpeg,
      );
    });
  });

  group('QA S03-14 AC2 to AC8: EXIF values', () {
    test('QA S03-14 AC4: rational GPS with large and odd denominators', () {
      // 30° 45' 3.6864" as (30000000/1000000, 2700/60, 36864/10000).
      final a = photoMetadataFromExif(
        gps(lat: const [(30000000, 1000000), (2700, 60), (36864, 10000)]),
      );
      expect(a.location!.latitude, closeTo(30.751024, 1e-6));
      // All in seconds: (0/1, 0/1, 110703.6864").
      final b = photoMetadataFromExif(
        gps(lat: const [(0, 1), (0, 1), (1107036864, 10000)]),
      );
      expect(b.location!.latitudeE6, 30751024);
      // Decimal degrees in the first part, as some phones write them.
      final c = photoMetadataFromExif(
        gps(
          lat: const [(30751024, 1000000), (0, 1), (0, 1)],
          lng: const [(98675413, 1000000), (0, 1), (0, 1)],
        ),
      );
      expect(c.location, p(30.751024, -98.675413));
    });

    test('QA S03-14 AC4: a missing or blank reference, or one that is not '
        'N, S, E or W, gives no location, whichever side', () {
      for (final values in [
        gps(latRef: null),
        gps(lngRef: null),
        gps(latRef: ''),
        gps(latRef: '\u0000'),
        gps(latRef: 'North'),
        gps(latRef: 'E'), // a longitude's reference on the latitude
        gps(lngRef: 'N'),
        gps(lat: null),
        gps(lng: null),
        gps(lat: const []),
      ]) {
        expect(
          photoMetadataFromExif(values).location,
          isNull,
          reason: '$values',
        );
      }
      // Padded and lower-case references still read.
      expect(
        photoMetadataFromExif(gps(latRef: 'n\u0000', lngRef: ' w ')).location,
        p(30.751024, -98.675413),
      );
    });

    test('QA S03-14 AC4: range edges: 90° and 180° read, a hair over '
        'does not, and negative parts or denominators never read', () {
      expect(
        photoMetadataFromExif(gps(lat: const [(90, 1), (0, 1), (0, 1)]))
            .location!
            .latitude,
        90,
      );
      expect(
        photoMetadataFromExif(gps(lng: const [(180, 1), (0, 1), (0, 1)]))
            .location!
            .longitude,
        -180,
      );
      expect(
        photoMetadataFromExif(gps(lat: const [(90, 1), (0, 1), (1, 100)]))
            .location,
        isNull,
      );
      expect(
        photoMetadataFromExif(gps(lng: const [(180, 1), (0, 1), (1, 100)]))
            .location,
        isNull,
      );
      for (final lat in const [
        [(-30, 1), (45, 1), (0, 1)],
        [(30, -1), (45, 1), (0, 1)],
        [(-30, -1), (45, 1), (0, 1)], // positive value, negative parts
        [(30, 1), (45, 0), (0, 1)],
      ]) {
        expect(
          photoMetadataFromExif(gps(lat: lat)).location,
          isNull,
          reason: '$lat',
        );
      }
    });

    test('QA S03-14 AC4: exactly (0, 0) is no location, but 0° latitude '
        'with a real longitude (and the reverse) is kept', () {
      const zero = [(0, 1), (0, 1), (0, 1)];
      expect(photoMetadataFromExif(gps(lat: zero, lng: zero)).location, isNull);
      expect(photoMetadataFromExif(gps(lat: zero)).location, p(0, -98.675413));
      expect(photoMetadataFromExif(gps(lng: zero)).location, p(30.751024, 0));
    });

    test('QA S03-14 AC4: a bad location leaves the date and orientation '
        'read (AC8)', () {
      final values = ExifValues(
        dateTimeOriginal: exifFixture.dateTimeOriginal,
        offsetTimeOriginal: exifFixture.offsetTimeOriginal,
        orientation: 6,
        gpsLatitudeRef: 'N',
        gpsLatitude: const [(30, 0), (45, 1), (0, 1)],
        gpsLongitudeRef: 'W',
        gpsLongitude: fixtureLongitude,
      );
      final metadata = photoMetadataFromExif(values);
      expect(metadata.location, isNull);
      expect(metadata.orientation, 6);
      expect(metadata.takenAt!.value, DateTime.utc(2026, 3, 14, 20, 42, 7));
    });

    test('QA S03-14 AC3: an offset-less date stays a wall-clock value, '
        'including on Dec 31 and Feb 29', () {
      final newYear = photoMetadataFromExif(date('2026:12:31 23:59:59'))
          .takenAt!;
      expect(newYear.isInstant, isFalse);
      expect(newYear.value, DateTime.utc(2026, 12, 31, 23, 59, 59));
      expect(
        photoMetadataFromExif(date('2028:02:29 00:00:00')).takenAt!.value,
        DateTime.utc(2028, 2, 29),
      );
      expect(
        photoMetadataFromExif(date('2027:02:29 00:00:00')).takenAt,
        isNull,
      );
    });

    test('QA S03-14 AC3: an offset moves the instant across the year end', () {
      final east = photoMetadataFromExif(date('2027:01:01 01:00:00', '+05:00'))
          .takenAt!;
      expect(east.isInstant, isTrue);
      expect(east.value, DateTime.utc(2026, 12, 31, 20));
      final west = photoMetadataFromExif(date('2026:12:31 22:30:00', '-06:00'))
          .takenAt!;
      expect(west.value, DateTime.utc(2027, 1, 1, 4, 30));
    });

    test('QA S03-14 AC3: offsets: half hours and the range ends read; '
        'malformed and out-of-range ones leave the wall-clock time', () {
      PhotoTakenAt at(String offset) =>
          photoMetadataFromExif(date('2026:03:14 15:42:07', offset)).takenAt!;
      expect(at('+05:30').value, DateTime.utc(2026, 3, 14, 10, 12, 7));
      expect(at('-09:30').value, DateTime.utc(2026, 3, 15, 1, 12, 7));
      expect(at('+14:00').isInstant, isTrue);
      expect(at('-12:00').isInstant, isTrue);
      expect(at('-05:00\u0000').value, DateTime.utc(2026, 3, 14, 20, 42, 7));
      for (final bad in [
        '05:00',
        '-5',
        '-5:00',
        '+15:00',
        '+05:60',
        '+0500',
        'Z',
        ' ',
        '−05:00', // a Unicode minus sign
        '-05:00:00',
      ]) {
        final taken = at(bad);
        expect(taken.isInstant, isFalse, reason: bad);
        expect(taken.value, DateTime.utc(2026, 3, 14, 15, 42, 7), reason: bad);
      }
    });

    test("QA S03-14 AC3: OffsetTimeOriginal isn't applied to "
        'DateTimeDigitized', () {
      final taken = photoMetadataFromExif(
        const ExifValues(
          offsetTimeOriginal: '-05:00',
          dateTimeDigitized: '2026:03:14 15:42:07',
        ),
      ).takenAt!;
      expect(taken.isInstant, isFalse);
      expect(taken.value, DateTime.utc(2026, 3, 14, 15, 42, 7));
    });

    test('QA S03-14 AC3: dates that look close but are not EXIF give none', () {
      for (final bad in [
        '2026:03:14',
        '2026:03:14 15:42',
        '2026:3:14 15:42:07',
        '2026:03:14T15:42:07',
        '2026:03:14 15:42:07.123',
        '2026:03:14 15:42:60',
        '2026:03:14 24:00:00',
        '2026:13:01 00:00:00',
        '2026:00:10 00:00:00',
        '2026:04:31 10:00:00',
        '0000:01:01 00:00:00',
        '２０２６:03:14 15:42:07', // full-width digits
      ]) {
        expect(photoMetadataFromExif(date(bad)).takenAt, isNull, reason: bad);
      }
    });

    test('QA S03-14 AC6: EXIF size edges', () {
      PixelSize? size(int? w, int? h) =>
          photoMetadataFromExif(ExifValues(pixelWidth: w, pixelHeight: h)).size;
      expect(size(1, 1), PixelSize(1, 1));
      expect(size(100000, 100000), PixelSize(100000, 100000));
      expect(size(100001, 10), isNull);
      expect(size(0, 10), isNull);
      expect(size(-4032, 3024), isNull);
      expect(size(4032, null), isNull);
    });
  });

  group('QA S03-14 AC10: the 2,048-px copy at its edges', () {
    final cases = <(int, int, int, (int, int))>[
      (2049, 1, 1, (2048, 1)),
      (2049, 2049, 1, (2048, 2048)),
      (2049, 2048, 6, (2047, 2048)),
      (4096, 3, 1, (2048, 2)), // 1.5 rounds up
      (3, 4096, 1, (2, 2048)),
      (4096, 1, 1, (2048, 1)), // 0.5 rounds up to 1
      (100000, 100000, 8, (2048, 2048)),
      (100000, 1, 6, (1, 2048)),
      (1, 1, 6, (1, 1)),
      (2048, 2048, 7, (2048, 2048)),
      (4032, 3024, 2, (2048, 1536)), // mirrored, not turned
      (4032, 3024, 4, (2048, 1536)),
      (4032, 3024, 5, (1536, 2048)),
      (4032, 3024, 7, (1536, 2048)),
      // A 48 MP and a 200 MP sensor.
      (8000, 6000, 6, (1536, 2048)),
      (16320, 12240, 1, (2048, 1536)),
    ];
    for (final (w, h, o, (cw, ch)) in cases) {
      test('QA S03-14 AC10: $w × $h, orientation $o gives $cw × $ch', () {
        final copy = displayCopySize(w, h, o);
        expect((copy.width, copy.height), (cw, ch));
        expect(
          copy.width > copy.height ? copy.width : copy.height,
          lessThanOrEqualTo(displayCopyLongEdge),
        );
      });
    }

    test('QA S03-14 AC10: zero and negative sizes throw an ArgumentError', () {
      for (final (w, h) in const [(0, 10), (10, 0), (-1, 10), (10, -1)]) {
        expect(() => displayCopySize(w, h, 1), throwsArgumentError);
      }
    });
  });

  group('QA S03-14 AC9: limits and their messages', () {
    test('QA S03-14 AC9: exactly at the limit: 19 on the entry and 1 good '
        'pick is accepted; 20 on it and 1 pick is "so 1 wasn\'t added"', () {
      expect(
        screenPhotos(
          [Pick('a')],
          existing: live(19),
          target: PhotoTarget.entry,
        ).accepted,
        hasLength(1),
      );
      final full = screenPhotos(
        [Pick('a')],
        existing: live(20),
        target: PhotoTarget.entry,
      );
      expect(full.accepted, isEmpty);
      expect(
        full.message,
        "An entry can have up to 20 photos, so 1 wasn't added.",
      );
    });

    test('QA S03-14 AC9: a target already over the limit (from another '
        'phone) accepts none and never counts a negative room', () {
      final screening = screenPhotos(
        [Pick('a'), Pick('b')],
        existing: live(23),
        target: PhotoTarget.feature,
      );
      expect(screening.accepted, isEmpty);
      expect(
        screening.message,
        "A map feature can have up to 20 photos, so 2 weren't added.",
      );
    });

    test('QA S03-14 AC9: zero bytes, a type of null and a size of exactly '
        '50 MB', () {
      final screening = screenPhotos(
        [
          Pick('empty.jpg', sizeBytes: 0, type: null),
          Pick('big.jpg', sizeBytes: maxPhotoBytes),
        ],
        existing: const [],
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.map((c) => c.name), ['big.jpg']);
      expect(
        screening.message,
        "empty.jpg wasn't added. Choose JPEG, PNG or HEIC photos.",
      );
    });

    test(
      'QA S03-14 AC9: a long or odd name is used as given in the message',
      () {
        final name = '${'Ä' * 120}🦌.gif';
        expect(
          screenPhotos(
            [Pick(name, type: null)],
            existing: const [],
            target: PhotoTarget.entry,
          ).message,
          "$name wasn't added. Choose JPEG, PNG or HEIC photos.",
        );
      },
    );

    test('QA S03-14 AC9: the 20 is counted from the live photos only, and '
        'deleted repeats are added again', () {
      final screening = screenPhotos(
        [Pick('x', hash: 'gone'), Pick('y')],
        existing: [
          ...live(18),
          (contentHash: 'gone', isDeleted: true),
          (contentHash: 'old', isDeleted: true),
        ],
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.map((c) => c.name), ['x', 'y']);
      expect(screening.message, isNull);
    });

    test('QA S03-14 AC9 (Q115 (2)): several of one reason plus the limit', () {
      final screening = screenPhotos(
        [
          Pick('a.gif', type: null),
          Pick('b.gif', type: null),
          Pick('c'),
          Pick('d'),
        ],
        existing: live(19),
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.map((c) => c.name), ['c']);
      expect(
        screening.message,
        "2 photos weren't added. Choose JPEG, PNG or HEIC photos. An entry "
        "can have up to 20 photos, so 1 wasn't added.",
      );
    });

    test('QA S03-14 AC9: the accepted ones are the first that pass, in '
        'the order picked, even when a skipped one comes first', () {
      final screening = screenPhotos(
        [
          Pick('dup', hash: 'existing-0'),
          Pick('one'),
          Pick('big', sizeBytes: maxPhotoBytes + 1),
          Pick('two'),
          Pick('three'),
        ],
        existing: live(18),
        target: PhotoTarget.entry,
      );
      expect(screening.accepted.map((c) => c.name), ['one', 'two']);
      expect(screening.skipped.map((s) => (s.$1.name, s.$2)), [
        ('dup', PhotoSkipReason.repeat),
        ('big', PhotoSkipReason.tooLarge),
        ('three', PhotoSkipReason.overLimit),
      ]);
      expect(
        screening.message,
        "2 photos weren't added. Check that each is a JPEG, PNG or HEIC "
        "photo of up to 50 MB that isn't already on this entry. An entry can "
        "have up to 20 photos, so 1 wasn't added.",
      );
    });
  });

  group('QA S03-14 AC11: the location fallbacks', () {
    final big = AreaPart(box(30.00, 30.01, -98.00, -97.99));
    final small = AreaPart(box(30.00, 30.002, -97.98, -97.978));

    test('QA S03-14 AC11: the largest part wins whichever order the parts '
        'come in', () {
      final location = featureLocation(AreaGeometry([small, big]))!;
      expect(metersBetween(location, p(30.005, -97.995)), lessThan(1));
    });

    test('QA S03-14 AC11: a hole is taken off a part before comparing: a '
        'big part that is mostly hole loses to a smaller solid one', () {
      final ring = AreaPart(
        box(30.00, 30.01, -98.00, -97.99),
        holes: [box(30.0005, 30.0095, -97.9995, -97.9905)],
      );
      final solid = AreaPart(box(30.02, 30.025, -98.00, -97.995));
      expect(partSquareMeters(ring), lessThan(partSquareMeters(solid)));
      final location = featureLocation(AreaGeometry([ring, solid]))!;
      expect(metersBetween(location, p(30.0225, -97.9975)), lessThan(1));
    });

    test('QA S03-14 AC11: a centroid in a hole falls back to the part\'s '
        'first point', () {
      final donut = AreaPart(
        box(30.00, 30.01, -98.00, -97.99),
        holes: [box(30.004, 30.006, -97.996, -97.994)],
      );
      expect(featureLocation(AreaGeometry([donut])), p(30.00, -98.00));
    });

    test('QA S03-14 AC11 (Q115 (3)): a U-shaped largest part gives its own '
        'first point, not the first part\'s', () {
      final u = AreaPart([
        p(30.000, -98.000),
        p(30.000, -97.990),
        p(30.010, -97.990),
        p(30.010, -97.993),
        p(30.003, -97.993),
        p(30.003, -97.997),
        p(30.010, -97.997),
        p(30.010, -98.000),
      ]);
      final tiny = AreaPart(box(30.10, 30.101, -98.10, -98.099));
      expect(featureLocation(AreaGeometry([tiny, u])), p(30.000, -98.000));
    });

    test('QA S03-14 AC11: partSquareMeters with crossing edges never throws '
        'and is finite; a stored bow-tie beside a valid part gives a '
        'location inside one of them', () {
      final bowTie = AreaPart([
        p(30.00, -98.00),
        p(30.01, -97.99),
        p(30.00, -97.99),
        p(30.01, -98.00),
      ]);
      final lopsided = AreaPart([
        p(30.00, -98.00),
        p(30.02, -97.99),
        p(30.00, -97.99),
        p(30.01, -98.00),
      ]);
      final spiky = AreaPart([
        p(30.00, -98.00),
        p(30.01, -98.00),
        p(30.00, -97.99),
        p(30.01, -97.99),
        p(30.005, -98.01),
      ]);
      for (final part in [bowTie, lopsided, spiky]) {
        final size = partSquareMeters(part);
        expect(size.isFinite, isTrue);
        expect(size, greaterThanOrEqualTo(0));
        expect(() => featureLocation(AreaGeometry([part])), returnsNormally);
        expect(featureLocation(AreaGeometry([part])), isNotNull);
      }
      // Updated on 2026-12-04 by S04-28 AC3 (observation 194): this test
      // recorded a symmetric bow-tie measuring about zero, its lobes
      // canceling, so the much smaller valid part was chosen. Its lobes'
      // absolute areas are now summed (half the 0.01° square, about
      // 534,760 m²), so the bow-tie is the largest part.
      expect(partSquareMeters(bowTie), closeTo(534760, 100));
      final location = featureLocation(AreaGeometry([bowTie, small]))!;
      expect(containsPoint(AreaGeometry([small]), location), isFalse);
    });

    test('QA S03-14 AC11: the full order: own position, then the feature, '
        'then on site, then none', () {
      final feederShape = PointGeometry(p(30.5, -98.5));
      final onSite = (
        position: p(30.2, -98.2),
        status: LoggedSiteStatus.onSite,
      );
      final own = PhotoPosition(
        p(30.1, -98.1),
        PhotoValueSource.device,
        accuracyMeters: 8,
      );
      expect(
        photoLocation(
          own,
          feature: (name: 'Feeder 4', geometry: feederShape),
          loggedPosition: onSite,
        ).label,
        "30.10000, -98.10000 · From the phone's GPS, accurate to about 26 ft",
      );
      expect(
        photoLocation(
          null,
          feature: (name: 'Feeder 4', geometry: feederShape),
          loggedPosition: onSite,
        ).label,
        '30.50000, -98.50000 · From Feeder 4, since the photo has no location',
      );
      expect(
        photoLocation(
          null,
          feature: (name: 'Imported', geometry: null),
          loggedPosition: onSite,
        ).kind,
        PhotoLocationKind.loggedOnSite,
      );
      for (final status in LoggedSiteStatus.values) {
        if (status == LoggedSiteStatus.onSite) continue;
        expect(
          photoLocation(
            null,
            loggedPosition: (position: p(30.2, -98.2), status: status),
          ).label,
          'No location',
          reason: status.name,
        );
      }
      // A device position with no accuracy has no accuracy text.
      expect(
        photoLocation(PhotoPosition(p(30.1, -98.1), PhotoValueSource.device))
            .source,
        "From the phone's GPS",
      );
    });

    test('QA S03-14 AC11: a long feature name is used as given', () {
      final name = 'North pasture feeder by the old windmill ' * 3;
      expect(
        photoLocation(
          null,
          feature: (name: name, geometry: PointGeometry(p(30.5, -98.5))),
        ).source,
        'From $name, since the photo has no location',
      );
    });
  });

  group('QA S03-14 AC12: labels', () {
    test('QA S03-14 AC12: counts of 0, 1, 2 and 1,000', () {
      expect(photoCountLabel(0), '0 photos');
      expect(photoCountLabel(1), '1 photo');
      expect(photoCountLabel(2), '2 photos');
      expect(photoCountLabel(1000), '1,000 photos');
    });

    test('QA S03-14 AC12: midnight and noon', () {
      expect(
        takenLabel(DateTime(2026, 12, 31, 0, 5)),
        'Taken Dec 31, 2026 at 12:05 AM',
      );
      expect(
        takenLabel(DateTime(2027, 1, 1, 12)),
        'Taken Jan 1, 2027 at 12:00 PM',
      );
    });

    test('QA S03-14 AC12: a caption of 200 emoji or combining characters '
        'is accepted; 201 is not; spaces around it are not counted', () {
      expect(validateCaption('🦌' * 200), isNull);
      expect(validateCaption('🦌' * 201), 'Use 200 characters or fewer');
      expect(validateCaption('e\u0301' * 200), isNull); // e + U+0301
      expect(validateCaption('e\u0301' * 201), isNotNull);
      expect(validateCaption('  ${'a' * 200}  '), isNull);
      expect(cleanCaption('  Feeder  '), 'Feeder');
      expect(cleanCaption('\n\t '), isNull);
      expect(cleanCaption(null), isNull);
      expect(PhotoOrigin.fromName('scanner'), isNull);
    });
  });
}
