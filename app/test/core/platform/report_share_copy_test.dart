// S06-13 AC5: "Share"'s copy of a built report in the cache folder
// (core/platform/report_share_copy.dart; reports design 6.8): named for
// the share sheet, earlier report copies deleted first, nothing else.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/platform/report_share_copy.dart';

void main() {
  late Directory tmp;
  late Directory cache;
  late File stored;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('s06_13_copy_');
    cache = Directory(p.join(tmp.path, 'cache'));
    stored = File(p.join(tmp.path, 'app', 'reports', 'r.pdf'))
      ..createSync(recursive: true)
      ..writeAsStringSync('%PDF-1.7 built');
  });

  tearDown(() => tmp.delete(recursive: true));

  CacheReportShareCopier copier() =>
      CacheReportShareCopier(cacheFolder: () async => cache);

  List<String> cacheNames() =>
      [for (final entity in cache.listSync()) p.basename(entity.path)]..sort();

  group('S06-13 AC5: the copy for "Share"', () {
    test('S06-13 AC5: the stored file is copied into the cache folder under '
        'the name given, byte for byte, and the stored file stays', () async {
      final copy = await copier().copy(
        stored,
        '2026 Annual Report - Home Ranch.pdf',
      );
      expect(
        copy.path,
        p.join(cache.path, '2026 Annual Report - Home Ranch.pdf'),
      );
      expect(copy.readAsStringSync(), '%PDF-1.7 built');
      expect(stored.existsSync(), isTrue);
    });

    test('S06-13 AC5: earlier report copies, of any year and property, are '
        'deleted first; a CSV export, a backup zip, another file and a '
        'folder stay', () async {
      cache.createSync(recursive: true);
      for (final name in [
        '2025 Annual Report - Home Ranch.pdf',
        '2026 Annual Report - Other Place.pdf',
        '2026 entries - Home Ranch.csv',
        'wildlife-plan-tracker-backup-2026-03-14.zip',
        'notes.pdf',
      ]) {
        File(p.join(cache.path, name)).writeAsStringSync(name);
      }
      Directory(p.join(cache.path, '2024 Annual Report - Folder.pdf'))
          .createSync();
      await copier().copy(stored, '2026 Annual Report - Home Ranch.pdf');
      expect(cacheNames(), [
        '2024 Annual Report - Folder.pdf',
        '2026 Annual Report - Home Ranch.pdf',
        '2026 entries - Home Ranch.csv',
        'notes.pdf',
        'wildlife-plan-tracker-backup-2026-03-14.zip',
      ]);
    });

    test('S06-13 AC5: a copy that fails throws and leaves nothing under its '
        'name', () async {
      final gone = File(p.join(tmp.path, 'missing.pdf'));
      await expectLater(
        copier().copy(gone, '2026 Annual Report - Home Ranch.pdf'),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        File(p.join(cache.path, '2026 Annual Report - Home Ranch.pdf'))
            .existsSync(),
        isFalse,
      );
    });
  });
}
