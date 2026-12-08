import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/domain/report/export_names.dart';

/// The CSV's MIME type for the share sheet (S06-7 AC2).
const csvMimeType = 'text/csv';

/// Writes a CSV export where the share sheet can hand it on (S06-7 AC2,
/// AC4; reports design 6.9). Widget tests use a fake.
abstract interface class CsvExporter {
  /// Writes [bytes] as [fileName] in the cache folder, after deleting the
  /// earlier CSV exports there, and returns the file. Throws when the file
  /// can't be written; nothing is left under [fileName] then.
  Future<File> write(String fileName, List<int> bytes);
}

/// [CsvExporter] in the app's cache folder ([cacheFolder]), as backup
/// exports are (S03-26).
class CacheCsvExporter implements CsvExporter {
  const CacheCsvExporter({required this.cacheFolder});

  final Future<Directory> Function() cacheFolder;

  @override
  Future<File> write(String fileName, List<int> bytes) async {
    final cache = await cacheFolder();
    await deleteEarlierCsvExports(cache);
    final file = File(p.join(cache.path, fileName));
    try {
      await file.writeAsBytes(bytes, flush: true);
    } on Object {
      await _quietly(file.delete);
      rethrow;
    }
    return file;
  }
}

/// Deletes from [cache] every file named as a CSV export
/// (`isCsvExportFileName`), of any year and property, and nothing else: a
/// backup zip or a PDF's copy stays (S06-7 AC4). Links are not followed,
/// and a file that can't be deleted is left.
Future<void> deleteEarlierCsvExports(Directory cache) async {
  if (!await cache.exists()) return;
  await for (final entity in cache.list(followLinks: false)) {
    if (entity is! File) continue;
    if (isCsvExportFileName(p.basename(entity.path))) {
      await _quietly(entity.delete);
    }
  }
}

Future<void> _quietly(Future<Object?> Function() action) async {
  try {
    await action();
  } on Object {
    // Left for the next export.
  }
}

/// The CSV export's writer (S06-7). Widget tests override it.
final csvExporterProvider = Provider<CsvExporter>(
  (ref) => const CacheCsvExporter(cacheFolder: getTemporaryDirectory),
);
