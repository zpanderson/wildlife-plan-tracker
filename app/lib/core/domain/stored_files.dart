/// Where the app's stored files live, worked out from checked ids (S03-23,
/// D12, F7). A file's path is built from its kind, its property id, its row
/// id and its extension, and is never read from a row: once rows arrive
/// from a backup or another phone, a stored path is untrusted input.
library;

import 'plan_document.dart';

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Whether [value] has the shape of a UUID (any version, either case), so
/// it can be part of a path: hex digits and hyphens only.
bool isUuid(String value) => _uuid.hasMatch(value);

/// The extensions of S02-10 AC1's file types, lowercase.
final List<String> _planExtensions = List.unmodifiable([
  for (final type in planFileTypes) ...type.extensions,
]);

/// What a stored file is. Each kind has its folder and the extensions it
/// allows.
enum FileKind {
  /// A plan version's document or page photo (S01-8, S02-10, S02-11).
  planFile,

  /// A receipt or other document kept with a property or entry. Its list
  /// is the plan files' for now; S03-18 sets its own.
  document,

  /// A photo as taken or imported (S03-15).
  photoOriginal,

  /// A photo's smaller copy for showing on the phone (S03-15).
  photoDisplay,

  /// A built annual report's PDF (S06-1, D51).
  report;

  /// The lowercase extensions, without the dot, a file of this kind may
  /// have.
  List<String> get extensions => switch (this) {
    planFile || document => _planExtensions,
    photoOriginal => const ['jpg', 'jpeg', 'png', 'heic', 'heif'],
    photoDisplay => const ['jpg'],
    report => const ['pdf'],
  };
}

/// The folders, under the app's folder, that hold stored files. The start-up
/// sweep looks only in these.
const storedFileFolders = ['documents', 'photos', 'reports'];

/// One stored file, named by checked parts. The only way to a path in the
/// file store.
final class FileKey {
  /// Throws an [ArgumentError] when [propertyId] or [rowId] isn't a UUID,
  /// or [extension] isn't one of [kind]'s (lowercase, without the dot).
  FileKey({
    required this.kind,
    required this.propertyId,
    required this.rowId,
    required this.extension,
  }) {
    if (!isUuid(propertyId)) {
      throw ArgumentError.value(propertyId, 'propertyId', 'not a UUID');
    }
    if (!isUuid(rowId)) {
      throw ArgumentError.value(rowId, 'rowId', 'not a UUID');
    }
    if (!kind.extensions.contains(extension)) {
      throw ArgumentError.value(
        extension,
        'extension',
        'not allowed for ${kind.name}',
      );
    }
  }

  /// The key whose [relativePath] is exactly [relativePath], or null when
  /// the store would never build that path (S03-26 AC5): a path from a
  /// backup is checked here before anything is written. Plan files and
  /// documents share a folder, so a `documents/` path comes back as a
  /// [FileKind.planFile] key; the path, which is all a restore needs, is
  /// the same.
  static FileKey? tryParse(String relativePath) {
    final parts = relativePath.split('/');
    final (FileKind kind, String propertyId, String name) = switch (parts) {
      ['documents', final property, final name] => (
        FileKind.planFile,
        property,
        name,
      ),
      ['photos', final property, 'display', final name] => (
        FileKind.photoDisplay,
        property,
        name,
      ),
      ['photos', final property, final name] => (
        FileKind.photoOriginal,
        property,
        name,
      ),
      ['reports', final property, final name] => (
        FileKind.report,
        property,
        name,
      ),
      _ => (FileKind.planFile, '', ''),
    };
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return null;
    final rowId = name.substring(0, dot);
    final extension = name.substring(dot + 1);
    if (!isUuid(propertyId) ||
        !isUuid(rowId) ||
        !kind.extensions.contains(extension)) {
      return null;
    }
    final key = FileKey(
      kind: kind,
      propertyId: propertyId,
      rowId: rowId,
      extension: extension,
    );
    return key.relativePath == relativePath ? key : null;
  }

  final FileKind kind;
  final String propertyId;
  final String rowId;
  final String extension;

  /// The path under the app's folder, with `/` separators:
  /// - plan files and documents: `documents/<propertyId>/<rowId>.<ext>`
  ///   (S01-8);
  /// - photos: `photos/<propertyId>/<rowId>.<ext>`, and their display
  ///   copies `photos/<propertyId>/display/<rowId>.jpg` (S03-15);
  /// - built reports: `reports/<propertyId>/<rowId>.pdf` (S06-1).
  String get relativePath => switch (kind) {
    FileKind.planFile ||
    FileKind.document => 'documents/$propertyId/$rowId.$extension',
    FileKind.photoOriginal => 'photos/$propertyId/$rowId.$extension',
    FileKind.photoDisplay => 'photos/$propertyId/display/$rowId.$extension',
    FileKind.report => 'reports/$propertyId/$rowId.$extension',
  };

