// S06-7 AC2, AC4: the CSV export's writer in the cache folder (reports
// design 6.9): earlier exports are deleted first, and nothing else is.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/features/reports/csv_export.dart';

void main() {
  late Directory cache;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('csv_export_test_');
    addTearDown(() => cache.delete(recursive: true));
  });

  File inCache(String name) => File(p.join(cache.path, name));

  List<String> names() =>
      [for (final e in cache.listSync()) p.basename(e.path)]..sort();

  test('S06-7 AC2: the bytes are written under the name given, byte for '
      'byte, and the file is returned', () async {
    final bytes = [0xEF, 0xBB, 0xBF, 0x61, 0x0D, 0x0A];
    final file = await CacheCsvExporter(cacheFolder: () async => cache)
        .write('2026 entries - Home Ranch.csv', bytes);
    expect(file.path, inCache('2026 entries - Home Ranch.csv').path);
    expect(await file.readAsBytes(), bytes);
  });

  test('S06-7 AC4: earlier CSV exports, of any year and property, are '
      'deleted first; a backup zip, a PDF copy and other files stay', () async {
    for (final name in [
      '2026 entries - Home Ranch.csv',
      '2025 entries - Other Place.csv',
      'wildlife-plan-tracker-backup-2026-03-14.zip',
      '2026 Annual Report - Home Ranch.pdf',
      'notes.csv',
    ]) {
      inCache(name).writeAsStringSync('old');
    }
    Directory(p.join(cache.path, '2024 entries - A folder.csv')).createSync();

    final file = await CacheCsvExporter(cacheFolder: () async => cache)
        .write('2026 entries - Home Ranch.csv', [0x6E, 0x65, 0x77]);

    expect(names(), [
      '2024 entries - A folder.csv',
      '2026 Annual Report - Home Ranch.pdf',
      '2026 entries - Home Ranch.csv',
      'notes.csv',
      'wildlife-plan-tracker-backup-2026-03-14.zip',
    ]);
    expect(file.readAsStringSync(), 'new');
    expect(inCache('notes.csv').readAsStringSync(), 'old');
  });

  test('S06-7 AC4: deleteEarlierCsvExports on a folder that is gone does '
      'nothing', () async {
    await deleteEarlierCsvExports(Directory(p.join(cache.path, 'gone')));
    expect(names(), isEmpty);
  });

  test('S06-7 AC5: a file that can\'t be written throws, and leaves nothing '
      'under its name', () async {
    // A cache folder that doesn't exist: the write fails.
    final exporter = CacheCsvExporter(
      cacheFolder: () async => Directory(p.join(cache.path, 'sub', 'missing')),
    );
    await expectLater(
      exporter.write('2026 entries - Home Ranch.csv', [1, 2, 3]),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      File(
        p.join(cache.path, 'sub', 'missing', '2026 entries - Home Ranch.csv'),
      ).existsSync(),
      isFalse,
    );
  });

  test('S07-15 AC6: writeAll writes the entries, the census counts and the '
      'harvest records together, after deleting earlier exports of all '
      'three once, and returns them in order', () async {
    for (final name in [
      '2025 entries - Home Ranch.csv',
      '2025 census counts - Home Ranch.csv',
      '2025 harvest records - Home Ranch.csv',
      'notes.csv',
    ]) {
      inCache(name).writeAsStringSync('old');
    }
    final files = await CacheCsvExporter(cacheFolder: () async => cache)
        .writeAll([
          (fileName: '2026 entries - Home Ranch.csv', bytes: [0x61]),
          (fileName: '2026 census counts - Home Ranch.csv', bytes: [0x62]),
          (fileName: '2026 harvest records - Home Ranch.csv', bytes: [0x63]),
        ]);
    expect(
      [for (final f in files) p.basename(f.path)],
      [
        '2026 entries - Home Ranch.csv',
        '2026 census counts - Home Ranch.csv',
        '2026 harvest records - Home Ranch.csv',
      ],
    );
    expect([for (final f in files) f.readAsStringSync()], ['a', 'b', 'c']);
    expect(names(), [
      '2026 census counts - Home Ranch.csv',
      '2026 entries - Home Ranch.csv',
      '2026 harvest records - Home Ranch.csv',
      'notes.csv',
    ]);
  });

  test('S07-15 AC6: when one file can\'t be written, writeAll throws and '
      'leaves none of them', () async {
    // A folder in the second file's place: its write fails.
    Directory(p.join(cache.path, '2026 census counts - Home Ranch.csv'))
        .createSync();
    await expectLater(
      CacheCsvExporter(cacheFolder: () async => cache).writeAll([
        (fileName: '2026 entries - Home Ranch.csv', bytes: [0x61]),
        (fileName: '2026 census counts - Home Ranch.csv', bytes: [0x62]),
        (fileName: '2026 harvest records - Home Ranch.csv', bytes: [0x63]),
      ]),
      throwsA(isA<FileSystemException>()),
    );
    expect(inCache('2026 entries - Home Ranch.csv').existsSync(), isFalse);
    expect(
      inCache('2026 harvest records - Home Ranch.csv').existsSync(),
      isFalse,
    );
  });
}
