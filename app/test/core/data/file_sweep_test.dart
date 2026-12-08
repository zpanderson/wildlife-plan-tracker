// S03-23 AC3: the start-up sweep of stored files, on real files.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart'
    show deletedFileRetention;
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';

import '../../support/report_rows.dart';
import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Directory root;
  late LocalFileStore store;
  late FileSweep sweep;
  late Property property;
  late PlanVersion draft;
  final now = DateTime.utc(2026, 11, 30, 12);
  final old = now.subtract(const Duration(days: 2));
  final recent = now.subtract(const Duration(hours: 2));

  setUp(() async {
    data = TestData();
    root = await Directory.systemTemp.createTemp('file_sweep_test');
    store = LocalFileStore(() async => root);
    sweep = FileSweep(
      store: store,
      documents: data.documents,
      planDocuments: data.planDocuments,
      clock: () => now,
    );
    property = await data.property();
    draft = await data.plans.getOrCreateDraft(property.id);
  });
  tearDown(() async {
    await data.close();
    await root.delete(recursive: true);
  });

  File onDisk(String relativePath) =>
      File(p.joinAll([root.path, ...p.posix.split(relativePath)]));

  /// Writes a file at [relativePath], last modified at [modified].
  File put(String relativePath, DateTime modified) {
    final file = onDisk(relativePath)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(relativePath);
    file.setLastModifiedSync(modified);
    return file;
  }

  /// A document row of [kind] and its copy, modified at [modified].
  Future<Document> document(
    DocumentKind kind, {
    required DateTime modified,
    String name = 'Plan.pdf',
  }) async {
    final row = await data.documents.add(
      id: newId(),
      propertyId: property.id,
      kind: kind,
      fileName: name,
      localPath: 'unused',
      mimeType: 'application/pdf',
    );
    put(row.fileKey!.relativePath, modified);
    return row;
  }

  bool exists(Document row) => onDisk(row.fileKey!.relativePath).existsSync();

  test('S03-23 AC3: a file no row names is deleted when older than a day, and kept when newer', () async {
    final stray = 'documents/${property.id}/${newId()}.pdf';
    final fresh = 'documents/${property.id}/${newId()}.pdf';
    final photo = 'photos/${property.id}/display/${newId()}.jpg';
    final odd = 'documents/${property.id}/notes.txt';
    final elsewhere = 'documents/${newId()}/${newId()}.jpg';
    put(stray, old);
    put(fresh, recent);
    put(photo, old);
    put(odd, old);
    put(elsewhere, old);

    final deleted = await sweep.run();

    expect(deleted, unorderedEquals([stray, photo, odd, elsewhere]));
    expect(onDisk(stray).existsSync(), isFalse);
    expect(onDisk(fresh).existsSync(), isTrue);
  });

  test('S03-23 AC3: a file a row names is kept however old, whether the row is deleted or not (Q63)', () async {
    final live = await document(DocumentKind.planSource, modified: old);
    await data.planDocuments.link(draft.id, [live.id]);
    final unlinked = await document(DocumentKind.planSource, modified: old);
    final receipt = await document(DocumentKind.receipt, modified: old);
    final letter = await document(DocumentKind.letter, modified: old);
    final other = await document(DocumentKind.other, modified: old);
    // Deleted within the 30 days S03-18 AC12 keeps their files for (Q63);
    // the files themselves are old.
    data.stamps.now = now.subtract(const Duration(days: 29));
    for (final row in [receipt, letter, other]) {
      await data.documents.softDelete(row.id);
    }

    expect(await sweep.run(), isEmpty);
    for (final row in [live, unlinked, receipt, letter, other]) {
      expect(exists(row), isTrue, reason: row.kind.name);
    }
  });

  test('S03-18 AC12: a receipt, letter or other document deleted more than 30 days ago loses its file; its row stays', () async {
    final rows = [
      for (final kind in [
        DocumentKind.receipt,
        DocumentKind.letter,
        DocumentKind.other,
      ])
        await document(kind, modified: old),
    ];
    data.stamps.now = now.subtract(const Duration(days: 31));
    for (final row in rows) {
      await data.documents.softDelete(row.id);
    }
    expect(
      await sweep.run(),
      unorderedEquals([for (final row in rows) row.fileKey!.relativePath]),
    );
    expect(await data.documents.allIncludingDeleted(), hasLength(3));
  });

  test('S03-23 AC3: a plan file whose row is deleted and linked by no version is deleted, however new', () async {
    final released = await document(DocumentKind.planSource, modified: now);
    await data.planDocuments.link(draft.id, [released.id]);
    await data.planDocuments.unlink(draft.id, released.id);
    // As S02-5's release does, with the after-commit delete missed.
    await data.documents.softDelete(released.id);

    expect(await sweep.run(), [released.fileKey!.relativePath]);
    expect(exists(released), isFalse);
  });

  test('S03-23 AC3: a deleted plan file still linked by a live version is kept; a link from a deleted draft keeps nothing', () async {
    final plan = await data.activePlan((await data.property('Second')).id);
    final kept = await data.documents.add(
      id: newId(),
      propertyId: plan.propertyId,
      kind: DocumentKind.planSource,
      fileName: 'Kept.pdf',
      localPath: 'unused',
    );
    put(kept.fileKey!.relativePath, old);
    await data.planDocuments.link(plan.id, [kept.id]);
    await data.documents.softDelete(kept.id);

    final dropped = await document(DocumentKind.planSource, modified: recent);
    await data.planDocuments.link(draft.id, [dropped.id]);
    await data.documents.softDelete(dropped.id);
    await data.plans.discardDraft(draft.id);

    expect(await sweep.run(), [dropped.fileKey!.relativePath]);
    expect(exists(kept), isTrue);
    expect(exists(dropped), isFalse);
  });

  test('S03-23 AC3: nothing outside documents/ and photos/ is touched, links are never followed, and a row\'s stored path is never used', () async {
    final outside = await Directory.systemTemp.createTemp('file_sweep_out');
    addTearDown(() => outside.delete(recursive: true));
    final target = File(p.join(outside.path, 'target.pdf'))
      ..writeAsStringSync('keep');
    target.setLastModifiedSync(old);
    final link = Link(p.join(root.path, 'documents', property.id, 'link.pdf'))
      ..createSync(target.path, recursive: true);
    final kept = [
      put('wildlife_plan_tracker.sqlite', old),
      put('wildlife_plan_tracker.sqlite-journal', old),
      put('wildlife_plan_tracker.v2.bak', old),
      put('device_id', old),
      put('shared_prefs/x.xml', old),
      put('app_flutter_other/y.pdf', old),
    ];
    // A deleted plan row naming files outside its own path.
    for (final path in [
      '../shared_prefs/x.xml',
      'wildlife_plan_tracker.sqlite',
      target.path,
    ]) {
      final row = await data.documents.add(
        id: newId(),
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan.pdf',
        localPath: path,
      );
      await data.documents.softDelete(row.id);
    }

    expect(await sweep.run(), isEmpty);
    for (final file in kept) {
      expect(file.existsSync(), isTrue, reason: file.path);
    }
    expect(target.existsSync(), isTrue);
    expect(link.existsSync(), isTrue);
  });

  test('S03-23 AC3: a row whose ids aren\'t UUIDs names no file and doesn\'t stop the sweep', () async {
    await data.db.customStatement(
      'INSERT INTO documents (id, created_at, created_by, updated_at, '
      'updated_by, property_id, kind, file_name, local_path) VALUES '
      "('document-1', '2026-01-01T00:00:00.000Z', 'u', "
      "'2026-01-01T00:00:00.000Z', 'u', ?, 'planSource', 'Plan.pdf', "
      "'documents/x/document-1.pdf')",
      [property.id],
    );
    final stray = 'documents/${property.id}/${newId()}.pdf';
    put(stray, old);
    expect(await sweep.run(), [stray]);
  });

  group('S06-1 AC7: built reports under reports/', () {
    String reportPath(String id) => 'reports/${property.id}/$id.pdf';

    test('S06-1 AC7: a file under reports/ that no row names is swept after '
        'the grace period, and kept before it', () async {
      final stray = reportPath(newId());
      final fresh = reportPath(newId());
      put(stray, old);
      put(fresh, recent);
      expect(await sweep.run(), [stray]);
      expect(onDisk(stray).existsSync(), isFalse);
      expect(onDisk(fresh).existsSync(), isTrue);
    });

    test("S06-1 AC7: a live report's file is kept however old; a "
        "soft-deleted report's file is kept for exactly 30 days and swept "
        'after (deletedFileRetention), and its row stays', () async {
      final live = newId();
      final thirty = newId();
      final past = newId();
      final at30 = now.subtract(deletedFileRetention);
      final after30 = at30.subtract(const Duration(milliseconds: 1));
      await insertReportRow(data.db, id: live, propertyId: property.id);
      await insertReportRow(
        data.db,
        id: thirty,
        propertyId: property.id,
        deletedAt: at30.toIso8601String(),
      );
      await insertReportRow(
        data.db,
        id: past,
        propertyId: property.id,
        deletedAt: after30.toIso8601String(),
      );
      for (final id in [live, thirty, past]) {
        put(reportPath(id), DateTime.utc(2025));
      }

      expect(await sweep.run(), [reportPath(past)]);
      expect(onDisk(reportPath(live)).existsSync(), isTrue);
      expect(onDisk(reportPath(thirty)).existsSync(), isTrue);
      expect(onDisk(reportPath(past)).existsSync(), isFalse);
      expect(
        await data.db
            .customSelect('SELECT id FROM reports ORDER BY id')
            .map((r) => r.read<String>('id'))
            .get(),
        ([live, thirty, past]..sort()),
      );
    });

    test("S06-1 AC7: a report's file_states row is brought in line with "
        'the files there: an original swept or missing is no longer '
        'claimed', () async {
      final kept = newId();
      final gone = newId();
      for (final id in [kept, gone]) {
        await insertReportRow(data.db, id: id, propertyId: property.id);
        await data.db.customStatement(
          'INSERT INTO file_states (id, created_at, created_by, updated_at, '
          'updated_by, file_id, kind, has_original, has_display, '
          "upload_state) VALUES (?, ?, 'u', ?, 'u', ?, 'report', 1, 0, "
          "'queued')",
          [newId(), reportRowTime, reportRowTime, id],
        );
      }
      put(reportPath(kept), old);

      await sweep.run();
      final states = {
        for (final row
            in await data.db
                .customSelect(
                  'SELECT file_id, has_original, upload_state FROM file_states',
                )
                .get())
          row.read<String>('file_id'): (
            row.read<bool>('has_original'),
            row.readNullable<String>('upload_state'),
          ),
      };
      expect(states, {kept: (true, 'queued'), gone: (false, null)});
    });
  });
}
