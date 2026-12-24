// Attached PDFs' pages behind an interface (S06-15; D10; O64; reports
// design 5.6, 6.7 and 6.8): counting a PDF's pages before the build, and
// putting them, unchanged, into the built report in the pages the renderer
// left for them.
//
// The adapter over PDFium is [PdfiumPdfPages], with `pdfrx` (its Flutter
// half, which bundles PDFium in the APK) and `pdfrx_engine` (its Dart half,
// named directly as O29 named geocoding_android; O64). This is the only
// file under lib/ that imports either (S06-15 AC4, the layers test).
// It also draws a scanned PDF's pages for the text recognizer (S14-7).
// Where PDFium doesn't load, it reads as [NoPdfPages] does: no PDF, so every
// attached PDF stays listed as "Sent separately".
//
// It also reads a PDF's text, each letter with its place, for the plan
// reader ([PdfText], S14-6).
//
// pdfrx 3.7.0 and pdfrx_engine 0.10.7 bring pdfium_dart, pdfium_flutter,
// rxdart and synchronized (approved by the owner, O72).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart' show pdfrxFlutterInitialize;
import 'package:pdfrx_engine/pdfrx_engine.dart';

import '../domain/plan_reading/page_text.dart';
import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_text_limits.dart';
import '../domain/plan_reading/scanned_page.dart';
import '../domain/report/attached_pdfs.dart';
import 'page_pictures.dart';

/// Why a PDF's pages weren't read. For the log; every reason lists the PDF
/// as "Sent separately".
enum PdfNotReadReason {
  /// It needs a password.
  password,

  /// It isn't a PDF that can be read: damaged, cut short, or not a PDF.
  damaged,

  /// No PDF reader on this phone (no adapter, or PDFium didn't load).
  unavailable,
}

/// What counting a PDF's pages gave.
sealed class PdfPageCount {
  const PdfPageCount();
}

/// The PDF has [pages] pages, at least one.
final class PdfPagesCounted extends PdfPageCount {
  const PdfPagesCounted(this.pages) : assert(pages > 0);

  final int pages;

  @override
  bool operator ==(Object other) =>
      other is PdfPagesCounted && other.pages == pages;

  @override
  int get hashCode => pages.hashCode;

  @override
  String toString() => 'PdfPagesCounted($pages)';
}

/// The PDF's pages can't be read, for [reason].
final class PdfPagesNotRead extends PdfPageCount {
  const PdfPagesNotRead(this.reason);

  final PdfNotReadReason reason;

  @override
  bool operator ==(Object other) =>
      other is PdfPagesNotRead && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'PdfPagesNotRead(${reason.name})';
}

/// One attached PDF to put into the built file: the file at [path] (built
/// from its row's ids, D12), whose pages go at [place].
final class PdfPagesInsert {
  const PdfPagesInsert(this.path, this.place);

  final String path;
  final AttachedPagesPlace place;

  @override
  bool operator ==(Object other) =>
      other is PdfPagesInsert && other.path == path && other.place == place;

  @override
  int get hashCode => Object.hash(path, place);

  @override
  String toString() => 'PdfPagesInsert($path, $place)';
}

/// Reads attached PDFs and puts their pages into the built report. Every
/// file it is given is untrusted input (F7).
abstract interface class PdfPages {
  /// The pages of the PDF at [path]. Never throws: a file that can't be
  /// read, for any reason, gives [PdfPagesNotRead].
  Future<PdfPageCount> count(String path);

  /// Writes [target]: the PDF at [source], with the pages of each of
  /// [inserts]' files, unchanged and in their order, in place of the pages
  /// its place names. True when [target] is written. False, leaving no
  /// [target], when any file can't be read, a file's page count isn't its
  /// place's, or the file can't be written. Never throws.
  ///
  /// [stopped] is read as the insert goes (S06-24): once it is true the
  /// insert ends at its next check and gives false, leaving no [target]
  /// and nothing of its own. A check can't interrupt the reader inside
  /// one call, so a slow step may still run on; it then ends without a
  /// file.
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
    bool Function()? stopped,
  });
}

/// What reading a PDF's text gave.
sealed class PdfTextRead {
  const PdfTextRead();
}

/// The text of the PDF's [pages], in order.
final class PdfTextPages extends PdfTextRead {
  const PdfTextPages(this.pages);

  final List<PageText> pages;
}

/// The PDF can't be read, for [reason].
final class PdfTextNotRead extends PdfTextRead {
  const PdfTextNotRead(this.reason);

  final PdfNotReadReason reason;
}

/// Reads a PDF's text (S14-6). The file is untrusted input (F7).
abstract interface class PdfText {
  /// The text of the first [maxPages] pages of the PDF at [path]. Never
  /// throws: a file that can't be read, for any reason, gives
  /// [PdfTextNotRead].
  Future<PdfTextRead> read(String path, {required int maxPages});
}

