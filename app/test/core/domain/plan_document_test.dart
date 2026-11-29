import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';

void main() {
  test('S01-8 AC9: only PDF and DOCX are accepted, in any case', () {
    expect(planDocumentExtension('Plan 2024.PDF'), 'pdf');
    expect(planDocumentExtension('plan.pdf'), 'pdf');
    expect(planDocumentExtension('Plan.Docx'), 'docx');
    expect(planDocumentExtension('my.plan.v2.docx'), 'docx');
    for (final name in [
      'plan.doc',
      'photo.jpg',
      'plan',
      'plan.',
      '.pdf',
      'plan.pdf.zip',
    ]) {
      expect(planDocumentExtension(name), isNull, reason: name);
    }
  });

  test('S01-8 AC7: MIME types for PDF and DOCX', () {
    expect(planDocumentMimeType('pdf'), 'application/pdf');
    expect(
      planDocumentMimeType('docx'),
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    );
    expect(() => planDocumentMimeType('doc'), throwsArgumentError);
  });

  test('S01-8 AC7: sizes show in MB with one decimal, or <0.1 MB', () {
    expect(formatFileSize(2400000), '2.4 MB');
    expect(formatFileSize(100000), '0.1 MB');
    expect(formatFileSize(99999), '<0.1 MB');
    expect(formatFileSize(0), '<0.1 MB');
    expect(formatFileSize(12345678), '12.3 MB');
    expect(formatFileSize(1234567890), '1,234.6 MB');
  });
}
