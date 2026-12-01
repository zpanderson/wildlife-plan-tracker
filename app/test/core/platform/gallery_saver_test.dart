// S03-15 AC15 to AC17: GallerySaver over gal, with a fake GalPlatform.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:gal/gal.dart';
import 'package:gal/gal_platform_interface.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';

/// Records what gal was asked to save: the name, album and bytes of each
/// file. Throws [error] when set.
final class FakeGalPlatform extends GalPlatform {
  FakeGalPlatform();

  final puts = <({String name, String? album, Uint8List bytes, String path})>[];
  Object? error;

  @override
  Future<void> putImage(String path, {String? album}) async {
    if (error case final e?) throw e;
    puts.add((
      name: p.basename(path),
      album: album,
      bytes: File(path).readAsBytesSync(),
      path: path,
    ));
  }
}

GalException galError(GalExceptionType type) => GalException(
  type: type,
  platformException: PlatformException(code: type.code),
  stackTrace: StackTrace.empty,
);

void main() {
  late GalPlatform original;
  late FakeGalPlatform gal;
  late Directory temp;
  late Directory store;
  late GalGallerySaver saver;
  late File photo;
  final bytes = Uint8List.fromList([
    0xFF,
    0xD8,
    0xFF,
    for (var i = 0; i < 500; i++) i % 256,
  ]);

  setUp(() async {
    original = GalPlatform.instance;
    gal = FakeGalPlatform();
    GalPlatform.instance = gal;
    temp = await Directory.systemTemp.createTemp('gallery_saver_tmp');
    store = await Directory.systemTemp.createTemp('gallery_saver_store');
    photo = File(p.join(store.path, '0b6f3c1e-2a4d-4e5f-8a7b-9c0d1e2f3a4b.jpg'))
      ..writeAsBytesSync(bytes);
    saver = GalGallerySaver(temporaryFolder: () async => temp);
  });
  tearDown(() async {
    GalPlatform.instance = original;
    await temp.delete(recursive: true);
    await store.delete(recursive: true);
  });

  group('S03-15 AC15: GalGallerySaver', () {
    test('S03-15 AC15: saves a copy of the stored original, byte for byte, to the album "Wildlife Plan Tracker", under the name given', () async {
      final result = await saver.save(photo.path, 'WPT_20260314_154207.jpg');
      expect(result, GallerySaveResult.saved);
      final put = gal.puts.single;
      expect(put.album, 'Wildlife Plan Tracker');
      expect(put.name, 'WPT_20260314_154207.jpg');
      expect(put.bytes, bytes);
    });

    test('S03-15 AC15: the temporary copy is removed, and the stored original stays', () async {
      await saver.save(photo.path, 'WPT_20260314_154207.jpg');
      expect(temp.listSync(), isEmpty);
      expect(photo.readAsBytesSync(), bytes);
    });

    test('S03-15 AC15: a name that is a path is refused, never written outside the temporary folder', () async {
      for (final name in ['../x.jpg', 'a/b.jpg', '.hidden.jpg']) {
        expect(
          await saver.save(photo.path, name),
          GallerySaveResult.failed,
          reason: name,
        );
      }
      expect(gal.puts, isEmpty);
    });
  });

  group('S03-15 AC16: refused or failed', () {
    test("S03-15 AC16: gal's permissionDenied is refused", () async {
      gal.error = galError(GalExceptionType.permissionDenied);
      expect(
        await saver.save(photo.path, 'WPT_1.jpg'),
        GallerySaveResult.refused,
      );
      expect(temp.listSync(), isEmpty);
    });

    test("S03-15 AC16: gal's notEnoughSpace, notSupportedFormat and unexpected are failed", () async {
      for (final type in [
        GalExceptionType.notEnoughSpace,
        GalExceptionType.notSupportedFormat,
        GalExceptionType.unexpected,
      ]) {
        gal.error = galError(type);
        expect(
          await saver.save(photo.path, 'WPT_1.jpg'),
          GallerySaveResult.failed,
          reason: '$type',
        );
      }
    });

    test(
      'S03-15 AC16: any other error, or a missing original, is failed',
      () async {
        gal.error = StateError('broken');
        expect(
          await saver.save(photo.path, 'WPT_1.jpg'),
          GallerySaveResult.failed,
        );
        gal.error = null;
        expect(
          await saver.save(p.join(store.path, 'missing.jpg'), 'WPT_1.jpg'),
          GallerySaveResult.failed,
        );
        expect(gal.puts, isEmpty);
      },
    );
  });

  group('S03-15 AC17: gallery copies are never touched again', () {
    test('S03-15 AC17: GallerySaver has no delete', () {
      final source = File('lib/core/platform/gallery_saver.dart')
          .readAsStringSync();
      final interface = RegExp(
        r'abstract interface class GallerySaver \{(.*?)\n\}',
        dotAll: true,
      ).firstMatch(source)!.group(1)!;
      expect(interface, contains('Future<GallerySaveResult> save('));
      expect(interface, isNot(contains('delete')));
      expect(
        RegExp(r'Future<[^>]*>\s+\w+\(').allMatches(interface),
        hasLength(1),
      );
    });

    test('S03-15 AC17: nothing in lib/ asks gal for anything but putImage, and nothing deletes a gallery copy', () {
      final uses = <String>{};
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final text = file.readAsStringSync();
        for (final match in RegExp(r'Gal\.(\w+)').allMatches(text)) {
          uses.add('${file.path}: ${match.group(1)}');
        }
        if (text.contains('package:gal/')) {
          expect(file.path, 'lib/core/platform/gallery_saver.dart');
        }
      }
      expect(uses, {'lib/core/platform/gallery_saver.dart: putImage'});
    });

    test(
      "S03-15 AC17: the delete dialogs' texts say the gallery copy stays",
      () {
        expect(
          galleryCopiesStayText(1),
          "The copy in the phone's gallery stays.",
        );
        expect(galleryCopiesStayText(3), "Copies in the phone's gallery stay.");
      },
    );
  });
}
