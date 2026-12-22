// S04-34 AC3 and AC5: the entry form's Save when linking its features is
// refused, and a document's kind or "Remove" on the Entry screen and
// Property details when the write fails. Fake repositories that throw.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/document_providers.dart'
    show attachmentServiceProvider;
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart'
    show photoIntakeProvider;
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/plan_edit_helpers.dart' show useTallScreen;
import '../../support/property_helpers.dart';
import '../properties/property_documents_test.dart'
    show documentsSection, letter;
import 'entry_documents_test.dart' show documentsOf, receipt, ranch;
import 'map_location_test.dart' show fieldText;

/// The errors a refused or failed write gives.
final _refusals = <(String, Object Function())>[
  ('an Exception', () => Exception('disk full')),
  ('an ArgumentError', () => ArgumentError('refused')),
  ('a StateError', () => StateError('gone')),
];

/// Links that refuse, as a feature deleted or moved by another phone
/// would make them.
class _RefusingLinks extends EntryFeatureRepository {
  _RefusingLinks(super.db, {required super.clock, required this.error})
    : super(currentUserId: () async => 'local:test-user');

  final Object error;
  var calls = 0;

  @override
  Future<void> setFeatures(String entryId, Iterable<String> featureIds) async {
    calls++;
    throw error;
  }
}

/// Documents whose kind and removal can't be written.
class _RefusingDocuments extends DocumentRepository {
  _RefusingDocuments(super.db, {required super.clock, required this.error})
    : super(currentUserId: () async => 'local:test-user');

  final Object error;
  final writes = <String>[];

  @override
  Future<Document?> setKind(String id, DocumentKind kind) async {
    writes.add('kind');
    throw error;
  }

  @override
  Future<void> softDelete(String id) async {
    writes.add('remove');
    throw error;
  }
}

