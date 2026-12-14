// QA for documents.size_bytes' tolerant read (S07-17): raw values beyond
// AC1's five, as SQLite keeps them, through every documents read, the
// content hash backfill's and the sweep's reads, and the report's.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import 'data_test_helpers.dart';

void main() {
  late TestData data;
  late Property property;

  setUp(() async {
    data = TestData();
    data.stamps.now = DateTime.utc(2026, 9, 1, 12);
    property = await data.property();
  });
  tearDown(() => data.close());

  group('QA S07-17 (round 2)', () {
    // Written raw; what SQLite stores (INTEGER affinity) and what the app
    // must read: the bytes only for a whole number of zero or more.
    final cases = <(String, Object?, String, int?)>[
      ("' 12 ' (text a number with spaces)", ' 12 ', 'integer', 12),
      ("'0x10'", '0x10', 'text', null),
      ("'-0'", '-0', 'integer', 0),
      ('-0.0', -0.0, 'integer', 0),
      ("'Infinity'", 'Infinity', 'text', null),
      ('1e20 (a REAL past 2^63)', 1e20, 'real', null),
      ('-9223372036854775808', -9223372036854775808, 'integer', null),
      (
        '9223372036854775807',
        9223372036854775807,
        'integer',
        9223372036854775807,
      ),
      ('NaN (bound as NULL)', double.nan, 'null', null),
      ('an empty blob', Uint8List(0), 'blob', null),
      ("'12abc'", '12abc', 'text', null),
      ("'١٢' (Arabic-Indic digits)", '١٢', 'text', null),
    ];

    test('QA S07-17 AC1, AC2 (round 2): more raw values through getById, '
        'watchForProperty, withoutContentHash (the backfill\'s read), '
        "allIncludingDeleted (the sweep's), documentsFor and an entry's "
        'items: each reads as its bytes or null, the rest of the row intact, '
        'the stored value never rewritten', () async {
      final draft = await data.plans.getOrCreateDraft(property.id);
      final entry = await data.entries.add(
        EntryFields(
          propertyId: property.id,
          activity: Activity.habitatControl,
          startDate: DateTime.utc(2026, 8, 12),
          description: 'Feed',
        ),
      );
      for (final (label, stored, type, reads) in cases) {
        final document = await data.documents.add(
          id: newId(),
          propertyId: property.id,
          kind: DocumentKind.receipt,
          fileName: 'Receipt.pdf',
          localPath: 'unused',
          mimeType: 'application/pdf',
          sizeBytes: 1,
        );
        await data.planDocuments.link(draft.id, [document.id]);
        await data.db.customStatement(
          'UPDATE documents SET size_bytes = ?, log_entry_id = ? WHERE id = ?',
          [stored, entry.id, document.id],
        );
        data.db.markTablesUpdated([data.db.documents]);
        Future<(String, Object?)> raw() async {
          final row = await data.db
              .customSelect(
                'SELECT typeof(size_bytes) AS t, size_bytes AS v '
                'FROM documents WHERE id = ?',
                variables: [Variable<String>(document.id)],
              )
              .getSingle();
          return (row.read<String>('t'), row.data['v']);
        }

        final (storedType, storedValue) = await raw();
        expect(storedType, type, reason: label);
        final expected = document.copyWith(
          sizeBytes: Value(reads),
          logEntryId: Value(entry.id),
        );
        Document? find(Iterable<Document> rows) =>
            rows.where((d) => d.id == document.id).singleOrNull;
        expect(
          await data.documents.getById(document.id),
          expected,
          reason: label,
        );
        expect(
          find(await data.documents.watchForProperty(property.id).first),
          expected,
          reason: label,
        );
        expect(
          find(await data.documents.allIncludingDeleted()),
          expected,
          reason: label,
        );
        expect(
          find(await data.planDocuments.documentsFor(draft.id)),
          expected,
          reason: label,
        );
        expect(
          (await data.documents.watchItemsForEntry(entry.id).first)
              .singleWhere((i) => i.id == document.id)
              .sizeBytes,
          reads,
          reason: label,
        );
        // No content hash yet: the backfill's read.
        await data.db.customStatement(
          'UPDATE documents SET content_hash = NULL WHERE id = ?',
          [document.id],
        );
        expect(
          find(await data.documents.withoutContentHash()),
          expected.copyWith(contentHash: const Value(null)),
          reason: label,
        );
        final (afterType, afterValue) = await raw();
        expect(afterType, storedType, reason: label);
        expect(afterValue, equals(storedValue), reason: label);
      }
    });
  });
}
