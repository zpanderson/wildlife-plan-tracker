// QA round 12b, S03-18 on the Entry screen and the entry form: a kind
// change and a removal on the Entry screen are saved at once; a receipt
// photo never counts toward the entry's photos or its photo limit, and
// photos never count toward the 10 receipts (Q64); a receipt removed on
// the form frees its place; Discard while Save waits (D03-170); Property
// details' "Documents" at 320 dp with large text.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/widgets/documents_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

Future<(PhotoTestApp, Property, String)> ranch() async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
  );
  return (photos, property, practices.first.practiceKey);
}

DocumentRepository documentsOf(PhotoTestApp photos) => DocumentRepository(
  photos.db,
  clock: photos.app.clock,
  currentUserId: () async => 'local:test-user',
);

PreparedDocument receipt(String propertyId, {String name = 'Feed.pdf'}) =>
    PreparedDocument(
      id: newId(),
      propertyId: propertyId,
      kind: DocumentKind.receipt,
      fileName: name,
      mimeType: name.endsWith('.jpg') ? 'image/jpeg' : 'application/pdf',
      sizeBytes: 1200000,
      contentHash: null,
    );

Future<void> openMenu(WidgetTester tester, String documentId) async {
  final menu = find.descendant(
    of: find.byKey(ValueKey('document-$documentId')),
    matching: find.byTooltip('File options'),
  );
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<Document> rowOf(PhotoTestApp photos, String id) => (photos.db.select(
  photos.db.documents,
)..where((d) => d.id.equals(id))).getSingle();

void main() {
  testWidgets(
    'QA S03-18 AC3, AC5: on the Entry screen a kind is saved at once, '
    'stamped; "Remove" asks, then soft-deletes at once; the entry itself '
    'is untouched; with none left the section goes',
    (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final row = (await documentsOf(photos).addAttached(
        [receipt(property.id, name: 'Contract.pdf')],
        propertyId: property.id,
        entryId: entry.id,
      )).single;
      photos.app.now = photos.app.now.add(const Duration(minutes: 5));
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));

      await openMenu(tester, row.id);
      await tester.tap(find.text('Letter or correspondence').last);
      await tester.pumpAndSettle();
      final changed = await rowOf(photos, row.id);
      expect(changed.kind, DocumentKind.letter);
      expect(changed.updatedAt, photos.app.now);
      expect(find.text('Letter or correspondence · 1.2 MB'), findsOneWidget);

      await openMenu(tester, row.id);
      await tester.tap(find.text('Remove').last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('It will be removed from this entry.'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      expect((await rowOf(photos, row.id)).deletedAt, isNotNull);
      expect(
        find.byKey(const ValueKey('documents-Receipts and documents')),
        findsNothing,
      );
      final stored = (await photos.app.entries.getEntry(entry.id))!;
      expect(stored.updatedAt, entry.updatedAt);
      expect(stored.deletedAt, isNull);
    },
  );

  testWidgets(
    'QA S03-18 AC4 (Q64): an entry with 20 photos still takes receipts, and '
    'one with 10 receipts still takes photos',
    (tester) async {
      final (photos, property, _) = await ranch();
      final full = await photos.entry(property.id, text: 'Full of photos');
      await photos.onEntry(property.id, full.id, [
        for (var i = 0; i < 20; i++) preparedPhoto(property.id),
      ]);
      final receipts = await photos.entry(property.id, text: 'Receipts');
      await documentsOf(photos).addAttached(
        [for (var i = 0; i < 10; i++) receipt(property.id, name: 'R$i.pdf')],
        propertyId: property.id,
        entryId: receipts.id,
      );
      await photos.pump(tester);

      await pushTo(tester, AppRoutes.editEntry(full.id));
      photos.app.picker.nextFiles = [pickedFile('Contract.pdf')];
      await tapButton(tester, 'Attach files');
      expect(find.text('Contract.pdf'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      final onFull = (await photos.db.select(photos.db.documents).get()).where(
        (d) => d.logEntryId == full.id,
      );
      expect(onFull.map((d) => d.fileName), ['Contract.pdf']);

      await goTo(tester, AppRoutes.home);
      await pushTo(tester, AppRoutes.editEntry(receipts.id));
      photos.galleryGives(['a.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      expect(photos.source.galleryLimits.last, 20);
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      expect(await photos.rowsOfEntry(receipts.id), hasLength(1));
    },
  );

  testWidgets(
    'QA S03-18 AC4: with 10 receipts, removing one on the form frees its '
    'place for a new one, and Save stores 10',
    (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final rows = await documentsOf(photos).addAttached(
        [for (var i = 0; i < 10; i++) receipt(property.id, name: 'R$i.pdf')],
        propertyId: property.id,
        entryId: entry.id,
      );
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      photos.app.picker.nextFiles = [pickedFile('Eleventh.pdf')];
      await tapButton(tester, 'Attach files');
      expect(
        find.text('An entry can have up to 10 receipts and documents.'),
        findsOneWidget,
      );
      expect(find.text('Eleventh.pdf'), findsNothing);

      await openMenu(tester, rows.first.id);
      await tester.tap(find.text('Remove').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      photos.app.picker.nextFiles = [pickedFile('Eleventh.pdf')];
      await tapButton(tester, 'Attach files');
      expect(find.text('Eleventh.pdf'), findsOneWidget);
      expect(find.byType(DocumentRow), findsNWidgets(10));
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      final live = (await photos.db.select(photos.db.documents).get()).where(
        (d) => d.deletedAt == null,
      );
      expect(live, hasLength(10));
      expect(live.map((d) => d.fileName), contains('Eleventh.pdf'));
      expect(live.map((d) => d.id), isNot(contains(rows.first.id)));
    },
  );

  testWidgets(
    'QA S03-18 AC8 (D03-170): Discard while Save waits for a photo never '
    'leaves a saved receipt whose copy was discarded',
    (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      photos.app.picker.nextFiles = [pickedFile('Feed store.pdf')];
      await tapButton(tester, 'Attach files');
      photos.intake.hold = Completer<void>();
      photos.galleryGives(['a.jpg']);
      final button = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await frames(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await frames(tester);
      await tester.pageBack();
      await frames(tester);
      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Discard'),
          ),
        );
        await frames(tester);
      }
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      final saved = await photos.db.select(photos.db.documents).get();
      final discarded = {for (final d in photos.attachments.discarded) d.id};
      expect([
        for (final row in saved)
          if (discarded.contains(row.id)) row.fileName,
      ], isEmpty);
    },
    // D03-170: the receipt is saved with the entry after Discard deleted
    // its copy.
    skip: false,
  );

  for (final (name, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets(
      'QA S03-18 AC13: Property details\' "Documents" at 320 dp with 2.0x '
      'text in the $name theme: no overflow, guidelines met, the menu and '
      'the remove dialog whole',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (photos, property, _) = await ranch();
        final row = (await documentsOf(photos).addAttached([
          PreparedDocument(
            id: newId(),
            propertyId: property.id,
            kind: DocumentKind.letter,
            fileName:
                'Letter from the Llano County appraisal district about '
                'the 2026 wildlife valuation.pdf',
            mimeType: 'application/pdf',
            sizeBytes: 1200000,
            contentHash: null,
          ),
        ], propertyId: property.id)).single;
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.propertyDetails(property.id));
        final section = find.byKey(const ValueKey('documents-Documents'));
        await tester.dragUntilVisible(
          section,
          find.byType(Scrollable).first,
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectGuidelines(tester, 'Property documents 320 dp ($name)');
        await openMenu(tester, row.id);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('It will be removed from Home Ranch.'),
          ),
          findsOneWidget,
        );
      },
      // D03-174: "Remove <name>?" overflows with a long name at 2.0x.
      skip: false,
    );
  }
}

Future<void> frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
