// S14-7: a scan's pages as pictures, by the real readers: PDFium, as
// pdf_pages_pdfium_test.dart runs it, and Flutter's own for a photo.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:wildlife_plan_tracker/core/domain/plan_reading/scanned_page.dart';
import 'package:wildlife_plan_tracker/core/platform/page_pictures.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

import '../../support/page_photo_fixture.dart';
import '../../support/pdf_password.dart';

Matcher _not(PageNotPicturedReason reason) => equals(PageNotPictured(reason));

PagePicture _picture(PagePictureResult result) {
  expect(result, isA<PagePictured>());
  return (result as PagePictured).picture;
}

/// The red, green and blue at [x], [y], given as parts of the picture.
(int, int, int) _color(PagePicture picture, double x, double y) {
  final at =
      ((picture.height * y).floor() * picture.width +
          (picture.width * x).floor()) *
      4;
  expect(picture.bgra[at + 3], 255);
  return (picture.bgra[at + 2], picture.bgra[at + 1], picture.bgra[at]);
}

/// Whether two colors are the same but for a JPEG's rounding.
void _expectColor((int, int, int) color, (int, int, int) expected) {
  final (r, g, b) = color;
  final (er, eg, eb) = expected;
  expect([r, g, b], [closeTo(er, 12), closeTo(eg, 12), closeTo(eb, 12)]);
}

const _black = (0, 0, 0);
const _white = (255, 255, 255);
const _red = (255, 0, 0);

/// A PNG of [width] by [height] pixels that [paint] draws.
Future<Uint8List> _png(
  int width,
  int height,
  void Function(ui.Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(ui.Canvas(recorder));
  final drawing = recorder.endRecording();
  final image = await drawing.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  drawing.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('page_pictures'));
  tearDown(() => dir.deleteSync(recursive: true));

  String write(String name, List<int> bytes) {
    final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  group('S14-7: a PDF page', () {
    final cache = Directory.systemTemp.createTempSync('pdfium_cache');
    final pages = PdfiumPdfPages(cacheFolder: () async => cache);
    tearDownAll(() => cache.deleteSync(recursive: true));

    /// A PDF whose page k has its top left quarter black on page 1 and red
    /// on page 2, each page [format].
    Future<String> pdf(PdfPageFormat format) async {
      final document = pw.Document();
      for (final color in [PdfColors.black, const PdfColor(1, 0, 0)]) {
        document.addPage(
          pw.Page(
            pageFormat: format,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Align(
              alignment: pw.Alignment.topLeft,
              child: pw.Container(
                width: format.width / 2,
                height: format.height / 2,
                color: color,
              ),
            ),
          ),
        );
      }
      return write('plan.pdf', await document.save());
    }

    test('S14-7: each page is drawn by itself at 200 dots an inch, on white, '
        'its colors in order', () async {
      final path = await pdf(PdfPageFormat.letter);
      for (final (number, color) in [(1, _black), (2, _red)]) {
        final picture = _picture(await pages.pdfPage(path, number));
        expect((picture.width, picture.height), (1700, 2200));
        _expectColor(_color(picture, 0.25, 0.25), color);
        _expectColor(_color(picture, 0.75, 0.75), _white);
      }
    });

    test('S14-7: an enormous page stays within the pixel cap', () async {
      final path = await pdf(const PdfPageFormat(7200, 14400));
      final picture = _picture(await pages.pdfPage(path, 1));
      expect(
        picture.width * picture.height,
        inInclusiveRange(maxPagePixels * 0.99, maxPagePixels),
      );
      _expectColor(_color(picture, 0.25, 0.25), _black);
    });

    test('S14-7: a page that is not there, a password and a damaged or '
        'missing file each give a reason', () async {
      final path = await pdf(PdfPageFormat.letter);
      for (final number in [0, 3, -1]) {
        expect(
          await pages.pdfPage(path, number),
          _not(PageNotPicturedReason.noPage),
        );
      }
      expect(
        await pages.pdfPage(write('locked.pdf', passwordPdf()), 1),
        _not(PageNotPicturedReason.password),
      );
      final whole = File(path).readAsBytesSync();
      for (final file in [
        write('cut.pdf', whole.sublist(0, whole.length ~/ 3)),
        write('text.pdf', 'Not a PDF'.codeUnits),
        '${dir.path}/none.pdf',
      ]) {
        expect(
          await pages.pdfPage(file, 1),
          _not(PageNotPicturedReason.damaged),
        );
      }
    });
  });

  group('S14-7: a photo', () {
    const photos = EnginePhotoPagePictures();

    test(
      'S14-7: a photo is turned the right way up by its EXIF data',
      () async {
        final picture = _picture(
          await photos.photo(write('page.jpg', turnedPhotoJpeg)),
        );
        expect((picture.width, picture.height), (60, 40));
        _expectColor(_color(picture, 0.2, 0.2), _black);
        _expectColor(_color(picture, 0.8, 0.8), _red);
        _expectColor(_color(picture, 0.8, 0.2), _white);
        _expectColor(_color(picture, 0.2, 0.8), _white);
      },
    );

    test('S14-7: a photo past the pixel cap is shrunk to fit it', () async {
      final path = write(
        'large.png',
        await _png(4000, 3000, (canvas) {
          canvas
            ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
            ..drawRect(
              const ui.Rect.fromLTWH(0, 0, 2000, 1500),
              ui.Paint()..color = const ui.Color(0xFFFF0000),
            );
        }),
      );
      final picture = _picture(await photos.photo(path));
      expect(
        picture.width * picture.height,
        inInclusiveRange(maxPagePixels * 0.99, maxPagePixels),
      );
      _expectColor(_color(picture, 0.25, 0.25), _red);
      _expectColor(_color(picture, 0.75, 0.75), _white);
    });

    test('S14-7: what is see-through in a picture is white paper', () async {
      final path = write(
        'clear.png',
        await _png(40, 40, (canvas) {
          canvas.drawRect(
            const ui.Rect.fromLTWH(0, 0, 20, 40),
            ui.Paint()..color = const ui.Color(0x80000000),
          );
        }),
      );
      final picture = _picture(await photos.photo(path));
      _expectColor(_color(picture, 0.25, 0.5), (127, 127, 127));
      _expectColor(_color(picture, 0.75, 0.5), _white);
    });

    test('S14-7: a small file that claims an enormous picture is '
        'refused', () async {
      final bytes = await _png(8, 8, (canvas) {});
      // The size in the PNG's header, then the header's checksum.
      ByteData.sublistView(bytes)
        ..setUint32(16, 30000)
        ..setUint32(20, 30000)
        ..setUint32(29, _crc32(bytes.sublist(12, 29)));
      expect(
        await photos.photo(write('bomb.png', bytes)),
        _not(PageNotPicturedReason.tooLarge),
      );
    });

    test('S14-7: a damaged photo, one that is not a photo and a missing one '
        'give a reason', () async {
      for (final path in [
        write('cut.jpg', turnedPhotoJpeg.sublist(0, 100)),
        write('text.jpg', 'Not a photo'.codeUnits),
        write('empty.jpg', const []),
        '${dir.path}/none.jpg',
      ]) {
        expect(
          await photos.photo(path),
          _not(PageNotPicturedReason.damaged),
          reason: path,
        );
      }
    });
  });
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      crc = crc & 1 == 0 ? crc >> 1 : (crc >> 1) ^ 0xEDB88320;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