/// [PdfPages] with no PDF reader: every PDF is [PdfNotReadReason
/// .unavailable] and nothing is put in, so attached PDFs are listed as
/// "Sent separately".
final class NoPdfPages implements PdfPages {
  const NoPdfPages();

  @override
  Future<PdfPageCount> count(String path) async =>
      const PdfPagesNotRead(PdfNotReadReason.unavailable);

  @override
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
    bool Function()? stopped,
  }) async => false;
}

/// [PdfPages] over PDFium, with `pdfrx_engine` (design 5.6).
///
/// [count] opens the file without a password: one that needs a password is
/// [PdfNotReadReason.password]; one PDFium can't open, or with no pages,
/// is [PdfNotReadReason.damaged]. [insert] opens the rendered file and each
/// attached PDF, sets the rendered file's page list to its own pages with
/// each place's pages swapped for the attached PDF's (pdfrx imports them
/// with PDFium's `FPDF_ImportPagesByIndex` and deletes the empty pages,
/// so the other pages, and the bookmarks that point at them, stay), and
/// saves it with `saveTo` a chunk at a time to a staging file renamed to
/// [target] once whole. PDFium is loaded once, at the first call; when it
/// doesn't load, every call is as [NoPdfPages]'s.
///
/// [insert]'s `stopped` (S06-24) is read after each file is opened, before
/// each chunk is written to the staging file, and last after the staging
/// file is closed, with nothing awaited between that check and the
/// rename: stopped, it gives false and the staging file is deleted.
///
/// pdfrx keeps its own files (its font cache) in [cacheFolder], the app's
/// temporary folder unless given. It is set before pdfrx is initialized,
/// so pdfrx never asks `path_provider` for it itself: under `flutter test`
/// `path_provider` has no implementation, and PDFium would not load.
final class PdfiumPdfPages implements PdfPages, PdfText, PdfPagePictures {
  PdfiumPdfPages({Future<Directory> Function()? cacheFolder})
    : _cacheFolder = cacheFolder ?? getTemporaryDirectory;

  final Future<Directory> Function() _cacheFolder;

  Future<bool>? _loading;

  /// Whether PDFium loaded. Never throws.
  Future<bool> _loaded() => _loading ??= () async {
    try {
      Pdfrx.cacheDirectoryPath ??= (await _cacheFolder()).path;
      await pdfrxFlutterInitialize();
      return true;
    } on Object {
      return false;
    }
  }();

