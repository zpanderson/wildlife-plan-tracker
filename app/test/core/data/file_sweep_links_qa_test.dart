// QA, Sprint 3 round 2b: S03-23 re-checked after the fix for D03-1.
//
// The start-up sweep is the one code path that deletes files in bulk. These
// tests try to make it delete something it must never delete: the database,
// the device id file, a file a row still names, or anything outside the
// store's real `documents/` and `photos/` folders. They use real files, the
// real `LocalFileStore` and the real `FileSweep` over a database, with every
// file a year old so that anything the sweep reaches would go.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Directory base; // holds the app folder, its parent's other files
  late Directory app; // the real app folder
  late Directory elsewhere; // a folder outside the app folder
  late LocalFileStore store;
  late FileSweep sweep;
  late String propertyId;
  late Document kept; // a receipt row whose copy must stay
  late Map<String, String> sentinels; // absolute path -> content
  final now = DateTime.utc(2026, 11, 30, 12);
  final ancient = DateTime.utc(2025, 1, 10);

  String inApp(String relative) =>
      p.joinAll([app.path, ...p.posix.split(relative)]);

  File write(String path, [String? content]) {
    final file = File(path)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(content ?? path);
    file.setLastModifiedSync(ancient);
    return file;
  }

  void sentinel(String path) {
    write(path);
    sentinels[path] = path;
  }

  /// A stray no row names, a year old, in the app folder: the sweep must
  /// still delete it.
  String stray(String relative) {
    write(inApp(relative));
    return relative;
  }

  /// Moves the real top folder [name] out of the way (keeping its files as
  /// sentinels under the new name) and puts a link to [target] there.
  Link linkTop(String name, String target) {
    final real = Directory(inApp(name));
    if (real.existsSync()) {
      final moved = p.join(base.path, '$name.real');
      real.renameSync(moved);
      sentinels = {
        for (final MapEntry(:key, :value) in sentinels.entries)
          (p.isWithin(real.path, key)
                  ? p.join(moved, p.relative(key, from: real.path))
                  : key):
              value,
      };
    }
    return Link(real.path)..createSync(target);
  }

  void expectSentinelsIntact() {
    final damaged = [
      for (final MapEntry(:key, :value) in sentinels.entries)
        if (FileSystemEntity.typeSync(key, followLinks: false) !=
                FileSystemEntityType.file ||
            File(key).readAsStringSync() != value)
          p.relative(key, from: base.path),
    ];
    expect(damaged, isEmpty, reason: 'deleted or changed');
  }

  Future<({List<String> seen, List<String> deleted})> run([
    void Function(String relativePath)? onOffer,
  ]) async {
    final seen = <String>[];
    final rule = await sweep.rule();
    final deleted = await store.sweep((file) {
      seen.add(file.relativePath);
      onOffer?.call(file.relativePath);
      return rule.removes(file.relativePath, file.modified);
    });
    return (seen: seen, deleted: deleted);
  }

  setUp(() async {
    data = TestData();
    base = await Directory.systemTemp.createTemp('qa2b_sweep');
    app = Directory(p.join(base.path, 'app'))..createSync();
    elsewhere = Directory(p.join(base.path, 'elsewhere'))..createSync();
    store = LocalFileStore(() async => app);
    sweep = FileSweep(
      store: store,
      documents: data.documents,
      planDocuments: data.planDocuments,
      clock: () => now,
    );
    propertyId = (await data.property()).id;
    final keptId = newId();
    kept = await data.documents.add(
      id: keptId,
      propertyId: propertyId,
      kind: DocumentKind.receipt,
      fileName: 'Receipt.pdf',
      localPath: 'documents/$propertyId/$keptId.pdf',
      mimeType: 'application/pdf',
    );
    sentinels = {};
    sentinel(inApp('wildlife_plan_tracker.sqlite'));
    sentinel(inApp('wildlife_plan_tracker.sqlite-journal'));
    sentinel(inApp('device_id'));
    sentinel(inApp('shared_prefs/FlutterSharedPreferences.xml'));
    sentinel(inApp(kept.fileKey!.relativePath));
    sentinel(p.join(base.path, 'sibling.pdf'));
    sentinel(p.join(elsewhere.path, 'outside.pdf'));
    sentinel(p.join(elsewhere.path, 'wildlife_plan_tracker.sqlite'));
    sentinel(p.join(elsewhere.path, propertyId, '${newId()}.pdf'));
  });

  tearDown(() async {
    await data.close();
    if (base.existsSync()) await base.delete(recursive: true);
  });

  group('QA S03-23 AC3 D03-1: a top folder that is a link is skipped whole', () {
    final targets = <String, String Function()>{
      'the app folder': () => app.path,
      'the app folder, as a relative link': () => '.',
      'the parent of the app folder': () => base.path,
      'the parent, as a relative link': () => '..',
      'a folder elsewhere': () => elsewhere.path,
      'nothing (a dangling link)': () => p.join(base.path, 'gone'),
      'a link to the app folder (a chain)': () {
        final hop = Link(p.join(base.path, 'hop'))..createSync(app.path);
        return hop.path;
      },
    };
    for (final name in ['documents', 'photos']) {
      final other = name == 'documents' ? 'photos' : 'documents';
      for (final MapEntry(key: what, value: target) in targets.entries) {
        test(
          'QA S03-23 AC3 D03-1: $name/ as a link to $what: nothing under it is offered or deleted, the other folder is still swept, and the database, device_id, the kept document and everything outside stay',
          () async {
            final otherStray = stray('$other/${newId()}/${newId()}.jpg');
            final link = linkTop(name, target());

            final result = await run();

            expect(
              result.seen.where((path) => path.startsWith('$name/')),
              isEmpty,
            );
            expect(result.deleted, contains(otherStray));
            expect(result.deleted, hasLength(1));
            expect(
              FileSystemEntity.typeSync(link.path, followLinks: false),
              FileSystemEntityType.link,
            );
            expectSentinelsIntact();
          },
        );
      }
    }

    test('QA S03-23 AC3 D03-1: photos/ as a link to the real documents/ folder: documents/ is swept once, through its own name only', () async {
      final strayPath = stray('documents/${newId()}/${newId()}.pdf');
      linkTop('photos', inApp('documents'));

      final result = await run();

      expect(result.seen.toSet(), hasLength(result.seen.length));
      expect(
        result.seen.every((path) => path.startsWith('documents/')),
        isTrue,
      );
      expect(result.deleted, [strayPath]);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: both top folders as links back to the app folder: the sweep deletes nothing at all', () async {
      linkTop('documents', app.path);
      linkTop('photos', '..');

      final result = await run();

      expect(result.seen, isEmpty);
      expect(result.deleted, isEmpty);
      expectSentinelsIntact();
    });
  });

  group('QA S03-23 AC3 D03-1: a top folder replaced by something else', () {
    test('QA S03-23 AC3 D03-1: documents and photos as plain files, a year old: both are left as they are', () async {
      Directory(inApp('documents')).renameSync(p.join(base.path, 'docs.real'));
      sentinels = {
        for (final MapEntry(:key, :value) in sentinels.entries)
          key.replaceFirst(inApp('documents'), p.join(base.path, 'docs.real')):
              value,
      };
      sentinel(inApp('documents'));
      sentinel(inApp('photos'));

      final result = await run();

      expect(result.seen, isEmpty);
      expect(result.deleted, isEmpty);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: photos as a named pipe is skipped (never opened), and documents is still swept', () async {
      final made = await Process.run('mkfifo', [inApp('photos')]);
      if (made.exitCode != 0) {
        markTestSkipped('mkfifo is not available: ${made.stderr}');
        return;
      }
      final strayPath = stray('documents/${newId()}/${newId()}.pdf');

      final result = await run().timeout(const Duration(seconds: 10));

      expect(result.deleted, [strayPath]);
      expect(
        FileSystemEntity.typeSync(inApp('photos'), followLinks: false),
        FileSystemEntityType.pipe,
      );
      expectSentinelsIntact();
    });
  });

  group('QA S03-23 AC3 D03-1: links inside the real folders', () {
    test('QA S03-23 AC3 D03-1: files inside documents/ and photos/ that are links to the database, its journal and device_id (absolute and relative) are never offered or deleted, and the targets stay', () async {
      final folder = inApp('documents/${newId()}');
      Directory(folder).createSync(recursive: true);
      final links = [
        Link(p.join(folder, '${newId()}.pdf'))
          ..createSync(inApp('wildlife_plan_tracker.sqlite')),
        Link(p.join(folder, 'wildlife_plan_tracker.sqlite'))
          ..createSync('../../wildlife_plan_tracker.sqlite'),
        Link(p.join(folder, 'device_id'))..createSync('../../device_id'),
        Link(inApp('photos/${newId()}/display/${newId()}.jpg'))..createSync(
          inApp('wildlife_plan_tracker.sqlite-journal'),
          recursive: true,
        ),
        // The kept document, through a link under another property.
        Link(inApp('documents/${newId()}/${kept.id}.pdf'))
          ..createSync(inApp(kept.fileKey!.relativePath), recursive: true),
      ];

      final result = await run();

      // Only the kept document's real copy is offered (and kept).
      expect(result.seen, [kept.fileKey!.relativePath]);
      expect(result.deleted, isEmpty);
      for (final link in links) {
        expect(link.existsSync(), isTrue, reason: link.path);
      }
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: folders inside that are links to the app folder, its parent or elsewhere are never entered', () async {
      final links = [
        Link(inApp('documents/${newId()}'))..createSync(app.path),
        Link(inApp('documents/${newId()}'))..createSync('../..'),
        Link(inApp('photos/${newId()}'))
          ..createSync(base.path, recursive: true),
        Link(inApp('photos/$propertyId/display'))
          ..createSync(elsewhere.path, recursive: true),
      ];
      final strayPath = stray('photos/$propertyId/${newId()}.jpg');

      final result = await run();

      expect(result.seen.toSet(), {strayPath, kept.fileKey!.relativePath});
      expect(result.deleted, [strayPath]);
      for (final link in links) {
        expect(link.existsSync(), isTrue, reason: link.path);
      }
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: a hard link to the database inside documents/ is only a second name: deleting that name leaves the database whole', () async {
      final hard = inApp('documents/${newId()}/${newId()}.pdf');
      Directory(p.dirname(hard)).createSync(recursive: true);
      final made = await Process.run('ln', [
        inApp('wildlife_plan_tracker.sqlite'),
        hard,
      ]);
      if (made.exitCode != 0) {
        markTestSkipped('ln is not available: ${made.stderr}');
        return;
      }

      final result = await run();

      // An unnamed, old regular file under documents/: its name goes, and
      // the database keeps its own name and contents.
      expect(result.deleted, [
        p.posix.joinAll(p.split(p.relative(hard, from: app.path))),
      ]);
      expectSentinelsIntact();
    });
  });

  group('QA S03-23 AC3 D03-1: the folder changes between the listing and the delete', () {
    test('QA S03-23 AC3 D03-1: photos/ swapped for a link to the app folder after the listing: a listed photos/wildlife_plan_tracker.sqlite does not take the database with it', () async {
      final listed = stray('photos/wildlife_plan_tracker.sqlite');
      final listedDeviceId = stray('photos/device_id');
      var swapped = false;

      final result = await run((path) {
        if (swapped) return;
        swapped = true;
        Directory(inApp('photos')).renameSync(p.join(base.path, 'photos.real'));
        Link(inApp('photos')).createSync(app.path);
      });

      expect(result.seen, containsAll([listed, listedDeviceId]));
      expect(result.deleted.where((d) => d.startsWith('photos/')), isEmpty);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: a property folder swapped for a relative link to the app folder after the listing: a listed device_id in it does not take the real one', () async {
      final folder = 'documents/${newId()}';
      final listed = stray('$folder/device_id');

      final result = await run((path) {
        if (path != listed) return;
        Directory(inApp(folder)).renameSync(p.join(base.path, 'moved'));
        Link(inApp(folder)).createSync('..');
      });

      expect(result.deleted, isEmpty);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: a property folder swapped for a link to another property\'s folder inside documents/ after the listing: the kept document of the same name stays (the resolved path must equal the listed one, not only lie inside)', () async {
      final folder = 'documents/${newId()}';
      final listed = stray('$folder/${kept.id}.pdf');

      final result = await run((path) {
        if (path != listed) return;
        Directory(inApp(folder)).renameSync(p.join(base.path, 'moved'));
        Link(inApp(folder)).createSync(inApp('documents/$propertyId'));
      });

      expect(result.seen, contains(listed));
      expect(result.deleted, isEmpty);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: a listed file replaced by a link to the database after the listing is not deleted, and neither is the database', () async {
      final listed = stray('documents/${newId()}/${newId()}.pdf');

      final result = await run((path) {
        if (path != listed) return;
        File(inApp(listed)).deleteSync();
        Link(inApp(listed)).createSync(inApp('wildlife_plan_tracker.sqlite'));
      });

      expect(result.deleted, isEmpty);
      expect(Link(inApp(listed)).existsSync(), isTrue);
      expectSentinelsIntact();
    });

    test('QA S03-23 AC3 D03-1: a listed folder replaced by a plain file after the listing: that file is skipped, the error is caught, and the next file is still swept', () async {
      final folder = 'documents/${newId()}';
      final listed = stray('$folder/${newId()}.pdf');
      final next = stray('photos/${newId()}/${newId()}.jpg');

      final result = await run((path) {
        if (path != listed) return;
        Directory(inApp(folder)).renameSync(p.join(base.path, 'moved'));
        File(inApp(folder)).writeAsStringSync('now a file');
      });

      expect(result.deleted, [next]);
      expect(File(inApp(folder)).readAsStringSync(), 'now a file');
      expectSentinelsIntact();
    });
  });

  group('QA S03-23 AC3 D03-1: the app folder reached another way still sweeps', () {
    final ways = <String, String Function()>{
      'an absolute link (as /data/user/0 on Android)': () =>
          (Link(p.join(base.path, 'user0'))..createSync(app.path)).path,
      'a relative link': () =>
          (Link(p.join(base.path, 'rel'))..createSync('app')).path,
      'two links in a row': () {
        final first = Link(p.join(base.path, 'one'))..createSync(app.path);
        return (Link(p.join(base.path, 'two'))..createSync(first.path)).path;
      },
      'a link to its parent, then the folder name': () => p.join(
        (Link(p.join(elsewhere.path, 'up'))..createSync(base.path)).path,
        'app',
      ),
      'a path with ".." in it': () =>
          p.join(app.path, '..', 'elsewhere', '..', 'app'),
      'a path with "." and a trailing separator': () =>
          '${p.join(base.path, '.', 'app')}${p.separator}',
    };
    for (final MapEntry(key: way, value: path) in ways.entries) {
      test(
        'QA S03-23 AC3 D03-1: the app folder through $way: an old stray in each folder is deleted, named by its path under the app folder, and nothing else',
        () async {
          final strays = [
            stray('documents/${newId()}/${newId()}.pdf'),
            stray('photos/${newId()}/display/${newId()}.jpg'),
          ];
          final viaPath = path();
          final viaStore = LocalFileStore(() async => Directory(viaPath));
          final rule = await sweep.rule();

          final deleted = await viaStore.sweep(
            (f) => rule.removes(f.relativePath, f.modified),
          );

          expect(deleted.toSet(), strays.toSet());
          for (final path in strays) {
            expect(File(inApp(path)).existsSync(), isFalse);
          }
          expectSentinelsIntact();
        },
      );
    }

    test('QA S03-23 AC3 D03-1: an app folder that doesn\'t exist sweeps nothing and doesn\'t throw', () async {
      final missing = LocalFileStore(
        () async => Directory(p.join(base.path, 'missing')),
      );
      expect(await missing.sweep((_) => true), isEmpty);
      expectSentinelsIntact();
    });
  });

  group('QA S03-23 AC3 D03-1: names with dots', () {
    test('QA S03-23 AC3 D03-1: files and folders named "..x", "...", "a..b" or with backslashes and newlines are offered by their real path and deleted where they are, and nothing outside goes', () async {
      final names = [
        'documents/$propertyId/..pdf',
        'documents/$propertyId/...',
        'documents/$propertyId/a..b.pdf',
        'documents/..x/a.pdf',
        'documents/.../wildlife_plan_tracker.sqlite',
        'documents/$propertyId/..\\..\\wildlife_plan_tracker.sqlite',
        'photos/${newId()}/..device_id',
        'photos/${newId()}/a\nb.jpg',
      ];
      for (final name in names) {
        stray(name);
      }

      final result = await run();

      expect(result.seen.toSet(), {...names, kept.fileKey!.relativePath});
      expect(result.deleted.toSet(), names.toSet());
      for (final name in names) {
        expect(File(inApp(name)).existsSync(), isFalse, reason: name);
      }
      expectSentinelsIntact();
    });
  });

  group(
    'QA S03-23 AC3: release through the single write path, then the sweep',
    () {
      Future<Document> attach(String versionId, String name) async {
        final id = newId();
        final row = await data.documents.add(
          id: id,
          propertyId: propertyId,
          kind: DocumentKind.planSource,
          fileName: name,
          localPath: 'documents/$propertyId/$id.pdf',
          mimeType: 'application/pdf',
        );
        await data.planDocuments.link(versionId, [row.id]);
        // A brand-new copy: a released plan file goes whatever its age.
        File(inApp(row.fileKey!.relativePath))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(name)
          ..setLastModifiedSync(now);
        return row;
      }

      test('QA S03-23 AC3: release() (now through RowWriter) stamps the row deleted and returns it as it was; the sweep then deletes its copy, even a new one, and keeps the linked plan file and the deleted receipt', () async {
        final version = await data.activePlan(propertyId);
        final staying = await attach(version.id, 'Plan.pdf');
        final leaving = await attach(version.id, 'Old plan.pdf');
        await data.documents.softDelete(kept.id); // a deleted receipt (Q63)
        // Updated at the merge with S03-18 (2026-12-02): its AC12 sweeps a
        // receipt's file 30 days after the row is deleted, so the receipt is
        // deleted 29 days before the sweep, inside Q63's 30 days, to stay.
        await data.db.customStatement(
          'UPDATE documents SET deleted_at = ? WHERE id = ?',
          [now.subtract(const Duration(days: 29)).toIso8601String(), kept.id],
        );

        // Still linked: release does nothing.
        expect(await data.planDocuments.release(leaving.id), isNull);
        await data.planDocuments.unlink(version.id, leaving.id);
        final released = await data.planDocuments.release(leaving.id);

        expect(released?.id, leaving.id);
        expect(released?.deletedAt, isNull, reason: 'the row as it was');
        final stored = await data.documents.allIncludingDeleted();
        final row = stored.singleWhere((d) => d.id == leaving.id);
        expect(row.deletedAt, isNotNull);
        expect(row.updatedAt, row.deletedAt);
        expect(row.updatedBy, isNotEmpty);
        // Released once only.
        expect(await data.planDocuments.release(leaving.id), isNull);

        final result = await run();

        expect(result.deleted, [leaving.fileKey!.relativePath]);
        expect(File(inApp(staying.fileKey!.relativePath)).existsSync(), isTrue);
        expectSentinelsIntact();
      });

      test('QA S03-23 AC3: a plan file unlinked from an edit draft but still linked by the active version is not released, and the sweep keeps it', () async {
        final version = await data.activePlan(propertyId);
        final file = await attach(version.id, 'Plan.pdf');
        final edit = await data.plans.startEdit(propertyId);
        await data.planDocuments.unlink(edit.id, file.id);

        expect(await data.planDocuments.release(file.id), isNull);
        final result = await run();

        expect(result.deleted, isEmpty);
        expect(File(inApp(file.fileKey!.relativePath)).existsSync(), isTrue);
        expectSentinelsIntact();
      });
    },
  );
}
