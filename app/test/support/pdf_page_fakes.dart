// A fake of the attached PDFs' reader (S06-15; core/platform/pdf_pages
// .dart): canned page counts by file name, a record of every file counted
// and every insert, a count that throws or never ends, and an insert that
// copies the rendered file (or fails). It reads no PDF: the PDFium
// adapter's own tests come with `pdfrx` (S06-15 AC5).
//
// Imports only `lib/` and packages (T2).
import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

/// [PdfPages] with canned answers.
class FakePdfPages implements PdfPages {
  FakePdfPages({Map<String, PdfPageCount>? counts})
    : counts = counts ?? <String, PdfPageCount>{};

  /// What [count] gives for a file, by its base name (`<document id>.pdf`
  /// in the store). A file not named here is damaged.
  final Map<String, PdfPageCount> counts;

  /// The base names of the files [count] gives an error for.
  final throwsFor = <String>{};

  /// The base names of the files whose count never ends.
  final hangsFor = <String>{};

  /// Every path counted, in order.
  final counted = <String>[];

  /// Every insert asked for, in order.
  final inserts =
      <({String source, String target, List<PdfPagesInsert> inserts})>[];

  /// What [insert] does: false fails it; null throws.
  bool? insertSucceeds = true;

  @override
  Future<PdfPageCount> count(String path) {
    counted.add(path);
    final name = p.basename(path);
    if (throwsFor.contains(name)) {
      return Future.error(const FileSystemException('The fake read failed'));
    }
    if (hangsFor.contains(name)) return Completer<PdfPageCount>().future;
    return Future.value(
      counts[name] ?? const PdfPagesNotRead(PdfNotReadReason.damaged),
    );
  }

  @override
  Future<bool> insert({
    required String source,
    required String target,
    required List<PdfPagesInsert> inserts,
  }) async {
    this.inserts.add((source: source, target: target, inserts: inserts));
    final succeeds = insertSucceeds;
    if (succeeds == null) throw StateError('The fake insert failed');
    if (!succeeds) return false;
    // The rendered file, as it is: enough for the build's own steps.
    File(source).copySync(target);
    return true;
  }
}
