// S03-15 AC2: PhotoSource over image_picker, with a fake
// ImagePickerPlatform.
import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';

/// Records what image_picker asked the platform for, and answers with
/// [camera], [gallery] or [error].
class FakeImagePickerPlatform extends ImagePickerPlatform {
  XFile? camera;
  List<XFile> gallery = const [];
  PlatformException? error;
  final sources = <ImageSource>[];
  final options = <ImagePickerOptions>[];
  final multiOptions = <MultiImagePickerOptions>[];

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    sources.add(source);
    this.options.add(options);
    if (error case final e?) throw e;
    return source == ImageSource.camera
        ? camera
        : (gallery.isEmpty ? null : gallery.first);
  }

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    multiOptions.add(options);
    if (error case final e?) throw e;
    return gallery;
  }
}

void main() {
  late FakeImagePickerPlatform platform;
  late ImagePickerPlatform original;
  late Directory folder;
  late PhotoSource source;

  setUp(() async {
    original = ImagePickerPlatform.instance;
    platform = FakeImagePickerPlatform();
    ImagePickerPlatform.instance = platform;
    folder = await Directory.systemTemp.createTemp('photo_source_test');
    source = ImagePickerPhotoSource();
  });
  tearDown(() async {
    ImagePickerPlatform.instance = original;
    await folder.delete(recursive: true);
  });

  XFile file(String name) {
    final path = '${folder.path}/$name';
    File(path).writeAsBytesSync([0xFF, 0xD8, 0xFF]);
    return XFile(path, name: name);
  }

  group('S03-15 AC2: takePhoto', () {
    test('S03-15 AC2: opens the rear camera for one photo and returns it, with the original untouched', () async {
      platform.camera = file('IMG_0001.jpg');
      final result = await source.takePhoto();
      expect(platform.sources, [ImageSource.camera]);
      final options = platform.options.single;
      expect(options.preferredCameraDevice, CameraDevice.rear);
      expect(options.maxWidth, isNull);
      expect(options.maxHeight, isNull);
      expect(options.imageQuality, isNull);
      expect(result.failure, isNull);
      expect(result.photos.single.name, 'IMG_0001.jpg');
      expect(result.photos.single.path, platform.camera!.path);
    });

    test('S03-15 AC2: returns none when the user backs out', () async {
      final result = await source.takePhoto();
      expect(result.photos, isEmpty);
      expect(result.isCancelled, isTrue);
    });

    test(
      "S03-15 AC2: a picked photo's delete removes the picker's temporary copy",
      () async {
        platform.camera = file('IMG_0001.jpg');
        final photo = (await source.takePhoto()).photos.single;
        await photo.delete();
        expect(File(photo.path).existsSync(), isFalse);
        await photo.delete();
      },
    );
  });

  group('S03-15 AC2: pickPhotos', () {
    test('S03-15 AC2: opens the gallery for up to limit photos and returns them in the order picked', () async {
      platform.gallery = [file('b.jpg'), file('a.jpg'), file('c.jpg')];
      final result = await source.pickPhotos(5);
      final options = platform.multiOptions.single;
      expect(options.limit, 5);
      expect(options.imageOptions.maxWidth, isNull);
      expect(options.imageOptions.maxHeight, isNull);
      expect(options.imageOptions.imageQuality, isNull);
      expect(result.photos.map((p) => p.name), ['b.jpg', 'a.jpg', 'c.jpg']);
    });

    test('S03-15 AC2: with a limit of 1, image_picker 1.2.4 picks one from the gallery itself (its options need at least 2)', () async {
      platform.gallery = [file('a.jpg')];
      final result = await source.pickPhotos(1);
      expect(platform.multiOptions, isEmpty);
      expect(platform.sources, [ImageSource.gallery]);
      expect(result.photos.single.name, 'a.jpg');
    });

    test('S03-15 AC2: returns none when the user backs out, and asks nothing for a limit under 1', () async {
      expect((await source.pickPhotos(20)).isCancelled, isTrue);
      expect((await source.pickPhotos(0)).isCancelled, isTrue);
      expect(platform.multiOptions, hasLength(1));
    });
  });

  group("S03-15 AC2: image_picker's errors become results", () {
    for (final (code, failure) in [
      ('camera_access_denied', PhotoSourceFailure.cameraDenied),
      ('photo_access_denied', PhotoSourceFailure.galleryDenied),
      ('no_available_camera', PhotoSourceFailure.noCamera),
      ('already_active', PhotoSourceFailure.failed),
      ('something_else', PhotoSourceFailure.failed),
    ]) {
      test('S03-15 AC2: $code is ${failure.name}', () async {
        platform.error = PlatformException(code: code);
        expect((await source.takePhoto()).failure, failure);
        expect((await source.pickPhotos(3)).failure, failure);
      });
    }

    test('S03-15 AC2: any other exception is failed', () async {
      final throwing = ImagePickerPhotoSource(_ThrowingPicker());
      expect((await throwing.takePhoto()).failure, PhotoSourceFailure.failed);
      expect((await throwing.pickPhotos(3)).failure, PhotoSourceFailure.failed);
    });
  });
}

class _ThrowingPicker extends ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) => throw StateError('broken');

  @override
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    int? limit,
    bool requestFullMetadata = true,
  }) => throw StateError('broken');
}
