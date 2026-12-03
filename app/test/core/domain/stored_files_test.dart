// The rules behind the file store's paths and its start-up sweep (S03-23).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/stored_files.dart';

void main() {
  group('S03-23 AC3: FileSweepRule', () {
    final now = DateTime.utc(2026, 11, 30, 12);
    const named = 'documents/p/named.pdf';
    const released = 'documents/p/released.pdf';
    const stray = 'documents/p/stray.pdf';
    final rule = FileSweepRule(named: {named}, released: {released}, now: now);

    test(
      'S03-23 AC3: a file no row names is deleted only when older than a day',
      () {
        expect(rule.removes(stray, now), isFalse);
        expect(
          rule.removes(stray, now.subtract(const Duration(hours: 23))),
          isFalse,
        );
        expect(
          rule.removes(stray, now.subtract(const Duration(days: 1))),
          isFalse,
        );
        expect(
          rule.removes(
            stray,
            now.subtract(const Duration(days: 1, seconds: 1)),
          ),
          isTrue,
        );
        expect(
          rule.removes(stray, now.subtract(const Duration(days: 400))),
          isTrue,
        );
        // A file modified "in the future" (a clock set back) is kept.
        expect(rule.removes(stray, now.add(const Duration(days: 3))), isFalse);
      },
    );

    test('S03-23 AC3: a file a row names is kept, however old', () {
      expect(rule.removes(named, now), isFalse);
      expect(rule.removes(named, DateTime.utc(2000)), isFalse);
    });

    test('S03-23 AC3: a released plan file is deleted, however new', () {
      expect(rule.removes(released, now), isTrue);
      expect(rule.removes(released, now.add(const Duration(hours: 1))), isTrue);
      expect(rule.removes(released, DateTime.utc(2000)), isTrue);
    });

    test('S03-23 AC3: the grace period is one day', () {
      expect(unnamedFileGrace, const Duration(days: 1));
    });
  });

  group('S03-23 AC2: storedDocumentExtension', () {
    test('S03-23 AC2: the extension comes from the name, in lowercase, as S01-8 and S02-10 chose it', () {
      expect(
        storedDocumentExtension('Plan 2024.PDF', 'application/pdf'),
        'pdf',
      );
      expect(storedDocumentExtension('Page.JPEG', 'image/jpeg'), 'jpeg');
      expect(storedDocumentExtension('Page.jpg', 'image/jpeg'), 'jpg');
      expect(storedDocumentExtension('Scan 3.TIFF', 'image/tiff'), 'tiff');
      expect(storedDocumentExtension('Scan.tif', 'image/tiff'), 'tif');
      expect(storedDocumentExtension('IMG_0001.HEIC', 'image/heic'), 'heic');
      expect(storedDocumentExtension('my.plan.v2.Docx', null), 'docx');
    });

    test('S03-23 AC2: a name without a known extension falls back to its MIME type, else null', () {
      expect(storedDocumentExtension('Plan', 'application/pdf'), 'pdf');
      expect(storedDocumentExtension('Page', 'image/jpeg'), 'jpg');
      expect(
        storedDocumentExtension('Notes', 'application/octet-stream'),
        isNull,
      );
      expect(storedDocumentExtension('Notes.bin', null), isNull);
      expect(storedDocumentExtension('../../x.xml', 'text/xml'), isNull);
    });
  });

  test('S03-23 AC1: isUuid accepts only the 8-4-4-4-12 hex shape', () {
    expect(isUuid('0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d'), isTrue);
    expect(isUuid('0B7C6A52-3F1E-4D2A-9C8B-5E4F3A2B1C0D'), isTrue);
    expect(isUuid(''), isFalse);
    expect(isUuid('local:0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d'), isFalse);
    expect(isUuid('0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d/'), isFalse);
    expect(isUuid('..'), isFalse);
  });
}