/// [photos] pumped as [PhotoTestApp.pump] does, with [extra] overrides.
Future<void> _pump(
  WidgetTester tester,
  PhotoTestApp photos,
  List<Override> extra,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...photos.app.overrides,
        ...mapOverrides(
          tiles: photos.map.tiles,
          surface: photos.map.surface,
          location: photos.map.location,
        ),
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(photos.attachments),
        ...extra,
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens [documentId]'s "File options" and taps [label].
Future<void> _fileOption(
  WidgetTester tester,
  String documentId,
  String label,
) async {
  final menu = find.descendant(
    of: find.byKey(ValueKey('document-$documentId')),
    matching: find.byTooltip('File options'),
  );
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// The row of [documentId] shows [kind] ("Receipt · 1.2 MB").
Finder _rowSays(String documentId, String text) => find.descendant(
  of: find.byKey(ValueKey('document-$documentId')),
  matching: find.textContaining(text),
);

Finder get _changeFailed =>
    find.widgetWithText(SnackBar, photoChangeFailedMessage);

void main() {
  group('S04-34 AC3: the entry form\'s Save when its links are refused', () {
    for (final (name, error) in _refusals.skip(1)) {
      testWidgets('S04-34 AC3: when setFeatures refuses with $name, "The '
          'entry couldn\'t be saved." shows, nothing is thrown, nothing is '
          'stored, and the form stays open with its values', (tester) async {
        final (photos, property, key) = await ranch();
        final feeder = await photos.map.feeder(property.id, 'Feeder 4');
        final links = _RefusingLinks(
          photos.db,
          clock: photos.app.clock,
          error: error(),
        );
        useTallScreen(tester);
        await _pump(tester, photos, [
          entryFeatureRepositoryProvider.overrideWithValue(links),
        ]);
        await pushTo(
          tester,
          AppRoutes.logPractice(
            key,
            propertyId: property.id,
            mapFeatureId: feeder.id,
          ),
        );
        expect(fieldText('Feeder 4'), findsOneWidget);
        final notes = find.widgetWithText(TextFormField, 'Notes');
        await tester.ensureVisible(notes);
        await tester.enterText(notes, 'Filled both feeders');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        expect(links.calls, 1);
        expect(tester.takeException(), isNull);
        expect(
          find.widgetWithText(SnackBar, "The entry couldn't be saved."),
          findsOneWidget,
        );
        expect(find.byType(EntryFormScreen), findsOneWidget);
        expect(find.text('Filled both feeders'), findsOneWidget);
        expect(fieldText('Feeder 4'), findsOneWidget);
        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      });
    }
  });

  group('S04-34 AC5: the Entry screen\'s document kind and "Remove"', () {
    for (final (name, error) in _refusals) {
      testWidgets('S04-34 AC5: a kind that fails with $name says "The '
          'change couldn\'t be saved."; the row shows what is stored', (
        tester,
      ) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final row = (await documentsOf(photos).addAttached(
          [receipt(property.id)],
          propertyId: property.id,
          entryId: entry.id,
        )).single;
        final documents = _RefusingDocuments(
          photos.db,
          clock: photos.app.clock,
          error: error(),
        );
        await _pump(tester, photos, [
          documentRepositoryProvider.overrideWithValue(documents),
        ]);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await _fileOption(tester, row.id, 'Other');

        expect(documents.writes, ['kind']);
        expect(tester.takeException(), isNull);
        expect(_changeFailed, findsOneWidget);
        expect(_rowSays(row.id, 'Receipt'), findsOneWidget);
        expect(_rowSays(row.id, 'Other'), findsNothing);
      });

      testWidgets('S04-34 AC5: "Remove" that fails with $name says "The '
          'change couldn\'t be saved."; the row stays listed', (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final row = (await documentsOf(photos).addAttached(
          [receipt(property.id)],
          propertyId: property.id,
          entryId: entry.id,
        )).single;
        final documents = _RefusingDocuments(
          photos.db,
          clock: photos.app.clock,
          error: error(),
        );
        await _pump(tester, photos, [
          documentRepositoryProvider.overrideWithValue(documents),
        ]);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await _fileOption(tester, row.id, 'Remove');
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(documents.writes, ['remove']);
        expect(tester.takeException(), isNull);
        expect(_changeFailed, findsOneWidget);
        expect(find.text('Feed store.pdf'), findsOneWidget);
      });
    }
  });

  group('S04-34 AC5: Property details\' document kind and "Remove"', () {
    Future<(PhotoTestApp, _RefusingDocuments, Document)> open(
      WidgetTester tester,
      Object error,
    ) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Hilltop Ranch');
      final row = (await documentsOf(photos).addAttached([
        letter(property.id, 'Contract.pdf'),
      ], propertyId: property.id)).single;
      final documents = _RefusingDocuments(
        photos.db,
        clock: photos.app.clock,
        error: error,
      );
      useScreenSize(tester);
      await _pump(tester, photos, [
        documentRepositoryProvider.overrideWithValue(documents),
      ]);
      await tapHomeMenu(tester, 'Property details');
      expect(find.byType(PropertyDetailsScreen), findsOneWidget);
      await tester.scrollUntilVisible(documentsSection, 200);
      await tester.pumpAndSettle();
      return (photos, documents, row);
    }

    for (final (name, error) in _refusals) {
      testWidgets('S04-34 AC5: a kind that fails with $name says "The '
          'change couldn\'t be saved."; the row shows what is stored', (
        tester,
      ) async {
        final (_, documents, row) = await open(tester, error());
        await _fileOption(tester, row.id, 'Other');

        expect(documents.writes, ['kind']);
        expect(tester.takeException(), isNull);
        expect(_changeFailed, findsOneWidget);
        expect(_rowSays(row.id, 'Letter or correspondence'), findsOneWidget);
      });

      testWidgets('S04-34 AC5: "Remove" that fails with $name says "The '
          'change couldn\'t be saved."; the row stays listed', (tester) async {
        final (_, documents, row) = await open(tester, error());
        await _fileOption(tester, row.id, 'Remove');
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(documents.writes, ['remove']);
        expect(tester.takeException(), isNull);
        expect(_changeFailed, findsOneWidget);
        expect(find.text('Contract.pdf'), findsOneWidget);
      });
    }
  });
}
