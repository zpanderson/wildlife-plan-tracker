import 'dart:io';

import '../domain/attachments.dart';
import '../domain/document_kind.dart';
import '../domain/photos/photo_labels.dart';
import '../domain/photos/photo_type.dart';
import '../domain/photos/prepared_photo.dart';
import '../domain/plan_document.dart';
import '../domain/stored_files.dart' show storedDocumentExtension;
import '../platform/file_store.dart';
import '../platform/gallery_saver.dart';
import '../platform/photo_source.dart';
import '../platform/plan_file_picker.dart' show PickedFile;
import 'repositories/stamped_repository.dart' show Clock, newId;

/// A receipt or document copied into the file store, not yet in the
/// database (S03-18 AC2). It holds no path: the store builds it from the
/// property id, the id and the extension of its name or type, as
/// `Document.fileKey` does (D12).
final class PreparedDocument {
  const PreparedDocument({
    required this.id,
    required this.propertyId,
    required this.kind,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    required this.contentHash,
    this.galleryCopy,
  });

  final String id;
  final String propertyId;
  final DocumentKind kind;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final String? contentHash;

  /// For a receipt photo taken with the camera, whether its gallery copy
  /// was saved; null otherwise.
  final GalleryCopyState? galleryCopy;

  /// Whether it is a JPEG or PNG, shown with a thumbnail (S03-18 AC1).
  bool get isPicture => mimeType == 'image/jpeg' || mimeType == 'image/png';

  @override
  String toString() => 'PreparedDocument($id, $fileName)';
}

/// What a form changed of an entry's receipts and documents, applied on
/// Save in the entry's transaction (S03-18 AC2, AC3): the new ones, kinds
/// by document id, and the saved ones removed.
final class DocumentChanges {
  const DocumentChanges({
    this.added = const [],
    this.kinds = const {},
    this.removed = const {},
  });

  static const none = DocumentChanges();

  final List<PreparedDocument> added;
  final Map<String, DocumentKind> kinds;
  final Set<String> removed;

  bool get isEmpty => added.isEmpty && kinds.isEmpty && removed.isEmpty;
}

/// What [AttachmentService] gave: the documents copied, in order, and the
/// one message for what wasn't (a pick with a message attaches nothing).
final class AttachOutcome {
  const AttachOutcome({
    this.documents = const [],
    this.message,
    this.galleryRefused = false,
    this.galleryFailed = false,
  });

  final List<PreparedDocument> documents;
  final String? message;
  final bool galleryRefused;
  final bool galleryFailed;
}

/// Copies picked files and receipt photos into the file store as documents
/// (S03-18 AC2, AC4, AC10): kept as picked, with no resizing or
/// conversion, at `documents/<propertyId>/<documentId>.<extension>`, with
/// their content hash. No metadata is read and no position is asked for. A
/// receipt photo taken with the camera is also saved to the gallery, like
/// every photo taken in the app (S03-15 AC15 to AC17).
class AttachmentService {
  AttachmentService({
    required this.store,
    required this.gallery,
    required this.clock,
  });

  final FileStore store;
  final GallerySaver gallery;
  final Clock clock;

