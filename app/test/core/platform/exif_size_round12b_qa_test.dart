// QA round 12b, S03-15 re-check: AC14's NativeExifReader over native_exif
// (O21), probed through its method channel as Android's ExifInterface
// answers it, and D03-150's ImageSizeReader on real files: orientations 1
// to 8, a progressive JPEG, an EXIF thumbnail inside APP1, a PNG, a HEIF
// and truncated copies.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/platform/exif_reader.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';

import '../data/photo_intake_round11a_qa_test.dart' show orientation6Jpeg;
import 'round12b_image_fixtures.dart';

/// [orientation6Jpeg] with its one EXIF Orientation value set to
/// [orientation] (1 to 8). The tag is IFD0's 0x0112, SHORT, count 1.
Uint8List withOrientation(int orientation) {
  final bytes = Uint8List.fromList(orientation6Jpeg);
  const tag = [0x01, 0x12, 0x00, 0x03, 0x00, 0x00, 0x00, 0x01, 0x00];
  for (var i = 0; i + tag.length < bytes.length; i++) {
    var match = true;
    for (var j = 0; j < tag.length; j++) {
      if (bytes[i + j] != tag[j]) {
        match = false;
        break;
      }
    }
    if (match) {
      bytes[i + tag.length] = orientation;
      return bytes;
    }
  }
  throw StateError('No Orientation tag in the fixture');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QA S03-15 AC14: NativeExifReader through the native_exif channel', () {
    const channel = MethodChannel('native_exif');
    late Map<String, Object?> tags;
    late List<String> calls;
    Object? initResult;
    Object? initError;
    Object? closeError;

    setUp(() {
      calls = [];
      tags = {};
      initResult = 3;
      initError = null;
      closeError = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'initPath':
                if (initError case final e?) throw e;
                return initResult;
              case 'getAttribute':
                return tags[(call.arguments as Map)['tag'] as String];
              case 'close':
                if (closeError case final e?) throw e;
                return null;
            }
            return null;
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    test('QA S03-15 AC14: with no plugin on the platform '
        '(MissingPluginException), every file gives empty values', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      expect(
        await const NativeExifReader().read('/photos/a.jpg'),
        ExifValues.empty,
      );
    });

    test(
      'QA S03-15 AC14: the plugin returning nothing for initPath gives '
      'empty values, and close is never asked of a reader not opened',
      () async {
        initResult = null;
        expect(
          await const NativeExifReader().read('/photos/a.jpg'),
          ExifValues.empty,
        );
        expect(calls, ['initPath']);
      },
    );

    test(
      'QA S03-15 AC14: every tag missing (a screenshot: no date, no GPS) '
      'gives empty values: no date, no location, orientation 1, no size',
      () async {
        final values = await const NativeExifReader().read('/photos/shot.png');
        expect(values, ExifValues.empty);
        final metadata = photoMetadataFromExif(values);
        expect(metadata.takenAt, isNull);
        expect(metadata.location, isNull);
        expect(metadata.orientation, 1);
        expect(metadata.size, isNull);
        expect(calls.last, 'close');
      },
    );

    test(
      'QA S03-15 AC14: a close that fails still hands over what was read',
      () async {
        tags = {'Orientation': '8', 'DateTimeOriginal': '2026:03:14 15:42:07'};
        closeError = PlatformException(code: 'NOT_FOUND');
        final values = await const NativeExifReader().read('/photos/a.jpg');
        expect(values.orientation, 8);
        expect(values.dateTimeOriginal, '2026:03:14 15:42:07');
      },
    );

    test('QA S03-15 AC14: text tags are handed over as written (padding '
        'included) and S03-14 cleans them; whole numbers come from text or '
        'int', () async {
      tags = {
        'Orientation': ' 6 ',
        'DateTimeOriginal': '2026:03:14 15:42:07\u0000',
        'OffsetTimeOriginal': '-05:00',
        'DateTimeDigitized': '2026:03:14 15:42:08',
        'OffsetTimeDigitized': '-05:00',
        'PixelXDimension': 4032,
        'PixelYDimension': '3024',
      };
      final values = await const NativeExifReader().read('/photos/a.jpg');
      expect(values.orientation, 6);
      expect(values.dateTimeOriginal, '2026:03:14 15:42:07\u0000');
      expect(values.dateTimeDigitized, '2026:03:14 15:42:08');
      expect(values.offsetTimeDigitized, '-05:00');
      expect(values.pixelWidth, 4032);
      expect(values.pixelHeight, 3024);
      final metadata = photoMetadataFromExif(values);
      expect(
        metadata.takenAt,
        PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
      );
      expect(metadata.size, PixelSize(4032, 3024));
    });

    test(
      'QA S03-15 AC14: GPS as ExifInterface gives it (unsigned degrees) '
      'with each reference gives the signed position, to 6 decimals',
      () async {
        for (final (latRef, lonRef, lat, lon) in [
          ('N', 'W', 30.751024, -98.675413),
          ('S', 'E', -33.868820, 151.209290),
          ('N', 'E', 0.000001, 0.000001),
          ('S', 'W', -89.999999, -179.999999),
        ]) {
          tags = {
            'GPSLatitudeRef': latRef,
            'GPSLatitude': lat.abs(),
            'GPSLongitudeRef': lonRef,
            'GPSLongitude': lon.abs(),
          };
          final metadata = photoMetadataFromExif(
            await const NativeExifReader().read('/photos/a.jpg'),
          );
          expect(
            metadata.location,
            GeoPoint(lat, lon),
            reason: '$latRef $lonRef',
          );
        }
      },
    );

    test('QA S03-15 AC14: ExifInterface\'s degrees (d + m/60 + s/3600 as a '
        'double) keep the same 6 decimals as S03-14 reading the rationals', () {
      // Degrees, minutes and seconds as a camera writes them (seconds over
      // 10000), read once as rationals (S03-14) and once as the double
      // ExifInterface.getLatLong gives (native_exif).
      for (final (d, m, s) in [
        (30, 45, 36864),
        (98, 40, 314868),
        (29, 59, 599999),
        (0, 0, 1),
        (89, 59, 599964),
      ]) {
        final rationals = photoMetadataFromExif(
          ExifValues(
            gpsLatitudeRef: 'N',
            gpsLatitude: [(d, 1), (m, 1), (s, 10000)],
            gpsLongitudeRef: 'W',
            gpsLongitude: [(98, 1), (40, 1), (314868, 10000)],
          ),
        ).location;
        final degrees = d + m / 60 + s / 10000 / 3600;
        final viaPlugin = photoMetadataFromExif(
          exifValuesOf({
            'GPSLatitudeRef': 'N',
            'GPSLatitude': degrees,
            'GPSLongitudeRef': 'W',
            'GPSLongitude': 98 + 40 / 60 + 31.4868 / 3600,
          }),
        ).location;
        expect(viaPlugin, rationals, reason: '$d° $m\' ${s / 10000}"');
      }
    });

    test('QA S03-15 AC14: a GPS value with no reference, an unknown '
        'reference, a negative or out-of-range degree, infinity or text '
        'that isn\'t a number gives no location, and never throws', () {
      for (final tags in <Map<String, Object?>>[
        {'GPSLatitude': 30.75, 'GPSLongitudeRef': 'W', 'GPSLongitude': 98.6},
        {
          'GPSLatitudeRef': 'X',
          'GPSLatitude': 30.75,
          'GPSLongitudeRef': 'W',
          'GPSLongitude': 98.6,
        },
        {
          'GPSLatitudeRef': 'N',
          'GPSLatitude': -30.75,
          'GPSLongitudeRef': 'W',
          'GPSLongitude': 98.6,
        },
        {
          'GPSLatitudeRef': 'N',
          'GPSLatitude': 90.5,
          'GPSLongitudeRef': 'W',
          'GPSLongitude': 98.6,
        },
        {
          'GPSLatitudeRef': 'N',
          'GPSLatitude': double.infinity,
          'GPSLongitudeRef': 'W',
          'GPSLongitude': 98.6,
        },
        {
          'GPSLatitudeRef': 'N',
          'GPSLatitude': 'thirty',
          'GPSLongitudeRef': 'W',
          'GPSLongitude': 98.6,
        },
      ]) {
        expect(
          photoMetadataFromExif(exifValuesOf(tags)).location,
          isNull,
          reason: '$tags',
        );
      }
    });

    test('QA S03-15 AC14: 0, 0 (a location the picker removed, Q66) gives '
        'no location', () async {
      tags = {
        'GPSLatitudeRef': 'N',
        'GPSLatitude': 0.0,
        'GPSLongitudeRef': 'E',
        'GPSLongitude': 0.0,
      };
      expect(
        photoMetadataFromExif(
          await const NativeExifReader().read('/photos/a.jpg'),
        ).location,
        isNull,
      );
    });

    test(
      'QA S03-15 AC14: the reader asks for exactly the 11 tags of '
      "S03-14's notes, by ExifInterface's names, on the path given",
      () async {
        final asked = <Object?>[];
        final paths = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'initPath') {
                paths.add(call.arguments);
                return 1;
              }
              if (call.method == 'getAttribute') {
                asked.add((call.arguments as Map)['tag']);
              }
              return null;
            });
        await const NativeExifReader().read('/data/photos/p/x.heic');
        expect(paths, ['/data/photos/p/x.heic']);
        expect(asked, unorderedEquals(ExifTags.all));
        expect(asked, hasLength(11));
      },
    );
  });

  group('QA S03-15 AC5 (D03-150): ImageSizeReader on real files', () {
    late Directory folder;
    setUp(() async {
      folder = await Directory.systemTemp.createTemp('qa12b_size');
    });
    tearDown(() async => folder.delete(recursive: true));

    String file(String name, List<int> bytes) {
      final path = p.join(folder.path, name);
      File(path).writeAsBytesSync(bytes);
      return path;
    }

    test('QA S03-15 AC5 (D03-150): for EXIF orientations 1 to 8, read gives '
        'the stored 40 × 30, and readUpright the size as it shows', () async {
      const reader = EngineImageSizeReader();
      final upright = <int, PixelSize?>{};
      for (var orientation = 1; orientation <= 8; orientation++) {
        final path = file('o$orientation.jpg', withOrientation(orientation));
        expect(
          await reader.read(path),
          PixelSize(40, 30),
          reason: 'orientation $orientation',
        );
        upright[orientation] = await reader.readUpright(path);
      }
      // The engine turns 5 to 8 a quarter turn; 1 to 4 keep their sides.
      expect(upright, {
        for (var o = 1; o <= 8; o++)
          o: orientationSwapsSides(o) ? PixelSize(30, 40) : PixelSize(40, 30),
      });
    });

    test('QA S03-15 AC5 (D03-150): a real progressive JPEG (SOF2) with '
        'Orientation 6 reads 40 × 30 stored and 30 × 40 upright', () async {
      final path = file('progressive.jpg', progressiveOrientation6Jpeg);
      expect(await const EngineImageSizeReader().read(path), PixelSize(40, 30));
      expect(
        await const EngineImageSizeReader().readUpright(path),
        PixelSize(30, 40),
      );
    });

    test('QA S03-15 AC5 (D03-150): the EXIF thumbnail inside APP1 (an 8 × 6 '
        'JPEG with its own frame header) is skipped: the main 40 × 30 is '
        'read', () async {
      final path = file('thumb.jpg', jpegWithThumbnailInApp1);
      expect(await const EngineImageSizeReader().read(path), PixelSize(40, 30));
      expect(
        await const EngineImageSizeReader().readUpright(path),
        PixelSize(40, 30),
      );
    });

    test(
      'QA S03-15 AC5 (D03-150): a real PNG reads its IHDR, both ways',
      () async {
        final path = file('a.png', png21x9);
        expect(
          await const EngineImageSizeReader().read(path),
          PixelSize(21, 9),
        );
        expect(
          await const EngineImageSizeReader().readUpright(path),
          PixelSize(21, 9),
        );
      },
    );

    test('QA S03-15 AC5 (D03-150): a HEIF gives null from read (EXIF\'s '
        'size is used), and the host engine can\'t read it either', () async {
      final heif = [
        0, 0, 0, 0x18, ...'ftyp'.codeUnits, ...'heic'.codeUnits, 0, 0, 0, 0, //
        ...'mif1'.codeUnits, ...'heic'.codeUnits,
        for (var i = 0; i < 500; i++) i % 251,
      ];
      final path = file('a.heic', heif);
      expect(await const EngineImageSizeReader().read(path), isNull);
      expect(await const EngineImageSizeReader().readUpright(path), isNull);
    });

    test('QA S03-15 AC5 (D03-150): every truncated copy of the JPEG gives '
        'null or 40 × 30 from read, and never throws; a missing file and '
        'a folder give null', () async {
      const reader = EngineImageSizeReader();
      final bytes = orientation6Jpeg;
      final results = <PixelSize?>{};
      for (var length = 0; length < bytes.length; length++) {
        final path = file('t$length.jpg', bytes.sublist(0, length));
        final size = await reader.read(path);
        results.add(size);
        expect(size, anyOf(isNull, PixelSize(40, 30)), reason: '$length bytes');
        if (length % 37 == 0) {
          expect(
            await reader.readUpright(path),
            anyOf(isNull, PixelSize(30, 40)),
            reason: '$length bytes upright',
          );
        }
      }
      // Both outcomes happen: before the frame header, and after it.
      expect(results, {null, PixelSize(40, 30)});
      expect(await reader.read(p.join(folder.path, 'missing.jpg')), isNull);
      expect(
        await reader.readUpright(p.join(folder.path, 'missing.jpg')),
        isNull,
      );
      expect(await reader.read(folder.path), isNull);
    });

    test('QA S03-15 AC5 (D03-150): a frame header of 0 lines (DNL) or 0 '
        'columns gives null, so the EXIF size is used', () async {
      List<int> header(int width, int height) => [
        0xFF, 0xD8, //
        0xFF, 0xC0, 0x00, 0x11, 0x08,
        height >> 8, height & 0xFF, width >> 8, width & 0xFF,
        0x03, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
      ];
      const reader = EngineImageSizeReader();
      expect(await reader.read(file('h0.jpg', header(40, 0))), isNull);
      expect(await reader.read(file('w0.jpg', header(0, 30))), isNull);
      expect(
        await reader.read(file('big.jpg', header(65535, 65535))),
        PixelSize(65535, 65535),
      );
    });

    test(
      'QA S03-15 AC5 (D03-150): fill bytes and restart markers before '
      'the frame header are walked past; a DHT (0xC4) is not a frame',
      () async {
        final bytes = [
          0xFF, 0xD8, //
          0xFF, 0xFF, 0xFF, // fill
          0xFF, 0xC4, 0x00, 0x05, 0x00, 0x00, 0x00, // DHT, not a frame
          0xFF, 0xD0, // RST0, no length
          0xFF, 0xC1, 0x00, 0x11, 0x08, 0x00, 0x1E, 0x00, 0x28, // SOF1 40 × 30
          0x03, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
        ];
        expect(
          await const EngineImageSizeReader().read(file('fill.jpg', bytes)),
          PixelSize(40, 30),
        );
      },
    );
  });
}
