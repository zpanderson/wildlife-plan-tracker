/// The report's copies of its photos and picture documents (S06-12 AC5,
/// AC6; design 6.7, "Photos"; design 6.8, step 2).
///
/// Made on the main isolate before the render, with [DisplayCopyMaker], in
/// a folder of their own under the cache folder: for each photo of the
/// appendix a copy 1,280 px on its long edge, for each photo an entry
/// shows a thumbnail of 320 px, both at JPEG quality 75, and for each
/// document that is an image a 1,280 px page picture. Each is made from the
/// photo's display copy, or from the original when this phone has no
/// display copy. The originals and display copies are only read.
/// [ReportCopies.delete] removes the folder after the build (S06-13 calls
/// both).
library;

import 'dart:io';

import '../domain/photos/photo_type.dart';
import '../domain/report/report_copies.dart';
import '../domain/report/report_inputs.dart';
import '../domain/report/year_report.dart';
import '../domain/stored_files.dart' show storedDocumentExtension;
import '../platform/display_copy_maker.dart';
import '../platform/file_store.dart';
import '../platform/image_size_reader.dart';
import '../report/report_renderer.dart';

/// The copies of one build, and their folder.
final class ReportCopies {
  ReportCopies(this.folder, this.images);

  /// The folder the copies are in, under the cache folder.
  final Directory folder;

  /// The copies, for the render job.
  final ReportImages images;

  /// Deletes the copies and their folder. Never throws.
  Future<void> delete() async {
    try {
      if (await folder.exists()) await folder.delete(recursive: true);
    } on FileSystemException {
      // The cache folder is the system's to clear.
    }
  }
}

/// Makes a report's copies.
final class ReportPhotoCopies {
  const ReportPhotoCopies({
    required this.store,
    required this.copyMaker,
    required this.sizes,
    required this.cacheFolder,
  });

  final FileStore store;
  final DisplayCopyMaker copyMaker;
  final ImageSizeReader sizes;
  final Future<Directory> Function() cacheFolder;

  /// The copies of [report]'s pictures, for the property [propertyId]. A
  /// picture that can't be copied (not on this phone, a file the copy
  /// maker can't read) has no copy; the PDF prints an empty frame in its
  /// place. Throws only when the cache folder can't be made.
  ///
  /// [stopped] is read before each picture (photos, thumbnails, image
  /// documents; S06-23): once it is true no other copy is started, and the
  /// copies made so far are returned, in their folder, for the caller to
  /// delete. The copy in progress is never cut short.
  Future<ReportCopies> make(
    YearReport report, {
    required String propertyId,
    bool Function()? stopped,
  }) async {
    bool stop() => stopped?.call() ?? false;
    final parent = Directory('${(await cacheFolder()).path}/report_copies');
    await parent.create(recursive: true);
    final folder = await parent.createTemp('build_');
    final photos = <String, ReportImageCopy>{};
    final thumbnails = <String, ReportImageCopy>{};
    final documents = <String, ReportImageCopy>{};
    ReportCopies done() => ReportCopies(
      folder,
      ReportImages(
        photos: photos,
        thumbnails: thumbnails,
        documents: documents,
      ),
    );
    try {
      for (final photo in report.photos) {
        if (stop()) return done();
        if (photo.isMissing) continue;
        final copy = await _copy(
          await _photoSource(photo, propertyId),
          '${folder.path}/photo_${photo.id}.jpg',
          reportPhotoLongEdge,
        );
        if (copy != null) photos[photo.id] = copy;
      }
      final shown = {
        for (final entry in report.workEntries)
          for (final photo in entry.photos)
            if (!photo.isMissing) photo.id: photo,
      };
      for (final photo in shown.values) {
        if (stop()) return done();
        final copy = await _copy(
          await _photoSource(photo, propertyId),
          '${folder.path}/thumbnail_${photo.id}.jpg',
          reportThumbnailLongEdge,
        );
        if (copy != null) thumbnails[photo.id] = copy;
      }
      for (final item in report.documents) {
        if (stop()) return done();
        if (item.mark != ReportDocumentMark.page) continue;
        final copy = await _copy(
          await _documentSource(item.document, propertyId),
          '${folder.path}/document_${item.document.id}.jpg',
          reportPhotoLongEdge,
        );
        if (copy != null) documents[item.document.id] = copy;
      }
    } on Object {
      await ReportCopies(folder, ReportImages.none).delete();
      rethrow;
    }
    return done();
  }

  /// The file a photo's copies are made from, with whether it is the
  /// display copy (upright, no EXIF): the display copy when this phone has
  /// it, else the original; null when it has neither.
  Future<({String path, bool display})?> _photoSource(
    ReportPhoto photo,
    String propertyId,
  ) async {
    FileKey? key(FileKind kind, String extension) {
      try {
        return FileKey(
          kind: kind,
          propertyId: propertyId,
          rowId: photo.id,
          extension: extension,
        );
      } on ArgumentError {
        return null;
      }
    }

    final display = key(FileKind.photoDisplay, 'jpg');
    if (display != null && await store.exists(display)) {
      return (path: (await store.open(display)).path, display: true);
    }
    final type = switch (photo.mimeType) {
      final mime? => PhotoType.fromMimeType(mime),
      null => null,
    };
    final original = type == null
        ? null
        : key(FileKind.photoOriginal, type.extension);
    if (original != null && await store.exists(original)) {
      return (path: (await store.open(original)).path, display: false);
    }
    return null;
  }

  /// A document's file, which may be turned by its EXIF orientation.
  Future<({String path, bool display})?> _documentSource(
    ReportDocument document,
    String propertyId,
  ) async {
    final extension = storedDocumentExtension(
      document.fileName,
      document.mimeType,
    );
    if (extension == null) return null;
    try {
      final key = FileKey(
        kind: FileKind.document,
        propertyId: propertyId,
        rowId: document.id,
        extension: extension,
      );
      if (!await store.exists(key)) return null;
      return (path: (await store.open(key)).path, display: false);
    } on ArgumentError {
      return null;
    }
  }

  /// A copy of [source] at [target], [longEdge] on its long edge; null,
  /// leaving no file, when it can't be made.
  Future<ReportImageCopy?> _copy(
    ({String path, bool display})? source,
    String target,
    int longEdge,
  ) async {
    if (source == null) return null;
    // A display copy is stored upright, so its header's size is its size;
    // an original may be turned by its EXIF orientation.
    final upright = source.display
        ? await sizes.read(source.path)
        : await sizes.readUpright(source.path) ?? await sizes.read(source.path);
    if (upright == null) return null;
    final bytes = await copyMaker.make(
      sourcePath: source.path,
      targetPath: target,
      size: reportCopySize(upright, longEdge),
      quality: reportCopyJpegQuality,
    );
    final made = bytes == null ? null : await sizes.read(target);
    if (bytes == null || made == null) {
      await _deleteQuietly(target);
      return null;
    }
    return ReportImageCopy(
      path: target,
      width: made.width,
      height: made.height,
      bytes: await File(target).length(),
    );
  }
}

Future<void> _deleteQuietly(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // Its folder goes after the build.
  }
}
