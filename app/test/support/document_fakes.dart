// An attachment service for widget tests (S03-18): it applies the real
// limits and makes documents without reading files, so no real I/O runs
// inside a widget test.
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import 'photo_fakes.dart';
import 'test_app.dart';

/// Makes [PreparedDocument]s from picks with the real checks, and records
/// what it discarded.
class FakeAttachmentService extends AttachmentService {
  FakeAttachmentService()
    : super(
        store: FakeFileStore(),
        gallery: FakeGallerySaver(),
        clock: () => DateTime.utc(2026, 3, 14, 20, 42, 7),
      );

  final discarded = <PreparedDocument>[];

  /// What the gallery copy of the next camera receipt is.
  GalleryCopyState cameraGalleryCopy = GalleryCopyState.saved;

  @override
  Future<AttachOutcome> attachFiles(
    List<PickedFile> files, {
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final message = checkAttachments(
      [
        for (final file in files)
          (
            name: file.name,
            sizeBytes: file.sizeBytes,
            knownType: planDocumentType(file.name) != null,
          ),
      ],
      existing: existing,
      target: target,
    );
    if (message != null) return AttachOutcome(message: message);
    return AttachOutcome(
      documents: [
        for (final file in files)
          PreparedDocument(
            id: newId(),
            propertyId: propertyId,
            kind: kind,
            fileName: file.name,
            mimeType: planDocumentType(file.name)!.mimeType,
            sizeBytes: file.sizeBytes ?? 1000,
            contentHash: null,
          ),
      ],
    );
  }

  @override
  Future<AttachOutcome> attachPhoto(
    PickedPhoto photo, {
    required PhotoOrigin origin,
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final camera = origin == PhotoOrigin.camera;
    final name = camera
        ? receiptPhotoName(clock().toLocal(), 'jpg')
        : photo.name;
    final message = checkAttachments(
      [(name: name, sizeBytes: 1200000, knownType: true)],
      existing: existing,
      target: target,
    );
    if (message != null) return AttachOutcome(message: message);
    return AttachOutcome(
      documents: [
        PreparedDocument(
          id: newId(),
          propertyId: propertyId,
          kind: kind,
          fileName: name,
          mimeType: 'image/jpeg',
          sizeBytes: 1200000,
          contentHash: null,
          galleryCopy: camera ? cameraGalleryCopy : null,
        ),
      ],
    );
  }

  @override
  Future<void> discard(Iterable<PreparedDocument> documents) async {
    discarded.addAll(documents);
  }
}
