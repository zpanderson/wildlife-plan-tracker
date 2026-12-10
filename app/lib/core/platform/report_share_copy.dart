import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/report/export_names.dart';

/// Makes the copy of a built report that "Share" hands to the share sheet
/// (S06-13 AC5; reports design 6.8): the stored file keeps its id for a
/// name, so the copy carries a readable one. Widget tests use a fake.
abstract interface class ReportShareCopier {
  /// Copies [source] to [fileName] in the cache folder, after deleting the
  /// earlier report copies there, and returns the copy. Throws when it
  /// can't; nothing is left under [fileName] then.
  Future<File> copy(File source, String fileName);
}

/// [ReportShareCopier] in the app's cache folder ([cacheFolder]), as
/// backup exports and CSV files are (S03-26, S06-7).
class CacheReportShareCopier implements ReportShareCopier {
  const CacheReportShareCopier({required this.cacheFolder});

  final Future<Directory> Function() cacheFolder;

  @override
  Future<File> copy(File source, String fileName) async {
    final cache = await cacheFolder();
    await cache.create(recursive: true);
    await deleteEarlierReportCopies(cache);
    final target = File(p.join(cache.path, fileName));
    try {
      await source.copy(target.path);
    } on Object {
      await _quietly(target.delete);
      rethrow;
    }
    return target;
  }
}

/// Deletes from [cache] every file named as a built report's share copy
/// (`isReportShareFileName`), of any year and property, and nothing else:
/// a CSV export or a backup zip stays (S06-13 AC5). Links are not
/// followed, and a file that can't be deleted is left.
Future<void> deleteEarlierReportCopies(Directory cache) async {
  if (!await cache.exists()) return;
  await for (final entity in cache.list(followLinks: false)) {
    if (entity is! File) continue;
    if (isReportShareFileName(p.basename(entity.path))) {
      await _quietly(entity.delete);
    }
  }
}

Future<void> _quietly(Future<Object?> Function() action) async {
  try {
    await action();
  } on Object {
    // Left for the next share.
  }
}
