/// Pictures of a scan's pages for the text recognizer (S14-7; D10;
/// plan-reading.md 6.6), one page at a time: nothing here keeps a page once
/// it is given. Every file is untrusted input (F7).
///
/// A PDF's pages come from PDFium, in `pdf_pages.dart`, the one file that
/// imports it.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/photos/display_copy.dart' show PixelSize;
import '../domain/plan_reading/scanned_page.dart';

/// Why a page has no picture.
enum PageNotPicturedReason {
  /// The file needs a password.
  password,

  /// It can't be read: missing, damaged, or not a kind the phone reads.
  damaged,

  /// It has too many pixels to unpack safely.
  tooLarge,

  /// The PDF has no page of that number.
  noPage,

  /// No PDF reader on this phone.
  unavailable,
}

/// What picturing a page gave.
sealed class PagePictureResult {
  const PagePictureResult();
}

final class PagePictured extends PagePictureResult {
  const PagePictured(this.picture);

  final PagePicture picture;
}

final class PageNotPictured extends PagePictureResult {
  const PageNotPictured(this.reason);

  final PageNotPicturedReason reason;

  @override
  bool operator ==(Object other) =>
      other is PageNotPictured && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'PageNotPictured(${reason.name})';
}

/// Draws a PDF's pages.
abstract interface class PdfPagePictures {
  /// Page [number], from 1, of the PDF at [path], at [pdfPictureSize].
  /// Never throws.
  Future<PagePictureResult> pdfPage(String path, int number);
}

/// Opens a photo of a page.
abstract interface class PhotoPagePictures {
  /// The photo at [path], turned the right way up by its EXIF data, at
  /// [photoPictureSize]. Never throws.
  Future<PagePictureResult> photo(String path);
}

/// The most pixels a photo may have before it is shrunk. More than any
/// phone's camera saves by default, and what stops a small file that
/// claims an enormous picture.
const maxPhotoPixels = 120000000;

/// [PhotoPagePictures] by Flutter's own image reader, which turns a photo
/// by its EXIF data (D03-150) and shrinks it as it reads. The photo isn't
/// handed to the recognizer's plugin as a file: that unpacks every pixel in
/// Android's own memory, which a large photo can fill.
final class EnginePhotoPagePictures implements PhotoPagePictures {
  const EnginePhotoPagePictures();

  @override
  Future<PagePictureResult> photo(String path) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      buffer = await ui.ImmutableBuffer.fromFilePath(path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final upright = PixelSize(descriptor.width, descriptor.height);
      if (upright.width * upright.height > maxPhotoPixels) {
        return const PageNotPictured(PageNotPicturedReason.tooLarge);
      }
      final size = photoPictureSize(upright);
      codec = await descriptor.instantiateCodec(
        targetWidth: size.width,
        targetHeight: size.height,
      );
      image = (await codec.getNextFrame()).image;
      final data = await image.toByteData();
      if (data == null) {
        return const PageNotPictured(PageNotPicturedReason.damaged);
      }
      return PagePictured(
        PagePicture(
          width: image.width,
          height: image.height,
          bgra: _onWhite(data),
        ),
      );
    } on Object {
      return const PageNotPictured(PageNotPicturedReason.damaged);
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  /// Red, green, blue and alpha, multiplied by alpha, as blue, green and
  /// red on white. Changes [data] and gives it back, so there is one copy.
  static Uint8List _onWhite(ByteData data) {
    final bytes = Uint8List.sublistView(data);
    for (var i = 0; i < bytes.length; i += 4) {
      final paper = 255 - bytes[i + 3];
      final red = bytes[i];
      bytes[i] = bytes[i + 2] + paper;
      bytes[i + 1] += paper;
      bytes[i + 2] = red + paper;
      bytes[i + 3] = 255;
    }
    return bytes;
  }
}

/// The photo reader. Tests override it with a fake.
final photoPagePicturesProvider = Provider<PhotoPagePictures>(
  (ref) => const EnginePhotoPagePictures(),
);
