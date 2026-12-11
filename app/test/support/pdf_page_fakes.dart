// A fake of the attached PDFs' reader (S06-15; core/platform/pdf_pages
// .dart): canned page counts by file name, a record of every file counted
// and every insert, a count that throws or never ends, and an insert that
// copies the rendered file (or fails), that runs until its `stopped` check
// reads true, or that writes its target late (S06-24). It reads no PDF:
// the PDFium adapter's own tests are
// `test/core/platform/pdf_pages_pdfium_test.dart` (S06-15 AC5).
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

  /// Every insert asked for, in order, with its `stopped` check.
  final inserts =
      <
        ({
          String source,
          String target,
          List<PdfPagesInsert> inserts,
          bool Function()? stopped,
        })
      >[];

  /// What [insert] does: false fails it; null throws.
  bool? insertSucceeds = true;

  /// When true, [insert] runs until its `stopped` check reads true, read
  /// every [checkEvery], then gives false and writes nothing (S06-24).
  var runsUntilStopped = false;

  /// How often an insert that [runsUntilStopped] reads `stopped`.
  var checkEvery = const Duration(milliseconds: 5);

  /// When set, [insert] reads `stopped` (into [stoppedReads]), waits this
  /// long, reads it again, then writes a small PDF at its target whatever
  /// it read, as a rename already in flight would, notes the target in
  /// [writtenLate] and gives true (S06-24).
  Duration? writesLateAfter;

  /// The targets written late ([writesLateAfter]), in order.
  final writtenLate = <String>[];

  /// Every value an insert's `stopped` check gave, in order (none read
  /// gives null).
  final stoppedReads = <bool?>[];

  final _ended = <Completer<void>>[];

  /// When the last insert asked for ends, however it ends.
  Future<void> get lastInsertEnded => _ended.last.future;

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
    bool Function()? stopped,
  }) async {
    this.inserts.add((
      source: source,
      target: target,
      inserts: inserts,
      stopped: stopped,
    ));
    final ended = Completer<void>();
    _ended.add(ended);
    try {
      if (runsUntilStopped) {
        while (true) {
          final read = stopped?.call();
          stoppedReads.add(read);
          if (read ?? false) return false;
          await Future<void>.delayed(checkEvery);
        }
      }
      if (writesLateAfter case final wait?) {
        stoppedReads.add(stopped?.call());
        await Future<void>.delayed(wait);
        stoppedReads.add(stopped?.call());
        // Not the rendered file: the build may have deleted it by now.
        File(target).writeAsStringSync('%PDF-1.7 written late\n');
        writtenLate.add(target);
        return true;
      }
      final succeeds = insertSucceeds;
      if (succeeds == null) throw StateError('The fake insert failed');
      if (!succeeds) return false;
      // The rendered file, as it is: enough for the build's own steps.
      File(source).copySync(target);
      return true;
    } finally {
      ended.complete();
    }
  }
}
