import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';

const _docx =
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

/// A picked file's name and size for [checkAttachmentLimits].
PickedSize picked(int? bytes, [String name = 'Plan.pdf']) =>
    (name: name, bytes: bytes);

const _tooMany =
    'A plan can have up to 100 attached files, counting documents and page '
    'photos together.';
const _tooBig =
    "These files would take the plan's attachments past 300 MB. Remove some "
    'files or attach smaller ones.';

void main() {
  group('S02-10 AC1: planDocumentType', () {
    test('S02-10 AC1: each extension, in any case, gives its kind, MIME type and type name', () {
      const table = [
        ('pdf', PlanFileKind.document, 'application/pdf', 'PDF'),
        ('doc', PlanFileKind.document, 'application/msword', 'Word'),
        ('docx', PlanFileKind.document, _docx, 'Word'),
        (
          'odt',
          PlanFileKind.document,
          'application/vnd.oasis.opendocument.text',
          'OpenDocument text',
        ),
        ('rtf', PlanFileKind.document, 'application/rtf', 'RTF'),
        ('txt', PlanFileKind.document, 'text/plain', 'text'),
        ('jpg', PlanFileKind.image, 'image/jpeg', 'JPEG'),
        ('jpeg', PlanFileKind.image, 'image/jpeg', 'JPEG'),
        ('png', PlanFileKind.image, 'image/png', 'PNG'),
        ('heic', PlanFileKind.image, 'image/heic', 'HEIC'),
        ('heif', PlanFileKind.image, 'image/heif', 'HEIC'),
        ('tif', PlanFileKind.image, 'image/tiff', 'TIFF'),
        ('tiff', PlanFileKind.image, 'image/tiff', 'TIFF'),
      ];
      for (final (extension, kind, mime, name) in table) {
        final mixed = extension[0].toUpperCase() + extension.substring(1);
        for (final fileName in [
          'Plan.$extension',
          'Plan 2024.${extension.toUpperCase()}',
          'my.plan.v2.$mixed',
        ]) {
          final type = planDocumentType(fileName);
          expect(type, isNotNull, reason: fileName);
          expect(type!.kind, kind, reason: fileName);
          expect(type.mimeType, mime, reason: fileName);
          expect(type.typeName, name, reason: fileName);
          expect(planDocumentExtension(fileName), extension, reason: fileName);
        }
      }
    });

    test(
      'S02-10 AC1: other types, no extension and a bare extension give null',
      () {
        for (final name in [
          'Plan.pages',
          'Plan.xlsx',
          'Plan.zip',
          'Plan.gif',
          'Plan',
          'Plan.',
          '.pdf',
          // Not in the table either (Q40).
          'Plan.webp',
          'Plan.bmp',
          'Plan.wps',
          'plan.pdf.zip',
        ]) {
          expect(planDocumentType(name), isNull, reason: name);
          expect(planDocumentExtension(name), isNull, reason: name);
        }
      },
    );

    test('S02-10 AC2 and S02-11 AC1: the pickers offer the six document extensions and the image extensions', () {
      expect(planFileExtensions(PlanFileKind.document), [
        'pdf',
        'doc',
        'docx',
        'odt',
        'rtf',
        'txt',
      ]);
      expect(planFileExtensions(PlanFileKind.image), [
        'jpg',
        'jpeg',
        'png',
        'heic',
        'heif',
        'tif',
        'tiff',
      ]);
    });

    test('S02-10 AC1: a stored file\'s type comes from its name, or else its MIME type', () {
      expect(storedFileType('Scan 3.TIFF', 'image/tiff')!.typeName, 'TIFF');
      expect(storedFileType('Plan', 'application/rtf')!.typeName, 'RTF');
      expect(storedFileType('Plan', null), isNull);
      expect(storedFileKind('IMG_0001.HEIC', null), PlanFileKind.image);
      expect(storedFileKind('Plan', 'image/png'), PlanFileKind.image);
      expect(storedFileKind('Plan', null), PlanFileKind.document);
    });
  });

  group('S02-10 AC5 and S02-11 AC6: checkAttachmentLimits', () {
    test('S02-10 AC5: the limits are named constants of 50 MB, 100 files and 300 MB', () {
      expect(maxPlanFileBytes, 50000000);
      expect(maxPlanFiles, 100);
      expect(maxPlanFilesTotalBytes, 300000000);
    });

    test(
      'S02-10 AC5: 50,000,000 bytes is accepted and 50,000,001 names the file',
      () {
        expect(
          checkAttachmentLimits(
            attachedSizes: const [],
            pickedSizes: [picked(50000000)],
          ),
          isNull,
        );
        expect(
          checkAttachmentLimits(
            attachedSizes: const [],
            pickedSizes: [picked(10), picked(50000001, 'Plan.pdf')],
          ),
          "Plan.pdf is larger than 50 MB, so it can't be attached.",
        );
      },
    );

    test('S02-10 AC5: exactly 100 files are accepted, and 101 give the count message', () {
      final attached = List.filled(98, 1000);
      expect(
        checkAttachmentLimits(
          attachedSizes: attached,
          pickedSizes: [picked(1), picked(1)],
        ),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: attached,
          pickedSizes: [picked(1), picked(1), picked(1)],
        ),
        _tooMany,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: const [],
          pickedSizes: List.filled(101, picked(1)),
        ),
        _tooMany,
      );
    });

    test('S02-10 AC5: exactly 300,000,000 bytes are accepted, and one more gives the 300 MB message', () {
      final attached = List.filled(6, 50000000);
      expect(
        checkAttachmentLimits(attachedSizes: attached, pickedSizes: const []),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: attached.sublist(1),
          pickedSizes: [picked(50000000)],
        ),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: attached,
          pickedSizes: [picked(1)],
        ),
        _tooBig,
      );
    });

    test('S02-11 AC6: a pick that makes a PDF and 99 photos (100 files) is accepted, and one more photo gives the count message', () {
      // The AC's "(100 files)": the PDF and 98 photos are attached, and the
      // pick of 1 makes the PDF and 99 photos. A pick of 2 would make 101.
      final pdfAnd98 = [2400000, ...List.filled(98, 2000000)];
      expect(
        checkAttachmentLimits(
          attachedSizes: pdfAnd98,
          pickedSizes: [picked(2000000, 'IMG_0099.jpg')],
        ),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: pdfAnd98,
          pickedSizes: [
            picked(2000000, 'IMG_0099.jpg'),
            picked(2000000, 'IMG_0100.jpg'),
          ],
        ),
        _tooMany,
      );
      // With the PDF and 99 photos already attached (100 files), any photo
      // more is refused (S02-10 AC5).
      expect(
        checkAttachmentLimits(
          attachedSizes: [...pdfAnd98, 2000000],
          pickedSizes: [picked(2000000, 'IMG_0100.jpg')],
        ),
        _tooMany,
      );
    });

    test('S02-11 AC6: a 40,000,000-byte PDF and 259,000,000 bytes of photos take a 1,000,000-byte photo, not 1,000,001', () {
      final attached = [40000000, ...List.filled(7, 37000000)];
      expect(attached.fold<int>(0, (a, b) => a + b), 299000000);
      expect(
        checkAttachmentLimits(
          attachedSizes: attached,
          pickedSizes: [picked(1000000, 'IMG_0009.jpg')],
        ),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: attached,
          pickedSizes: [picked(1000001, 'IMG_0009.jpg')],
        ),
        _tooBig,
      );
    });

    test('S02-11 AC6: a photo over 50 MB names the photo', () {
      expect(
        checkAttachmentLimits(
          attachedSizes: const [2400000],
          pickedSizes: [picked(60000000, 'IMG_0001.HEIC')],
        ),
        "IMG_0001.HEIC is larger than 50 MB, so it can't be attached.",
      );
    });

    test('S02-10 AC5: the per-file check comes first, then the count, then the total', () {
      expect(
        checkAttachmentLimits(
          attachedSizes: List.filled(100, 3000000),
          pickedSizes: [picked(50000001, 'Big.pdf')],
        ),
        "Big.pdf is larger than 50 MB, so it can't be attached.",
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: List.filled(100, 3000000),
          pickedSizes: [picked(1)],
        ),
        _tooMany,
      );
    });

    test('S02-10 AC5: an unknown size passes the per-file check and counts as 0 bytes, until the copy is checked', () {
      expect(
        checkAttachmentLimits(
          attachedSizes: const [],
          pickedSizes: [picked(null), picked(-1)],
        ),
        isNull,
      );
      expect(
        checkAttachmentLimits(
          attachedSizes: List.filled(99, 1),
          pickedSizes: [picked(null), picked(null)],
        ),
        _tooMany,
      );
    });
  });

  group('messages and labels', () {
    test('S02-10 AC4 and S02-11 AC7: the message for an unknown type names the file and lists documents and photos', () {
      expect(
        unsupportedFileMessage('Plan.pages'),
        "Plan.pages can't be attached. Choose PDF, Word (DOC or DOCX), "
        'OpenDocument (ODT), RTF or text (TXT) files, or photos of the pages '
        '(JPG, PNG, HEIC or TIFF).',
      );
    });

    test('S02-10 AC7: the no-app message names the type', () {
      expect(
        noAppToOpenMessage('RTF'),
        'No app on this phone can open RTF files. Install one from the Play '
        'Store and try again.',
      );
      expect(
        noAppToOpenMessage('HEIC'),
        'No app on this phone can open HEIC files. Install one from the Play '
        'Store and try again.',
      );
      expect(
        noAppToOpenMessage(null),
        'No app on this phone can open this file. Install one from the Play '
        'Store and try again.',
      );
    });

    test(
      'S02-10 AC3 and S02-11 AC2: a row\'s subtitle is its kind and size',
      () {
        expect(
          planFileSubtitle(PlanFileKind.document, 2400000),
          'Document · 2.4 MB',
        );
        expect(
          planFileSubtitle(PlanFileKind.image, 2100000),
          'Page photo · 2.1 MB',
        );
        expect(planFileSubtitle(PlanFileKind.image, 5), 'Page photo · <0.1 MB');
      },
    );

    test('S02-10 AC9 and S02-11 AC9: the "Plan document" label names one document, or counts documents first', () {
      PlanFileSummary doc(String name) =>
          (fileName: name, kind: PlanFileKind.document);
      PlanFileSummary photo(String name) =>
          (fileName: name, kind: PlanFileKind.image);

      expect(planDocumentLabel(const []), 'No document attached');
      expect(planDocumentLabel([doc('Plan 2024.PDF')]), 'Plan 2024.PDF');
      expect(planDocumentLabel([doc('Plan.DOC')]), 'Plan.DOC');
      expect(
        planDocumentLabel([
          doc('Plan.DOC'),
          doc('Plan.odt'),
          doc('Plan.rtf'),
          doc('Plan.TXT'),
        ]),
        '4 documents',
      );
      expect(planDocumentLabel([doc('a.pdf'), doc('b.docx')]), '2 documents');
      expect(planDocumentLabel([photo('IMG_0001.HEIC')]), '1 page photo');
      expect(
        planDocumentLabel([photo('a.jpg'), photo('b.jpg'), photo('c.png')]),
        '3 page photos',
      );
      expect(
        planDocumentLabel([
          doc('Plan 2024.PDF'),
          photo('IMG_0001.HEIC'),
          photo('IMG_0002.jpg'),
          photo('Scan 3.TIFF'),
        ]),
        '1 document and 3 page photos',
      );
      // Documents come first, whatever the list's order.
      expect(
        planDocumentLabel([photo('a.jpg'), doc('b.pdf'), doc('c.docx')]),
        '2 documents and 1 page photo',
      );
    });

    test('S02-10 AC8: the discard text counts the attached files', () {
      const stays =
          'Property details, such as county and acres, stay on the property. '
          // S15-7 (2026-12-25, D103).
          'Places you drew and the boundary stay on the map.';
      expect(
        discardImportMessage(0),
        'The plan entered in the wizard will be deleted. $stays',
      );
      expect(
        discardImportMessage(1),
        'The attached file and the plan entered in the wizard will be '
        'deleted. $stays',
      );
      expect(
        discardImportMessage(4),
        'The 4 attached files and the plan entered in the wizard will be '
        'deleted. $stays',
      );
    });

    test('S01-8 AC7: sizes show in MB with one decimal, or <0.1 MB', () {
      expect(formatFileSize(2400000), '2.4 MB');
      expect(formatFileSize(100000), '0.1 MB');
      expect(formatFileSize(99999), '<0.1 MB');
      expect(formatFileSize(0), '<0.1 MB');
      expect(formatFileSize(12345678), '12.3 MB');
      expect(formatFileSize(1234567890), '1,234.6 MB');
    });
  });

  group('picked file names are untrusted', () {
    test('a name keeps only its last path segment', () {
      expect(planFileName('../../secret/Plan.pdf'), 'Plan.pdf');
      expect(planFileName(r'C:\Users\me\Plan.docx'), 'Plan.docx');
      expect(planFileName('Plan 2024.PDF'), 'Plan 2024.PDF');
    });

    test('control and bidirectional characters are removed, and the name is trimmed', () {
      // U+202E (right-to-left override) would show "Plan\u202Efdp.exe" as
      // "Planexe.pdf".
      expect(planFileName('Plan\u202Efdp.exe'), 'Planfdp.exe');
      expect(planDocumentType(planFileName('Plan\u202Efdp.exe')), isNull);
      expect(planFileName('Plan\n2024\u0000.pdf'), 'Plan2024.pdf');
      expect(planFileName('  Plan.pdf  '), 'Plan.pdf');
      expect(planFileName(''), 'Unnamed file');
      expect(planFileName('dir/'), 'Unnamed file');
      expect(planFileName('\u200f'), 'Unnamed file');
    });

    test(
      'a very long name is shortened to 255 characters, keeping its extension',
      () {
        final name = planFileName('${'a' * 400}.pdf');
        expect(name.length, maxPlanFileNameLength);
        expect(name, endsWith('….pdf'));
        expect(planDocumentType(name)!.typeName, 'PDF');
        final exact = '${'b' * 251}.pdf';
        expect(planFileName(exact), exact);
      },
    );
  });
}
