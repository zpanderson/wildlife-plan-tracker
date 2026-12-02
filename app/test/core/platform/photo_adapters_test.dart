// S03-15's other adapters: DisplayCopyMaker over flutter_image_compress
// (AC5, AC6), ImageSizeReader on dart:ui (AC5) and the EXIF reader seam
// (AC14, which waits for the owner's EXIF package, Q112).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/exif_reader.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';

/// Records each compressAndGetFile call; writes [bytes] bytes, returns
/// null when [returnsNull], or throws [error].
class FakeCompress extends UnsupportedFlutterImageCompress {
  final calls = <Map<String, Object?>>[];
  var bytes = 1234;
  var returnsNull = false;
  var writesPartial = false;
  Object? error;

  @override
  Future<XFile?> compressAndGetFile(
    String path,
    String targetPath, {
    int minWidth = 1920,
    int minHeight = 1080,
    int inSampleSize = 1,
    int quality = 95,
    int rotate = 0,
    bool autoCorrectionAngle = true,
    CompressFormat format = CompressFormat.jpeg,
    bool keepExif = false,
    int numberOfRetries = 5,
  }) async {
    calls.add({
      'path': path,
      'targetPath': targetPath,
      'minWidth': minWidth,
      'minHeight': minHeight,
      'quality': quality,
      'rotate': rotate,
      'autoCorrectionAngle': autoCorrectionAngle,
      'format': format,
      'keepExif': keepExif,
    });
    if (writesPartial) File(targetPath).writeAsBytesSync([1, 2]);
    if (error case final e?) throw e;
    if (returnsNull) return null;
    File(targetPath).writeAsBytesSync(Uint8List(bytes));
    return XFile(targetPath);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('photo_adapters_test');
  });
  tearDown(() => folder.delete(recursive: true));

  group('S03-15 AC5: CompressDisplayCopyMaker', () {
    late FlutterImageCompressPlatform original;
    late FakeCompress compress;

    setUp(() {
      original = FlutterImageCompressPlatform.instance;
      compress = FakeCompress();
      FlutterImageCompressPlatform.instance = compress;
    });
    tearDown(() => FlutterImageCompressPlatform.instance = original);

    String source() {
      final path = p.join(folder.path, 'original.jpg');
      File(path).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0]);
      return path;
    }

    String target() => p.join(folder.path, 'photos', 'display', 'copy.jpg');

    test('S03-15 AC5: asks for a JPEG of the exact upright size at quality 85, with the EXIF orientation applied and no EXIF kept', () async {
      final size = await const CompressDisplayCopyMaker().make(
        sourcePath: source(),
        targetPath: target(),
        size: PixelSize(1536, 2048),
      );
      final call = compress.calls.single;
      expect(call['minWidth'], 1536);
      expect(call['minHeight'], 2048);
      expect(call['quality'], 85);
      expect(call['rotate'], 0);
      expect(call['format'], CompressFormat.jpeg);
      expect(call['autoCorrectionAngle'], isTrue);
      expect(call['keepExif'], isFalse);
      expect(call['targetPath'], target());
      expect(size, 1234);
      expect(File(target()).lengthSync(), 1234);
    });

    test('S03-15 AC6: the maker failing (null, or an error) gives null and leaves no file', () async {
      compress.returnsNull = true;
      compress.writesPartial = true;
      expect(
        await const CompressDisplayCopyMaker().make(
          sourcePath: source(),
          targetPath: target(),
          size: PixelSize(10, 10),
        ),
        isNull,
      );
      expect(File(target()).existsSync(), isFalse);
      compress
        ..returnsNull = false
        ..error = Exception('HEIC not decodable');
      expect(
        await const CompressDisplayCopyMaker().make(
          sourcePath: source(),
          targetPath: target(),
          size: PixelSize(10, 10),
        ),
        isNull,
      );
      expect(File(target()).existsSync(), isFalse);
    });

    test('S03-15 AC6: an empty result counts as failed', () async {
      compress.bytes = 0;
      expect(
        await const CompressDisplayCopyMaker().make(
          sourcePath: source(),
          targetPath: target(),
          size: PixelSize(10, 10),
        ),
        isNull,
      );
      expect(File(target()).existsSync(), isFalse);
    });
  });

  group('S03-15 AC5: EngineImageSizeReader', () {
    test('S03-15 AC5: reads the width and height from a PNG header', () async {
      final png = await _png(37, 19);
      final path = p.join(folder.path, 'a.png');
      File(path).writeAsBytesSync(png);
      expect(await const EngineImageSizeReader().read(path), PixelSize(37, 19));
    });

    test(
      "S03-15 AC5: gives null for a file it can't read, and never throws",
      () async {
        final junk = p.join(folder.path, 'junk.heic');
        File(junk).writeAsBytesSync(List.generate(64, (i) => i));
        expect(await const EngineImageSizeReader().read(junk), isNull);
        expect(
          await const EngineImageSizeReader().read(
            p.join(folder.path, 'missing.jpg'),
          ),
          isNull,
        );
        expect(await const EngineImageSizeReader().readUpright(junk), isNull);
      },
    );

    /// A JPEG's header: SOI, an APP1 segment of [app1] bytes, a DQT, then a
    /// baseline frame header of [width] × [height]. No pixels: the header
    /// is all [EngineImageSizeReader.read] looks at.
    List<int> jpegHeader(int width, int height, {int app1 = 200}) => [
      0xFF, 0xD8, //
      0xFF, 0xE1, (app1 + 2) >> 8, (app1 + 2) & 0xFF,
      for (var i = 0; i < app1; i++) i % 256,
      0xFF, 0xDB, 0x00, 0x04, 0x00, 0x00,
      0xFF, 0xC0, 0x00, 0x11, 0x08,
      height >> 8, height & 0xFF, width >> 8, width & 0xFF,
      0x03, 1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1,
    ];

    test('D03-150: a JPEG gives the size in its frame header, as stored, '
        'whatever its EXIF orientation', () async {
      final path = p.join(folder.path, 'turned.jpg');
      File(path).writeAsBytesSync(jpegHeader(4032, 3024, app1: 30000));
      expect(
        await const EngineImageSizeReader().read(path),
        PixelSize(4032, 3024),
      );
    });

    test('D03-150: progressive frames are read too; a header with no frame '
        'gives null', () async {
      final progressive = jpegHeader(640, 480)
        ..replaceRange(
          jpegHeader(640, 480).length - 19,
          jpegHeader(640, 480).length - 17,
          [0xFF, 0xC2],
        );
      final path = p.join(folder.path, 'p.jpg');
      File(path).writeAsBytesSync(progressive);
      expect(
        await const EngineImageSizeReader().read(path),
        PixelSize(640, 480),
      );
      final none = p.join(folder.path, 'none.jpg');
      File(none).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xDA, 0x00, 0x02]);
      expect(await const EngineImageSizeReader().read(none), isNull);
    });

    test('D03-150: readUpright is the engine\'s size', () async {
      final path = p.join(folder.path, 'b.png');
      File(path).writeAsBytesSync(await _png(21, 9));
      expect(
        await const EngineImageSizeReader().readUpright(path),
        PixelSize(21, 9),
      );
    });
  });

  group('S03-15 AC14: NativeExifReader over native_exif (O21)', () {
    const channel = MethodChannel('native_exif');
    late Map<String, Object?> tags;
    late List<String> calls;
    Object? initError;

    setUp(() {
      calls = [];
      initError = null;
      tags = {};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'initPath':
                if (initError case final e?) throw e;
                return 7;
              case 'getAttribute':
                final tag = (call.arguments as Map)['tag'] as String;
                final value = tags[tag];
                if (value is PlatformException) throw value;
                return value;
              case 'close':
                return null;
            }
            return null;
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    /// S03-14's fixture as Android's ExifInterface hands it to the plugin:
    /// text tags as written, GPS as unsigned decimal degrees.
    Map<String, Object?> fixtureTags() => {
      'Orientation': '6',
      'DateTimeOriginal': '2026:03:14 15:42:07',
      'OffsetTimeOriginal': '-05:00',
      'GPSLatitudeRef': 'N',
      'GPSLatitude': 30 + 45 / 60 + 3.6864 / 3600,
      'GPSLongitudeRef': 'W',
      'GPSLongitude': 98 + 40 / 60 + 31.4868 / 3600,
      'PixelXDimension': '4032',
      'PixelYDimension': '3024',
    };

    test(
      "S03-15 AC14: S03-14's fixture tags give S03-14 AC2's result",
      () async {
        tags = fixtureTags();
        final values = await const NativeExifReader().read('/photos/a.jpg');
        final metadata = photoMetadataFromExif(values);
        expect(
          metadata.takenAt,
          PhotoTakenAt.instant(DateTime.utc(2026, 3, 14, 20, 42, 7)),
        );
        expect(metadata.location, GeoPoint(30.751024, -98.675413));
        expect(metadata.orientation, 6);
        expect(metadata.size, PixelSize(4032, 3024));
        expect(values.dateTimeOriginal, '2026:03:14 15:42:07');
        expect(values.offsetTimeOriginal, '-05:00');
        expect(values.gpsLatitudeRef, 'N');
        expect(values.gpsLongitudeRef, 'W');
      },
    );

    test('S03-15 AC14: it reads every tag S03-14 lists by name, and closes the reader', () async {
      tags = fixtureTags();
      await const NativeExifReader().read('/photos/a.jpg');
      expect(calls.first, 'initPath');
      expect(calls.where((c) => c == 'getAttribute'), hasLength(11));
      expect(calls.last, 'close');
      expect(ExifTags.all, [
        'Orientation',
        'DateTimeOriginal',
        'OffsetTimeOriginal',
        'DateTimeDigitized',
        'OffsetTimeDigitized',
        'PixelXDimension',
        'PixelYDimension',
        'GPSLatitudeRef',
        'GPSLatitude',
        'GPSLongitudeRef',
        'GPSLongitude',
      ]);
    });

    test('S03-15 AC14: a photo with neither date nor GPS gives no date and no location', () async {
      tags = {'Orientation': '1'};
      final metadata = photoMetadataFromExif(
        await const NativeExifReader().read('/photos/a.jpg'),
      );
      expect(metadata.takenAt, isNull);
      expect(metadata.location, isNull);
      expect(metadata.orientation, 1);
    });

    test("S03-15 AC14: a file the plugin can't open (PNG without EXIF, random bytes, truncated, missing) gives empty values without throwing", () async {
      initError = PlatformException(code: 'error', message: 'Not a JPEG');
      expect(
        await const NativeExifReader().read('/photos/missing.jpg'),
        ExifValues.empty,
      );
    });

    test('S03-15 AC14: a tag that fails or has an unexpected type is missing, and the others are read', () async {
      tags = fixtureTags()
        ..['GPSLatitude'] = PlatformException(code: 'error')
        ..['Orientation'] = true;
      final values = await const NativeExifReader().read('/photos/a.jpg');
      expect(values.gpsLatitude, isNull);
      expect(values.orientation, isNull);
      expect(values.dateTimeOriginal, '2026:03:14 15:42:07');
    });

    test(
      'S03-15 AC14: degrees map to rationals that keep 6 decimal places',
      () {
        final values = exifValuesOf({
          'GPSLatitudeRef': 'S',
          'GPSLatitude': 30.7510244,
          'GPSLongitudeRef': 'E',
          'GPSLongitude': '98.675413',
        });
        expect(
          photoMetadataFromExif(values).location,
          GeoPoint(-30.751024, 98.675413),
        );
        expect(exifValuesOf({'GPSLatitude': double.nan}).gpsLatitude, isNull);
      },
    );

    test('S03-15 AC14: the app reads EXIF through native_exif', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(exifReaderProvider), isA<NativeExifReader>());
    });

    test(
      'S03-15: NoExifReader stays for platforms without the plugin',
      () async {
        expect(await const NoExifReader().read('/x.jpg'), ExifValues.empty);
      },
    );
  });
}

/// A [width] × [height] PNG made by the engine.
Future<Uint8List> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF336699),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}
