/// Receipts and other documents on entries and the property (S03-18; PHO-5,
/// LOG-2, Q61, Q70): their kinds, limits, names and texts.
library;

import 'document_kind.dart';
import 'plan_document.dart';
import 'stored_files.dart';

/// One receipt or document as its row shows it (S03-18 AC1): saved, or
/// copied on a form and not saved yet ([isNew]).
final class DocumentItem {
  const DocumentItem({
    required this.id,
    required this.propertyId,
    required this.kind,
    required this.fileName,
    this.mimeType,
    this.sizeBytes,
    this.hasGalleryCopy = false,
    this.isNew = false,
  });

  final String id;
  final String propertyId;
  final DocumentKind kind;
  final String fileName;
  final String? mimeType;
  final int? sizeBytes;

  /// A receipt photo taken with the camera whose copy is in the gallery.
  final bool hasGalleryCopy;
  final bool isNew;

  /// Whether it is a JPEG or PNG, shown with a thumbnail.
  bool get isPicture => mimeType == 'image/jpeg' || mimeType == 'image/png';

  /// Where its file is, built as `Document.fileKey` builds it (D12), or
  /// null.
  FileKey? get fileKey {
    final extension = storedDocumentExtension(fileName, mimeType);
    if (extension == null) return null;
    try {
      return FileKey(
        kind: FileKind.document,
        propertyId: propertyId,
        rowId: id,
        extension: extension,
      );
    } on ArgumentError {
      return null;
    }
  }

  DocumentItem withKind(DocumentKind kind) => DocumentItem(
    id: id,
    propertyId: propertyId,
    kind: kind,
    fileName: fileName,
    mimeType: mimeType,
    sizeBytes: sizeBytes,
    hasGalleryCopy: hasGalleryCopy,
    isNew: isNew,
  );

  @override
  String toString() => 'DocumentItem($id, $fileName, ${kind.name})';
}

/// The most receipts and documents on one entry (Q61).
const maxEntryDocuments = 10;

/// The most documents on one property, not counting plan files and the
/// entries' receipts (Q61).
const maxPropertyDocuments = 100;

/// The largest file: 50 MB, as a plan file (Q61, S02-10 AC5).
const maxDocumentBytes = maxPlanFileBytes;

/// The kinds a receipt or document can have, in the menu's order (Q70).
const attachmentKinds = [
  DocumentKind.receipt,
  DocumentKind.letter,
  DocumentKind.other,
];

/// Section 1's "Document kinds": "Receipt", "Letter or correspondence",
/// "Other".
String documentKindLabel(DocumentKind kind) => switch (kind) {
  DocumentKind.receipt => 'Receipt',
  DocumentKind.letter => 'Letter or correspondence',
  DocumentKind.other => 'Other',
  DocumentKind.planSource => 'Plan document',
};

/// Section 1's "Document row" subtitle: "Receipt · 1.2 MB".
String documentSubtitle(DocumentKind kind, int? sizeBytes) => sizeBytes == null
    ? documentKindLabel(kind)
    : '${documentKindLabel(kind)} · ${formatFileSize(sizeBytes)}';

/// A camera receipt photo's name, from the local time it was taken:
/// "Receipt 2026-03-14 1542.jpg" (S03-18 AC2).
String receiptPhotoName(DateTime localTime, String extension) {
  String two(int value) => value.toString().padLeft(2, '0');
  final t = localTime;
  return 'Receipt ${t.year.toString().padLeft(4, '0')}-${two(t.month)}-'
      '${two(t.day)} ${two(t.hour)}${two(t.minute)}.$extension';
}

/// S03-18 AC4: a file S02-10 AC1 doesn't know.
String unsupportedAttachmentMessage(String fileName) =>
    "$fileName can't be attached. Choose PDF, Word (DOC or DOCX), "
    'OpenDocument (ODT), RTF or text (TXT) files, or photos (JPG, PNG, HEIC '
    'or TIFF).';

const tooManyEntryDocumentsMessage =
    'An entry can have up to $maxEntryDocuments receipts and documents.';

const tooManyPropertyDocumentsMessage =
    'A property can have up to $maxPropertyDocuments documents.';

/// What a pick is being attached to.
enum AttachmentTarget { entry, property }

/// A picked file, before it is attached: its name, its size when known,
/// and whether S02-10 AC1 knows its type.
typedef PickedAttachment = ({String name, int? sizeBytes, bool knownType});

/// Checks a pick of receipts or documents (S03-18 AC4, AC10) for [target],
/// which already has [existing] of them: the first message of a file whose
/// type isn't known, a file over 50 MB, or a pick that would pass the
/// limit; null when all of it fits. As for plan files (S02-10), a pick
/// with a message attaches nothing.
String? checkAttachments(
  List<PickedAttachment> picked, {
  required int existing,
  required AttachmentTarget target,
}) {
  for (final file in picked) {
    if (!file.knownType) return unsupportedAttachmentMessage(file.name);
  }
  for (final file in picked) {
    final size = file.sizeBytes;
    if (size != null && size > maxDocumentBytes) {
      return fileTooLargeMessage(file.name);
    }
  }
  final limit = switch (target) {
    AttachmentTarget.entry => maxEntryDocuments,
    AttachmentTarget.property => maxPropertyDocuments,
  };
  if (existing + picked.length > limit) {
    return switch (target) {
      AttachmentTarget.entry => tooManyEntryDocumentsMessage,
      AttachmentTarget.property => tooManyPropertyDocumentsMessage,
    };
  }
  return null;
}

// The sections' texts (S03-18 AC1, AC3, AC5, AC9).
const receiptsSectionTitle = 'Receipts and documents';
const propertyDocumentsTitle = 'Documents';
const addReceiptPhotoLabel = 'Add receipt photo';
const attachFilesLabel = 'Attach files';
const addDocumentLabel = 'Add document';
const chooseFilesLabel = 'Choose files';
const fileOptionsLabel = 'File options';
const removeDocumentLabel = 'Remove';
const removeDocumentCancel = 'Cancel';
const noPropertyDocumentsText =
    'No documents yet. Keep contracts, letters from your appraisal district '
    'or TPWD, and other papers here.';

/// "Remove Contract.pdf?"
String removeDocumentTitle(String fileName) => 'Remove $fileName?';

/// "It will be removed from this entry.", "It will be removed from Hilltop
/// Ranch."
String documentRemovedFromText(String target) =>
    'It will be removed from $target.';
