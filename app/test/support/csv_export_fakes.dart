// A fake CSV exporter for the report screen's widget tests (S06-7): it
// records each write, and can fail or hold its answer until a test lets it
// go.
//
// Imports only `lib/` and packages (T2).
import 'dart:async';
import 'dart:io';

import 'package:wildlife_plan_tracker/features/reports/csv_export.dart';

class FakeCsvExporter implements CsvExporter {
  /// Each write's file name and bytes, in order.
  final writes = <({String fileName, List<int> bytes})>[];

  /// When set, the next write throws it.
  Object? failWith;

  /// When set, a write waits for it before it answers.
  Completer<void>? hold;

  @override
  Future<File> write(String fileName, List<int> bytes) async {
    writes.add((fileName: fileName, bytes: bytes));
    if (hold case final hold?) await hold.future;
    if (failWith case final error?) throw error;
    return File('/cache/$fileName');
  }

  /// Each file in [writes]; one wait and one failure for the lot, as the
  /// app's writer leaves none of them when one fails (S07-15 AC6).
  @override
  Future<List<File>> writeAll(List<CsvFile> files) async {
    writes.addAll(files);
    batches.add([for (final file in files) file.fileName]);
    if (hold case final hold?) await hold.future;
    if (failWith case final error?) throw error;
    return [for (final file in files) File('/cache/${file.fileName}')];
  }

  /// Each [writeAll]'s file names, in order.
  final batches = <List<String>>[];
}
