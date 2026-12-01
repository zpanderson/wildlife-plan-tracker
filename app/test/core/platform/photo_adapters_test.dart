// S03-15's other adapters: DisplayCopyMaker over flutter_image_compress
// (AC5, AC6), ImageSizeReader on dart:ui (AC5) and the EXIF reader seam
// (AC14, which waits for the owner's EXIF package, Q112).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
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
      },
    );
  });

  group(
    'S03-15 AC14: ExifReader (the exif package waits for the owner, Q112)',
    () {
      test('S03-15 AC14: until an EXIF package is chosen, every file gives empty values, without throwing', () async {
        final path = p.join(folder.path, 'a.jpg');
        File(path).writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE1]);
        const reader = NoExifReader();
        expect(await reader.read(path), ExifValues.empty);
        expect(
          await reader.read(p.join(folder.path, 'missing.jpg')),
          ExifValues.empty,
        );
      });

      test(
        'S03-15 AC14 (blocked): the real exif adapter',
        () {},
        skip: 'Q112: the exif package failed the maintenance check; waits for the owner',
      );
    },
  );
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
