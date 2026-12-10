/// Attached PDFs as pages (S06-15; RPT-2 section 8, PHO-5, F7, O64;
/// reports design 6.7, "Documents", and 6.8, step 2).
///
/// A PDF document of the package that this phone holds goes in as its own
/// pages, unchanged, after the documents list. Its pages are counted
/// before the build, so the index and the footer's "Page n of N" count
/// them; the renderer leaves that many pages in their place, and the
/// pages are put there once the file is written. A PDF that can't be read
/// (damaged, needing a password, over [attachedPdfSizeLimit], or no
/// reader on this phone) stays listed as "Sent separately" (S06-12 AC6),
/// and the build goes on.
///
/// Pure: the rules only. Reading a file is `core/data/`'s, through
/// `core/platform/pdf_pages.dart`.
library;

import '../stored_files.dart' show storedDocumentExtension;
import 'report_inputs.dart';
import 'year_report.dart';

/// The largest attached PDF whose pages are read: 50 MB (S06-15's notes,
/// the analyst's limit). A bigger one is listed as "Sent separately" and
/// never opened (S06-15 AC3).
const attachedPdfSizeLimit = 50 * 1000 * 1000;

/// How long counting one attached PDF's pages may take before it is
/// listed as "Sent separately" (F7: no file ends the build).
const attachedPdfReadLimit = Duration(seconds: 30);

/// Whether [document]'s stored file is a PDF: its copy was saved with the
/// extension `pdf` (from its name, or else its MIME type).
bool isPdfDocument(ReportDocument document) =>
    storedDocumentExtension(document.fileName, document.mimeType) == 'pdf';

/// The documents of [report] whose pages a build tries to put in, in the
/// documents list's order: the PDFs this phone holds, which the model
/// lists as "Sent separately" until their pages are counted.
List<ReportDocument> attachablePdfs(YearReport report) => [
  for (final item in report.documents)
    if (item.mark == ReportDocumentMark.sentSeparately &&
        isPdfDocument(item.document))
      item.document,
];

/// Where an attached PDF's pages go in the built file: [pageCount] pages
/// from page [firstPage] (from 1), in place of the pages the renderer left
/// for them.
final class AttachedPagesPlace {
  const AttachedPagesPlace({
    required this.documentId,
    required this.firstPage,
    required this.pageCount,
  });

  final String documentId;
  final int firstPage;
  final int pageCount;

  @override
  bool operator ==(Object other) =>
      other is AttachedPagesPlace &&
      other.documentId == documentId &&
      other.firstPage == firstPage &&
      other.pageCount == pageCount;

  @override
  int get hashCode => Object.hash(documentId, firstPage, pageCount);

  @override
  String toString() =>
      'AttachedPagesPlace($documentId, pages $firstPage to '
      '${firstPage + pageCount - 1})';
}
