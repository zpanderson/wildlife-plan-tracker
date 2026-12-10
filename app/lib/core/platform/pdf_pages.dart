// Attached PDFs' pages behind an interface (S06-15; D10; O64; reports
// design 5.6, 6.7 and 6.8): counting a PDF's pages before the build, and
// putting them, unchanged, into the built report in the pages the renderer
// left for them.
//
// The adapter over PDFium is `pdfrx_engine`'s (O64), and only it imports
// `package:pdfrx` or `package:pdfrx_engine` (S06-15 AC4, the layers test).
// Until those packages are in the app, [NoPdfPages] is the provider's: it
// reads no PDF, so every attached PDF stays listed as "Sent separately",
// as before S06-15.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/report/attached_pdfs.dart';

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
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
  });
}

/// [PdfPages] with no PDF reader: every PDF is [PdfNotReadReason
/// .unavailable] and nothing is put in, so attached PDFs are listed as
/// "Sent separately". The app's until `pdfrx` is added (S06-15).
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
  }) async => false;
}

/// The attached PDFs' reader the build uses (S06-15). Tests override it
/// with `FakePdfPages` (`test/support/pdf_page_fakes.dart`).
final pdfPagesProvider = Provider<PdfPages>((ref) => const NoPdfPages());
