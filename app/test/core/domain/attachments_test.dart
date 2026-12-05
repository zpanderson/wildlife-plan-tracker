// S03-18: the kinds, limits, names and texts of receipts and documents.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

const propertyId = '6f1c2d3e-4b5a-4c6d-8e7f-9a0b1c2d3e4f';
const documentId = '0b6f3c1e-2a4d-4e5f-8a7b-9c0d1e2f3a4b';

PickedAttachment file(String name, {int? size = 1000, bool known = true}) =>
    (name: name, sizeBytes: size, knownType: known);

void main() {
  group('S03-18 AC1: rows', () {
    test('S03-18 AC1: the kinds read "Receipt", "Letter or correspondence" and "Other" (Q70)', () {
      expect(attachmentKinds.map(documentKindLabel), [
        'Receipt',
        'Letter or correspondence',
        'Other',
      ]);
    });

    test('S03-18 AC1: the subtitle is "Receipt · 1.2 MB"', () {
      expect(
        documentSubtitle(DocumentKind.receipt, 1200000),
        'Receipt · 1.2 MB',
      );
      expect(
        documentSubtitle(DocumentKind.letter, 50000),
        'Letter or correspondence · <0.1 MB',
      );
    });

    test('S03-18 AC1: JPEG and PNG are pictures; the file key is the document path S01-8 builds', () {
      const item = DocumentItem(
        id: documentId,
        propertyId: propertyId,
        kind: DocumentKind.receipt,
        fileName: 'Receipt 2026-03-14 1542.jpg',
        mimeType: 'image/jpeg',
      );
      expect(item.isPicture, isTrue);
      expect(
        item.fileKey!.relativePath,
        'documents/$propertyId/$documentId.jpg',
      );
      expect(item.fileKey!.kind, FileKind.document);
      const pdf = DocumentItem(
        id: documentId,
        propertyId: propertyId,
        kind: DocumentKind.other,
        fileName: 'Contract.pdf',
        mimeType: 'application/pdf',
      );
      expect(pdf.isPicture, isFalse);
      expect(pdf.withKind(DocumentKind.letter).kind, DocumentKind.letter);
    });
  });

  group('S03-18 AC2: names', () {
    test('S03-18 AC2: a camera receipt is "Receipt 2026-03-14 1542.jpg"', () {
      expect(
        receiptPhotoName(DateTime(2026, 3, 14, 15, 42, 7), 'jpg'),
        'Receipt 2026-03-14 1542.jpg',
      );
      expect(
        receiptPhotoName(DateTime(2026, 1, 2, 3, 4), 'heic'),
        'Receipt 2026-01-02 0304.heic',
      );
    });
  });

  group('S03-18 AC4 and AC10: limits', () {
    test('S03-18 AC4: a file over 50 MB', () {
      expect(
        checkAttachments(
          [file('Contract.pdf', size: 50000001)],
          existing: 0,
          target: AttachmentTarget.entry,
        ),
        "Contract.pdf is larger than 50 MB, so it can't be attached.",
      );
      expect(
        checkAttachments(
          [file('Contract.pdf', size: 50000000)],
          existing: 0,
          target: AttachmentTarget.entry,
        ),
        isNull,
      );
    });

    test('S03-18 AC4: more than 10 on an entry, and nothing from that pick is attached', () {
      expect(
        checkAttachments(
          [file('a.pdf'), file('b.pdf')],
          existing: 9,
          target: AttachmentTarget.entry,
        ),
        'An entry can have up to 10 receipts and documents.',
      );
      expect(
        checkAttachments(
          [file('a.pdf')],
          existing: 9,
          target: AttachmentTarget.entry,
        ),
        isNull,
      );
    });

    test("S03-18 AC4: a type S02-10 AC1 doesn't know", () {
      expect(
        checkAttachments(
          [file('Invoice.xlsx', known: false)],
          existing: 0,
          target: AttachmentTarget.entry,
        ),
        "Invoice.xlsx can't be attached. Choose PDF, Word (DOC or DOCX), "
        'OpenDocument (ODT), RTF or text (TXT) files, or photos (JPG, PNG, '
        'HEIC or TIFF).',
      );
    });

    test(
      'S03-18 AC10: a property with 100 documents takes no more; 50 MB each',
      () {
        expect(
          checkAttachments(
            [file('a.pdf')],
            existing: 100,
            target: AttachmentTarget.property,
          ),
          'A property can have up to 100 documents.',
        );
        expect(
          checkAttachments(
            [file('a.pdf')],
            existing: 99,
            target: AttachmentTarget.property,
          ),
          isNull,
        );
        expect(
          checkAttachments(
            [file('big.pdf', size: 60000000)],
            existing: 0,
            target: AttachmentTarget.property,
          ),
          "big.pdf is larger than 50 MB, so it can't be attached.",
        );
        expect(maxEntryDocuments, 10);
        expect(maxPropertyDocuments, 100);
      },
    );

    test('S03-18 AC4: an unknown size passes the per-file check', () {
      expect(
        checkAttachments(
          [file('a.pdf', size: null)],
          existing: 0,
          target: AttachmentTarget.entry,
        ),
        isNull,
      );
    });
  });

  group('S03-18 AC3 and AC9: texts', () {
    test('S03-18 AC3: "Remove Contract.pdf?" and where from', () {
      expect(removeDocumentTitle('Contract.pdf'), 'Remove Contract.pdf?');
      expect(
        documentRemovedFromText('this entry'),
        'It will be removed from this entry.',
      );
      expect(
        documentRemovedFromText('Hilltop Ranch'),
        'It will be removed from Hilltop Ranch.',
      );
    });

    test('S03-18 AC7: "Its 3 photos and 2 files are deleted with it.", "Its 1 file is deleted with it."', () {
      expect(
        deletedWithText(3, files: 2),
        'Its 3 photos and 2 files are deleted with it.',
      );
      expect(deletedWithText(0, files: 1), 'Its 1 file is deleted with it.');
      expect(deletedWithText(0, files: 2), 'Its 2 files are deleted with it.');
      expect(
        deletedWithText(0, files: 1, anyInGallery: true),
        "Its 1 file is deleted with it. Copies in the phone's gallery stay.",
      );
    });

    test(
      'S03-18 AC8: "Discard 3 new photos and 1 file?", "Discard 1 new file?"',
      () {
        expect(discardNewTitle(3, 1), 'Discard 3 new photos and 1 file?');
        expect(discardNewTitle(0, 1), 'Discard 1 new file?');
        expect(discardNewTitle(0, 2), 'Discard 2 new files?');
        expect(discardNewTitle(2, 2), 'Discard 2 new photos and 2 files?');
      },
    );

    test('S03-18 AC9: the empty text', () {
      expect(
        noPropertyDocumentsText,
        'No documents yet. Keep contracts, letters from your appraisal '
        'district or TPWD, and other papers here.',
      );
    });
  });
}