  /// Copies [files] for [propertyId] as documents of [kind], when the pick
  /// fits [target] with its [existing] documents (S03-18 AC4, AC10).
  Future<AttachOutcome> attachFiles(
    List<PickedFile> files, {
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final named = [for (final file in files) planFileName(file.name)];
    final message = checkAttachments(
      [
        for (final (i, file) in files.indexed)
          (
            name: named[i],
            sizeBytes: file.sizeBytes,
            knownType: planDocumentType(named[i]) != null,
          ),
      ],
      existing: existing,
      target: target,
    );
    if (message != null) return AttachOutcome(message: message);
    final documents = <PreparedDocument>[];
    for (final (i, file) in files.indexed) {
      final type = planDocumentType(named[i])!;
      final copied = await _copy(
        propertyId: propertyId,
        fileName: named[i],
        mimeType: type.mimeType,
        kind: kind,
        file: file,
      );
      if (copied.message case final message?) {
        await discard(documents);
        return AttachOutcome(message: message);
      }
      documents.add(copied.document!);
    }
    return AttachOutcome(documents: documents);
  }

  /// Copies [photo], a receipt photo from the camera or the gallery
  /// ([origin]), for [propertyId] as a document of [kind]. A camera photo
  /// is named after the local time, "Receipt 2026-03-14 1542.jpg", and also
  /// saved to the gallery under that name. The picker's temporary copy is
  /// deleted.
  Future<AttachOutcome> attachPhoto(
    PickedPhoto photo, {
    required PhotoOrigin origin,
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    try {
      final source = File(photo.path);
      final PhotoType? type;
      final int size;
      final raf = await source.open();
      try {
        type = sniffPhotoType(await raf.read(photoSniffLength));
        size = await raf.length();
      } finally {
        await raf.close();
      }
      final name = origin == PhotoOrigin.camera && type != null
          ? receiptPhotoName(clock().toLocal(), type.extension)
          : planFileName(photo.name);
      final message = checkAttachments(
        [(name: name, sizeBytes: size, knownType: type != null)],
        existing: existing,
        target: target,
      );
      if (message != null) return AttachOutcome(message: message);
      final copied = await _copy(
        propertyId: propertyId,
        fileName: name,
        mimeType: type!.mimeType,
        kind: kind,
        file: PickedFile(
          name: name,
          sizeBytes: size,
          openRead: source.openRead,
        ),
      );
      if (copied.message case final message?) {
        return AttachOutcome(message: message);
      }
      var document = copied.document!;
      if (origin != PhotoOrigin.camera) {
        return AttachOutcome(documents: [document]);
      }
      final key = _keyOf(document)!;
      final saved = await gallery.save((await store.open(key)).path, name);
      document = PreparedDocument(
        id: document.id,
        propertyId: document.propertyId,
        kind: document.kind,
        fileName: document.fileName,
        mimeType: document.mimeType,
        sizeBytes: document.sizeBytes,
        contentHash: document.contentHash,
        galleryCopy: saved == GallerySaveResult.saved
            ? GalleryCopyState.saved
            : GalleryCopyState.failed,
      );
      return AttachOutcome(
        documents: [document],
        galleryRefused: saved == GallerySaveResult.refused,
        galleryFailed: saved == GallerySaveResult.failed,
      );
    } on Object {
      return AttachOutcome(message: "${photo.name} couldn't be attached.");
    } finally {
      await photo.delete();
    }
  }

  /// Deletes the app's copies of [documents], never saved (S03-18 AC8).
  /// Gallery copies stay. Never throws.
  Future<void> discard(Iterable<PreparedDocument> documents) async {
    for (final document in documents) {
      final key = _keyOf(document);
      if (key == null) continue;
      try {
        await store.delete(key);
      } on Object {
        // Swept at a later start.
      }
    }
  }

  static FileKey? _keyOf(PreparedDocument document) {
    final extension = storedDocumentExtension(
      document.fileName,
      document.mimeType,
    );
    if (extension == null) return null;
    try {
      return FileKey(
        kind: FileKind.document,
        propertyId: document.propertyId,
        rowId: document.id,
        extension: extension,
      );
    } on ArgumentError {
      return null;
    }
  }

  Future<({PreparedDocument? document, String? message})> _copy({
    required String propertyId,
    required String fileName,
    required String mimeType,
    required DocumentKind kind,
    required PickedFile file,
  }) async {
    final document = PreparedDocument(
      id: newId(),
      propertyId: propertyId,
      kind: kind,
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: 0,
      contentHash: null,
    );
    final key = _keyOf(document);
    if (key == null) {
      return (document: null, message: unsupportedAttachmentMessage(fileName));
    }
    try {
      final bytes = await store.save(key, file);
      if (bytes > maxDocumentBytes) {
        await store.delete(key);
        return (document: null, message: fileTooLargeMessage(fileName));
      }
      String? hash;
      try {
        hash = await store.sha256Of(key);
      } on FileSystemException {
        // Filled later by S03-7 AC13's pass.
      }
      return (
        document: PreparedDocument(
          id: document.id,
          propertyId: propertyId,
          kind: kind,
          fileName: fileName,
          mimeType: mimeType,
          sizeBytes: bytes,
          contentHash: hash,
        ),
        message: null,
      );
    } on Object {
      try {
        await store.delete(key);
      } on Object {
        // Swept at a later start.
      }
      return (document: null, message: "$fileName couldn't be attached.");
    }
  }
}
