// S03-18 AC9, AC10 and AC13: Property details' "Documents", with fake
// pickers, a fake attachment service and a fake opener.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/widgets/documents_section.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';

import '../../support/photo_widget_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

Finder get documentsSection =>
    find.byKey(const ValueKey('documents-Documents'));

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

PreparedDocument letter(String propertyId, String name) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: DocumentKind.letter,
  fileName: name,
  mimeType: 'application/pdf',
  sizeBytes: 1200000,
  contentHash: null,
);

DocumentRepository documentsOf(PhotoTestApp photos) => DocumentRepository(
  photos.db,
  clock: photos.app.clock,
  currentUserId: () async => 'local:test-user',
);

Future<void> openDetails(WidgetTester tester, PhotoTestApp photos) async {
  useScreenSize(tester);
  await photos.pump(tester);
  await tapHomeMenu(tester, 'Property details');
  expect(find.byType(PropertyDetailsScreen), findsOneWidget);
  await tester.scrollUntilVisible(documentsSection, 200);
  await tester.pumpAndSettle();
}

Future<void> addDocument(WidgetTester tester, String row) async {
  final button = find.widgetWithText(OutlinedButton, 'Add document');
  await tester.scrollUntilVisible(button, 200);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
}

Future<List<Document>> rowsOf(PhotoTestApp photos) =>
    photos.db.select(photos.db.documents).get();

void main() {
  group('S03-18 AC9: "Documents" on Property details', () {
    testWidgets(
      'S03-18 AC9: with none, the section says so; it comes after "Photos on this phone" and before "Saved imagery"',
      (tester) async {
        final photos = PhotoTestApp();
        await photos.map.property('Hilltop Ranch');
        await openDetails(tester, photos);
        expect(find.text('Documents'), findsOneWidget);
        expect(
          find.text(
            'No documents yet. Keep contracts, letters from your appraisal '
            'district or TPWD, and other papers here.',
          ),
          findsOneWidget,
        );
        final saved = find.text('Saved imagery');
        await tester.scrollUntilVisible(saved, 200);
        expect(
          tester.getTopLeft(documentsSection).dy,
          lessThan(tester.getTopLeft(saved).dy),
        );
      },
    );

    testWidgets(
      "S03-18 AC9: lists the property's documents, not entries' receipts or plan files, oldest first",
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Hilltop Ranch');
        final docs = documentsOf(photos);
        await docs.addAttached([
          letter(property.id, 'Contract.pdf'),
        ], propertyId: property.id);
        photos.app.now = photos.app.now.add(const Duration(minutes: 1));
        await docs.addAttached([
          letter(property.id, 'TPWD letter.pdf'),
        ], propertyId: property.id);
        final entry = await photos.entry(property.id);
        await docs.addAttached(
          [letter(property.id, 'Receipt.pdf')],
          propertyId: property.id,
          entryId: entry.id,
        );
        await docs.add(
          propertyId: property.id,
          kind: DocumentKind.planSource,
          fileName: 'Plan.pdf',
          localPath: 'x',
          mimeType: 'application/pdf',
        );
        await openDetails(tester, photos);
        final names = [
          for (final row in tester.widgetList<DocumentRow>(
            find.byType(DocumentRow),
          ))
            row.item.fileName,
        ];
        expect(names, ['Contract.pdf', 'TPWD letter.pdf']);
        expect(
          find.text('Letter or correspondence · 1.2 MB'),
          findsNWidgets(2),
        );
      },
    );

    testWidgets(
      'S03-18 AC9: "Add document" offers "Take photo", "Choose from gallery" and "Choose files"; new documents are letters, saved at once',
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Hilltop Ranch');
        await openDetails(tester, photos);
        final button = find.widgetWithText(OutlinedButton, 'Add document');
        await tester.scrollUntilVisible(button, 200);
        await tester.tap(button);
        await tester.pumpAndSettle();
        for (final row in [
          'Take photo',
          'Choose from gallery',
          'Choose files',
        ]) {
          expect(find.text(row), findsOneWidget, reason: row);
        }
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        photos.app.picker.nextFiles = [pickedFile('Contract.pdf')];
        await addDocument(tester, 'Choose files');
        photos.cameraGives('IMG.jpg');
        await addDocument(tester, 'Take photo');
        final rows = await rowsOf(photos);
        expect(rows, hasLength(2));
        expect(rows.every((r) => r.kind == DocumentKind.letter), isTrue);
        expect(
          rows.every(
            (r) => r.logEntryId == null && r.propertyId == property.id,
          ),
          isTrue,
        );
        expect(find.text('Contract.pdf'), findsOneWidget);
        expect(photos.source.cameraCalls, 1);
      },
    );

    testWidgets(
      'S03-18 AC9: a kind and "Remove" are saved at once; Remove says "It will be removed from Hilltop Ranch."',
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Hilltop Ranch');
        final row = (await documentsOf(photos).addAttached([
          letter(property.id, 'Contract.pdf'),
        ], propertyId: property.id)).single;
        await openDetails(tester, photos);
        final menu = find.descendant(
          of: find.byKey(ValueKey('document-${row.id}')),
          matching: find.byTooltip('File options'),
        );
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Other').last);
        await tester.pumpAndSettle();
        expect((await rowsOf(photos)).single.kind, DocumentKind.other);
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(dialogText('Remove Contract.pdf?'), findsOneWidget);
        expect(
          dialogText('It will be removed from Hilltop Ranch.'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();
        expect((await rowsOf(photos)).single.deletedAt, isNotNull);
        expect(find.text('Contract.pdf'), findsNothing);
      },
    );

    testWidgets('S03-18 AC9: tapping a row opens it through DocumentOpener', (
      tester,
    ) async {
      final photos = PhotoTestApp();
      final property = await photos.map.property('Hilltop Ranch');
      final docs = documentsOf(photos);
      final row = (await docs.addAttached([
        letter(property.id, 'Contract.pdf'),
      ], propertyId: property.id)).single;
      await photos.app.store.save(row.fileKey!, pickedFile('Contract.pdf'));
      await openDetails(tester, photos);
      await tester.tap(find.text('Contract.pdf'));
      await tester.pumpAndSettle();
      expect(photos.app.opener.calls.single.mimeType, 'application/pdf');
    });
  });

  group('S03-18 AC10: a full property', () {
    testWidgets(
      'S03-18 AC10: with 100 documents, adding another gives "A property can have up to 100 documents."',
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Hilltop Ranch');
        await documentsOf(photos).addAttached([
          for (var i = 0; i < 100; i++) letter(property.id, 'L$i.pdf'),
        ], propertyId: property.id);
        useScreenSize(tester);
        await photos.pump(tester);
        await tapHomeMenu(tester, 'Property details');
        photos.app.picker.nextFiles = [pickedFile('One more.pdf')];
        await addDocument(tester, 'Choose files');
        expect(
          find.text('A property can have up to 100 documents.'),
          findsOneWidget,
        );
        expect(await rowsOf(photos), hasLength(100));
      },
    );
  });

  group('S03-18 AC13: checks', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-18 AC13: "Documents" meets the guidelines in the $name theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final photos = PhotoTestApp();
          final property = await photos.map.property('Hilltop Ranch');
          await documentsOf(photos).addAttached([
            letter(property.id, 'Contract.pdf'),
            letter(property.id, 'TPWD.pdf'),
          ], propertyId: property.id);
          await openDetails(tester, photos);
          await expectGuidelines(tester, 'Property documents ($name)');
        },
      );
    }
  });
}