  @override
  Future<PdfPageCount> count(String path) async {
    if (!await _loaded()) {
      return const PdfPagesNotRead(PdfNotReadReason.unavailable);
    }
    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(path);
      final pages = document.pages.length;
      return pages > 0
          ? PdfPagesCounted(pages)
          : const PdfPagesNotRead(PdfNotReadReason.damaged);
    } on PdfPasswordException {
      return const PdfPagesNotRead(PdfNotReadReason.password);
    } on Object {
      return const PdfPagesNotRead(PdfNotReadReason.damaged);
    } finally {
      await _disposeQuietly(document);
    }
  }

  /// Opens the file for each page and closes it again, so nothing is held
  /// between two (S14-7).
  @override
  Future<PagePictureResult> pdfPage(String path, int number) async {
    if (!await _loaded()) {
      return const PageNotPictured(PageNotPicturedReason.unavailable);
    }
    PdfDocument? document;
    PdfImage? image;
    try {
      document = await PdfDocument.openFile(path);
      if (number < 1 || number > document.pages.length) {
        return const PageNotPictured(PageNotPicturedReason.noPage);
      }
      final page = document.pages[number - 1];
      final size = pdfPictureSize(page.width, page.height);
      image = size == null
          ? null
          : await page.render(
              fullWidth: size.width.toDouble(),
              fullHeight: size.height.toDouble(),
            );
      if (image == null) {
        return const PageNotPictured(PageNotPicturedReason.damaged);
      }
      return PagePictured(
        PagePicture(
          width: image.width,
          height: image.height,
          bgra: Uint8List.fromList(image.pixels),
        ),
      );
    } on PdfPasswordException {
      return const PageNotPictured(PageNotPicturedReason.password);
    } on Object {
      return const PageNotPictured(PageNotPicturedReason.damaged);
    } finally {
      image?.dispose();
      await _disposeQuietly(document);
    }
  }

  /// pdfrx reads each page's text in an isolate of its own.
  @override
  Future<PdfTextRead> read(String path, {required int maxPages}) async {
    if (!await _loaded()) {
      return const PdfTextNotRead(PdfNotReadReason.unavailable);
    }
    PdfDocument? document;
    try {
      document = await PdfDocument.openFile(path);
      if (document.pages.isEmpty) {
        return const PdfTextNotRead(PdfNotReadReason.damaged);
      }
      return PdfTextPages([
        for (final page in document.pages.take(maxPages)) await _textOf(page),
      ]);
    } on PdfPasswordException {
      return const PdfTextNotRead(PdfNotReadReason.password);
    } on Object {
      return const PdfTextNotRead(PdfNotReadReason.damaged);
    } finally {
      await _disposeQuietly(document);
    }
  }

  static Future<PageText> _textOf(PdfPage page) async {
    final PdfPage(:width, :height) = page;
    final text = await page.loadText();
    // One rectangle for each of the text's UTF-16 units, but for a letter
    // beyond them, which has one for its two: then nothing lines up.
    final letters = text?.fullText.runes.toList() ?? const [];
    final places = text?.charRects ?? const [];
    if (letters.length != places.length) {
      throw const FormatException('Letters without places');
    }
    final pictures = [
      for (final image in await page.loadImages()) image.bounds,
    ];
    // Many scanners store a page as strips or patches, none of them large,
    // with the words they read unseen on top (D14-3).
    var written = 0;
    var onPictures = 0;
    for (final (i, letter) in letters.indexed) {
      if (String.fromCharCode(letter).trim().isEmpty) continue;
      written++;
      final x = (places[i].left + places[i].right) / 2;
      final y = (places[i].top + places[i].bottom) / 2;
      if (pictures.any(
        (at) => x >= at.left && x <= at.right && y >= at.bottom && y <= at.top,
      )) {
        onPictures++;
      }
    }
    return PageText(
      width: width,
      height: height,
      isPicture:
          pictures.any(
            (at) =>
                at.width * at.height >=
                width * height * PlanTextLimits.pictureCover,
          ) ||
          onPictures > written * PlanTextLimits.lettersOnPictures,
      letters: [
        for (final (i, letter) in letters.indexed)
          PageLetter(
            String.fromCharCode(letter),
            FormRect(
              places[i].left,
              height - places[i].top,
              places[i].right,
              height - places[i].bottom,
            ),
          ),
      ],
    );
  }

  @override
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
    bool Function()? stopped,
  }) async {
    bool isStopped() => stopped?.call() ?? false;
    if (!await _loaded()) return false;
    final opened = <PdfDocument>[];
    final staging = File('$target.part');
    try {
      final report = await PdfDocument.openFile(source);
      opened.add(report);
      if (isStopped()) return false;
      final pages = [...report.pages];
      for (final insert in inserts) {
        final attached = await PdfDocument.openFile(insert.path);
        opened.add(attached);
        if (isStopped()) return false;
        final place = insert.place;
        final from = place.firstPage - 1;
        if (attached.pages.length != place.pageCount ||
            from < 0 ||
            from + place.pageCount > pages.length) {
          return false;
        }
        pages.replaceRange(from, from + place.pageCount, attached.pages);
      }
      report.pages = pages;
      final out = await staging.open(mode: FileMode.write);
      try {
        await report.saveTo((chunk, position) async {
          // Stopped: the save fails, and so does the insert.
          if (isStopped()) throw const _InsertStopped();
          await out.writeFrom(chunk);
          return chunk.length;
        });
        await out.flush();
      } finally {
        await out.close();
      }
      // The last check: nothing is awaited between it and the rename, so a
      // stop read here leaves no target.
      if (isStopped()) return false;
      await staging.rename(target);
      return true;
    } on Object {
      return false;
    } finally {
      for (final document in opened.reversed) {
        await _disposeQuietly(document);
      }
      try {
        if (await staging.exists()) await staging.delete();
      } on FileSystemException {
        // Left for the cache's own cleanup.
      }
    }
  }
}

/// An insert's save ended by its `stopped` check (S06-24).
final class _InsertStopped implements Exception {
  const _InsertStopped();
}

Future<void> _disposeQuietly(PdfDocument? document) async {
  try {
    await document?.dispose();
  } on Object {
    // Nothing more to free.
  }
}

/// The attached PDFs' reader the build uses (S06-15): PDFium's. Tests
/// override it with `FakePdfPages` (`test/support/pdf_page_fakes.dart`).
final pdfPagesProvider = Provider<PdfPages>((ref) => PdfiumPdfPages());

/// Draws a scanned PDF's pages (S14-7). Tests override it with a fake.
final pdfPagePicturesProvider = Provider<PdfPagePictures>(
  (ref) => PdfiumPdfPages(),
);

/// The plan reader's text of a PDF (S14-6): PDFium's. Tests override it.
final pdfTextProvider = Provider<PdfText>((ref) => PdfiumPdfPages());
