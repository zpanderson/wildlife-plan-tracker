/// The report's attached PDFs (S06-15; RPT-2 section 8, PHO-5, F7, D12;
/// reports design 6.7, "Documents", and 6.8, step 2): their pages are
/// counted on the main isolate before the render, so the index and "Page
/// n of N" count them, and put into the rendered file after it, through
/// [PdfPages] (`core/platform/`).
///
/// Every file is untrusted input (F7): its path is built from the row's
/// ids (D12), never read from a row; a file over [attachedPdfSizeLimit] is
/// listed, not opened; and nothing that goes wrong reading one ends the
/// build. A PDF whose pages aren't counted stays listed as "Sent
/// separately".
library;

import 'dart:async';
import 'dart:io';

import '../domain/report/attached_pdfs.dart';
import '../domain/report/report_inputs.dart';
import '../domain/report/year_report.dart';
import '../platform/file_store.dart';
import '../platform/pdf_pages.dart';

/// An attached PDF whose pages go in: its file in the store, and its
/// pages, counted before the build.
final class AttachedPdfFile {
  const AttachedPdfFile({
    required this.documentId,
    required this.path,
    required this.pageCount,
  });

  final String documentId;
  final String path;
  final int pageCount;

  @override
  String toString() => 'AttachedPdfFile($documentId, $pageCount pages)';
}

/// Reads a report's attached PDFs and puts their pages in.
final class ReportAttachedPdfs {
  const ReportAttachedPdfs({
    required this.store,
    required this.pages,
    this.sizeLimit = attachedPdfSizeLimit,
    this.readLimit = attachedPdfReadLimit,
  });

  final FileStore store;
  final PdfPages pages;

  /// The largest file whose pages are read, in bytes.
  final int sizeLimit;

  /// How long counting one file's pages may take.
  final Duration readLimit;

  /// The attached PDFs of [report] (`attachablePdfs`) whose pages could be
  /// counted, by document id, for the property [propertyId]. A PDF is left
  /// out, and so listed as "Sent separately", when its file isn't in the
  /// store or isn't a plain file, is over [sizeLimit] (never opened),
  /// needs a password, is damaged, or anything else goes wrong reading it.
  /// Never throws.
  Future<Map<String, AttachedPdfFile>> read(
    YearReport report, {
    required String propertyId,
  }) async {
    final found = <String, AttachedPdfFile>{};
    for (final document in attachablePdfs(report)) {
      try {
        if (await _read(document, propertyId) case final file?) {
          found[document.id] = file;
        }
      } on Object {
        // F7: listed as "Sent separately"; the build goes on.
      }
    }
    return found;
  }

  Future<AttachedPdfFile?> _read(
    ReportDocument document,
    String propertyId,
  ) async {
    final FileKey key;
    try {
      key = FileKey(
        kind: FileKind.document,
        propertyId: propertyId,
        rowId: document.id,
        extension: 'pdf',
      );
    } on ArgumentError {
      return null;
    }
    if (!await store.exists(key)) return null;
    final path = (await store.open(key)).path;
    // A link or a folder at the file's place is not read.
    if (await FileSystemEntity.type(path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    if (await File(path).length() > sizeLimit) return null;
    final counted = await pages
        .count(path)
        .timeout(
          readLimit,
          // Too slow to read is read as damaged: listed, and the build
          // goes on.
          onTimeout: () => const PdfPagesNotRead(PdfNotReadReason.damaged),
        );
    return switch (counted) {
      PdfPagesCounted(pages: final count) when count > 0 => AttachedPdfFile(
        documentId: document.id,
        path: path,
        pageCount: count,
      ),
      _ => null,
    };
  }

  /// Puts the pages of [files] into the rendered file at [source], in the
  /// pages [places] name, and writes the result at [target]. True when
  /// [target] is written; false, leaving no [target], when any place has
  /// no file or the pages can't be put in within [timeLimit]. Never
  /// throws.
  ///
  /// The reader is told to stop (S06-24) when [stopped] (the build's
  /// "Stop") is true or once [timeLimit] has passed. The answer is false
  /// at the limit, without waiting for the reader; when the reader's
  /// insert then ends, whatever it wrote at [target] is deleted again (a
  /// rename may be in flight as the limit passes). That clean-up doesn't
  /// hold the caller.
  Future<bool> insert({
    required String source,
    required String target,
    required List<AttachedPagesPlace> places,
    required Map<String, AttachedPdfFile> files,
    required Duration timeLimit,
    bool Function()? stopped,
  }) async {
    final inserts = <PdfPagesInsert>[];
    for (final place in places) {
      final file = files[place.documentId];
      if (file == null || file.pageCount != place.pageCount) return false;
      inserts.add(PdfPagesInsert(file.path, place));
    }
    var timedOut = false;
    final Future<bool> running;
    try {
      running = pages.insert(
        source: source,
        target: target,
        inserts: inserts,
        stopped: () => timedOut || (stopped?.call() ?? false),
      );
    } on Object {
      await _deleteQuietly(target);
      return false;
    }
    var written = false;
    try {
      written = await running.timeout(
        timeLimit,
        onTimeout: () {
          timedOut = true;
          return false;
        },
      );
      return written;
    } on Object {
      return false;
    } finally {
      if (!written) {
        await _deleteQuietly(target);
        // Once the reader's insert ends, however it ends.
        unawaited(
          running
              .then<void>((_) {}, onError: (Object _) {})
              .whenComplete(() => _deleteQuietly(target)),
        );
      }
    }
  }
}

Future<void> _deleteQuietly(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // Left for the cache's own cleanup.
  }
}