  @override
  bool operator ==(Object other) =>
      other is FileKey &&
      other.kind == kind &&
      other.propertyId == propertyId &&
      other.rowId == rowId &&
      other.extension == extension;

  @override
  int get hashCode => Object.hash(kind, propertyId, rowId, extension);

  @override
  String toString() => 'FileKey($relativePath)';
}

/// The extension a stored document's copy was saved with, worked out from
/// its row as S01-8 and S02-10 chose it at save: the lowercase extension of
/// its [fileName], or else the first extension of its [mimeType]'s type.
/// Null when neither is known.
String? storedDocumentExtension(String fileName, String? mimeType) =>
    planDocumentExtension(fileName) ??
    storedFileType(fileName, mimeType)?.extensions.first;

/// How long a file no row names is kept, so a copy whose row is still being
/// saved is never taken (S03-23 AC3).
const unnamedFileGrace = Duration(days: 1);

/// How long a deleted photo's files are kept, so restoring its entry or
/// feature (LOG-10) can bring them back (Q63, S03-15 AC10). Files of a row
/// deleted longer ago than this are deleted; its row stays. A deleted
/// receipt's, document's (S03-18) or built report's (S06-1) file too.
const deletedFileRetention = Duration(days: 30);

/// Whether the files of a row deleted at [deletedAt] are past
/// [deletedFileRetention] at [now]. Exactly 30 days is kept.
bool isPastRetention(DateTime deletedAt, DateTime now) =>
    now.difference(deletedAt) > deletedFileRetention;

/// What the start-up sweep deletes (S03-23 AC3).
final class FileSweepRule {
  const FileSweepRule({
    required this.named,
    required this.released,
    required this.now,
    this.namedStems = const {},
    this.releasedStems = const {},
  });

  /// The paths of files a row names, deleted or not, that keep their file.
  final Set<String> named;

  /// The paths of plan files whose `documents` row is deleted and linked by
  /// no version: deleted whatever their age, catching a copy that the
  /// after-commit delete missed.
  final Set<String> released;

  /// The time the sweep runs (UTC).
  final DateTime now;

  /// Paths without their extension (`photos/<propertyId>/<rowId>`,
  /// `documents/<propertyId>/<rowId>`) whose file a row names whatever its
  /// extension: a photo's original or a document's file, even of a type
  /// this version doesn't know (observations 196 and 231, D16, O15), so a
  /// newer version's file arriving by restore or sync is never lost here.
  final Set<String> namedStems;

  /// Paths without their extension whose files are released: a photo, a
  /// receipt or a property document deleted more than
  /// [deletedFileRetention] ago, or a released plan file, whatever its
  /// type.
  final Set<String> releasedStems;

  /// Whether the file at [relativePath], last modified at [modified], is
  /// deleted: a released file, or a file no row names that is older than
  /// [unnamedFileGrace]. Anything else is kept.
  bool removes(String relativePath, DateTime modified) {
    if (released.contains(relativePath)) return true;
    if (named.contains(relativePath)) return false;
    final stem = pathStem(relativePath);
    if (stem != null) {
      if (releasedStems.contains(stem)) return true;
      if (namedStems.contains(stem)) return false;
    }
    return now.difference(modified) > unnamedFileGrace;
  }
}

/// [relativePath] without the extension of its last part, or null when it
/// has none: `photos/p/r.avif` gives `photos/p/r`.
String? pathStem(String relativePath) {
  final slash = relativePath.lastIndexOf('/');
  final dot = relativePath.lastIndexOf('.');
  return dot > slash + 1 ? relativePath.substring(0, dot) : null;
}

/// The stem every original of photo [rowId] of [propertyId] has,
/// `photos/<propertyId>/<rowId>`, or null when the ids aren't UUIDs.
String? photoOriginalStem(String propertyId, String rowId) =>
    isUuid(propertyId) && isUuid(rowId) ? 'photos/$propertyId/$rowId' : null;

/// The stem every file of built report [rowId] of [propertyId] has,
/// `reports/<propertyId>/<rowId>`, whatever its extension, or null when
/// the ids aren't UUIDs (S06-1; D16, O15).
String? reportStem(String propertyId, String rowId) =>
    isUuid(propertyId) && isUuid(rowId) ? 'reports/$propertyId/$rowId' : null;

/// The stem every file of document [rowId] of [propertyId] has,
/// `documents/<propertyId>/<rowId>`, whatever its type, or null when the
/// ids aren't UUIDs (observation 231, D16, O15).
String? documentStem(String propertyId, String rowId) =>
    isUuid(propertyId) && isUuid(rowId) ? 'documents/$propertyId/$rowId' : null;
