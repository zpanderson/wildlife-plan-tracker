/// Rules for a plan version's attached files (S01-8, S02-10, S02-11; IMP-1,
/// PLN-3): documents and page photos in one ordered list (Q41), their types,
/// the limits (Q42) and the texts that describe them.
library;

import 'package:characters/characters.dart';
import 'package:intl/intl.dart';

/// What an attached file is. A file's kind comes from its extension, never
/// from the button that picked it (S02-11).
enum PlanFileKind {
  /// PDF, Word, OpenDocument text, RTF or text.
  document,

  /// A photo or scan of the plan's pages: attached as a page photo.
  image,
}

/// One row of S02-10 AC1's table: the extensions of a file type, its kind,
/// the MIME type stored for it and the name the user sees.
final class PlanFileType {
  const PlanFileType(this.extensions, this.kind, this.mimeType, this.typeName);

  /// Lowercase, without the dot.
  final List<String> extensions;
  final PlanFileKind kind;
  final String mimeType;

  /// As in "No app on this phone can open RTF files." (S02-10 AC7).
  final String typeName;

  @override
  String toString() => 'PlanFileType($typeName, $mimeType)';
}

/// Every file type a plan version can hold (S02-10 AC1, Q40).
const planFileTypes = [
  PlanFileType(['pdf'], PlanFileKind.document, 'application/pdf', 'PDF'),
  PlanFileType(['doc'], PlanFileKind.document, 'application/msword', 'Word'),
  PlanFileType(
    ['docx'],
    PlanFileKind.document,
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'Word',
  ),
  PlanFileType(
    ['odt'],
    PlanFileKind.document,
    'application/vnd.oasis.opendocument.text',
    'OpenDocument text',
  ),
  PlanFileType(['rtf'], PlanFileKind.document, 'application/rtf', 'RTF'),
  PlanFileType(['txt'], PlanFileKind.document, 'text/plain', 'text'),
  PlanFileType(['jpg', 'jpeg'], PlanFileKind.image, 'image/jpeg', 'JPEG'),
  PlanFileType(['png'], PlanFileKind.image, 'image/png', 'PNG'),
  PlanFileType(['heic'], PlanFileKind.image, 'image/heic', 'HEIC'),
  PlanFileType(['heif'], PlanFileKind.image, 'image/heif', 'HEIC'),
  PlanFileType(['tif', 'tiff'], PlanFileKind.image, 'image/tiff', 'TIFF'),
];

/// The extensions a picker offers for [kind]: "Choose documents" asks for
/// the six document extensions, "Choose page photos" for the image ones.
List<String> planFileExtensions(PlanFileKind kind) => [
  for (final type in planFileTypes)
    if (type.kind == kind) ...type.extensions,
];

final _typesByExtension = {
  for (final type in planFileTypes)
    for (final extension in type.extensions) extension: type,
};

/// The lowercase extension of [fileName] when S02-10 AC1 knows it ("Plan
/// 2024.PDF" gives "pdf", "Scan 3.TIFF" gives "tiff"), or null. A name with
/// no extension ("Plan", "Plan.") or nothing before the dot (".pdf") gives
/// null.
String? planDocumentExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0 || dot == fileName.length - 1) return null;
  final extension = fileName.substring(dot + 1).toLowerCase();
  return _typesByExtension.containsKey(extension) ? extension : null;
}

/// The type of [fileName] from its extension, ignoring case (S02-10 AC1), or
/// null for a type the app doesn't attach.
PlanFileType? planDocumentType(String fileName) {
  final extension = planDocumentExtension(fileName);
  return extension == null ? null : _typesByExtension[extension];
}

/// The type of a stored file: from its name, or else its stored MIME type.
/// Null when neither is known.
PlanFileType? storedFileType(String fileName, String? mimeType) =>
    planDocumentType(fileName) ??
    planFileTypes.where((t) => t.mimeType == mimeType).firstOrNull;

/// The kind of a stored file (see [storedFileType]); a document when its
/// type isn't known.
PlanFileKind storedFileKind(String fileName, String? mimeType) =>
    storedFileType(fileName, mimeType)?.kind ?? PlanFileKind.document;

/// The longest file name kept, in characters (grapheme clusters).
const maxPlanFileNameLength = 255;

/// A file name from the picker, which can't be trusted, as it is stored and
/// shown: the part after the last `/` or `\`, without control characters or
/// bidirectional formatting characters (which can make "Plan.exe" look like
/// "Plan.pdf"), and trimmed. A name over [maxPlanFileNameLength] characters
/// is shortened in the middle, keeping its extension. An empty result is
/// "Unnamed file".
String planFileName(String pickedName) {
  final segments = pickedName.split(RegExp(r'[/\\]'));
  final cleaned = segments.last
      .replaceAll(RegExp(r'[\x00-\x1f\x7f-\x9f]'), '')
      .replaceAll(RegExp(r'[\u200e\u200f\u202a-\u202e\u2066-\u2069]'), '')
      .trim();
  if (cleaned.isEmpty) return 'Unnamed file';
  final characters = cleaned.characters;
  if (characters.length <= maxPlanFileNameLength) return cleaned;
  final dot = cleaned.lastIndexOf('.');
  final tail = dot > 0 && cleaned.length - dot <= 6
      ? cleaned.substring(dot)
      : '';
  final head = characters
      .take(maxPlanFileNameLength - tail.characters.length - 1)
      .toString();
  return '$head…$tail';
}

// Limits (Q42). MB is 1,000,000 bytes, as in [formatFileSize].

/// The largest file that can be attached: 50 MB.
const maxPlanFileBytes = 50000000;

/// The most files one plan version can hold, documents and page photos
/// together.
const maxPlanFiles = 100;

/// The most bytes one plan version's files can take together: 300 MB.
const maxPlanFilesTotalBytes = 300000000;

String _megabytes(int bytes) => '${bytes ~/ 1000000} MB';

/// "Plan.pdf is larger than 50 MB, so it can't be attached." (S02-10 AC5)
String fileTooLargeMessage(String fileName) =>
    "$fileName is larger than ${_megabytes(maxPlanFileBytes)}, so it can't "
    'be attached.';

/// Shown when a pick would make more than [maxPlanFiles] files.
const tooManyFilesMessage =
    'A plan can have up to $maxPlanFiles attached files, counting documents '
    'and page photos together.';

/// Shown when a pick would take the files past [maxPlanFilesTotalBytes].
final tooManyBytesMessage =
    "These files would take the plan's attachments past "
    '${_megabytes(maxPlanFilesTotalBytes)}. Remove some files or attach '
    'smaller ones.';

/// A picked file's name and its size in bytes, when known.
typedef PickedSize = ({String name, int? bytes});

/// Checks a pick against the limits (S02-10 AC5, S02-11 AC6), counting
/// every file already attached to the plan version ([attachedSizes], in
/// bytes), documents and page photos alike (Q42). Returns the message of
/// the first limit passed, in this order: a file over 50 MB, more than 100
/// files, more than 300 MB in all. Null when the pick fits.
///
/// A size that isn't known (null or negative) passes the per-file check and
/// counts as 0 bytes; the caller checks the copy's size again.
String? checkAttachmentLimits({
  required List<int> attachedSizes,
  required List<PickedSize> pickedSizes,
}) {
  int known(int? bytes) => bytes == null || bytes < 0 ? 0 : bytes;
  for (final picked in pickedSizes) {
    if (known(picked.bytes) > maxPlanFileBytes) {
      return fileTooLargeMessage(picked.name);
    }
  }
  if (attachedSizes.length + pickedSizes.length > maxPlanFiles) {
    return tooManyFilesMessage;
  }
  var total = 0;
  for (final bytes in attachedSizes) {
    total += known(bytes);
  }
  for (final picked in pickedSizes) {
    total += known(picked.bytes);
  }
  return total > maxPlanFilesTotalBytes ? tooManyBytesMessage : null;
}

/// "Plan.pages can't be attached. …" for a file S02-10 AC1 doesn't know
/// (S02-10 AC4, as S02-11 AC7 ends it).
String unsupportedFileMessage(String fileName) =>
    "$fileName can't be attached. Choose PDF, Word (DOC or DOCX), "
    'OpenDocument (ODT), RTF or text (TXT) files, or photos of the pages '
    '(JPG, PNG, HEIC or TIFF).';

/// Shown when no installed app opens a file (S02-10 AC7): "No app on this
/// phone can open RTF files. …", or "… this file. …" when its type isn't
/// known.
String noAppToOpenMessage(String? typeName) {
  final what = typeName == null ? 'this file' : '$typeName files';
  return 'No app on this phone can open $what. Install one from the Play '
      'Store and try again.';
}

/// Shown when a stored file to open isn't on this phone (S02-10 AC7,
/// S03-18 AC5; S06-22 AC1 for a built report).
const fileNotOnPhoneMessage = 'This file is no longer on this phone.';

/// Shown when opening a stored file fails for any reason but a missing
/// file or no app (S02-10 AC7, S03-18 AC5; S06-13 AC5 for a built report).
const fileOpenFailedMessage = "This file couldn't be opened.";

/// "Document" or "Page photo".
String planFileKindLabel(PlanFileKind kind) => switch (kind) {
  PlanFileKind.document => 'Document',
  PlanFileKind.image => 'Page photo',
};

/// An attached file's subtitle: "Document · 2.4 MB" or "Page photo · 2.1
/// MB" (shared labels).
String planFileSubtitle(PlanFileKind kind, int sizeBytes) =>
    '${planFileKindLabel(kind)} · ${formatFileSize(sizeBytes)}';

/// An attached file's title in the lists and the "Plan document" label: its
/// name, then " (deleted)" when its document row is deleted (S03-31 AC5,
/// AC6; Q110's "(deleted)" form for links to deleted records).
String planFileTitle(String fileName, {required bool deleted}) =>
    deleted ? '$fileName (deleted)' : fileName;

/// Shown instead of opening a file whose document row is deleted, even when
/// its copy is still on the phone (S03-31 AC5).
const deletedPlanFileMessage =
    "This file was deleted, so it's no longer available.";

/// An attached file's title ([planFileTitle]) and kind, for
/// [planDocumentLabel].
typedef PlanFileSummary = ({String fileName, PlanFileKind kind});

/// The "Plan document" summary on Review and the Plan screen (shared
/// labels): the file's name when the only file is a document; otherwise
/// the counts, documents first ("2 documents", "1 page photo", "1 document
/// and 3 page photos"); "No document attached" with none.
String planDocumentLabel(List<PlanFileSummary> files) {
  if (files.isEmpty) return 'No document attached';
  if (files.length == 1 && files.single.kind == PlanFileKind.document) {
    return files.single.fileName;
  }
  final documents = files.where((f) => f.kind == PlanFileKind.document).length;
  final photos = files.length - documents;
  return [
    if (documents > 0) documents == 1 ? '1 document' : '$documents documents',
    if (photos > 0) photos == 1 ? '1 page photo' : '$photos page photos',
  ].join(' and ');
}

const _propertyStays =
    'Property details, such as county and acres, stay on the property. '
    'Places you drew and the boundary stay on the map.';

/// The "Discard this plan import?" dialog's text for [fileCount] attached
/// files (S02-10 AC8).
String discardImportMessage(int fileCount) => switch (fileCount) {
  0 => 'The plan entered in the wizard will be deleted. $_propertyStays',
  1 =>
    'The attached file and the plan entered in the wizard will be deleted. '
        '$_propertyStays',
  _ =>
    'The $fileCount attached files and the plan entered in the wizard will '
        'be deleted. $_propertyStays',
};

final _megabytesFormat = NumberFormat('#,##0.0', 'en_US');

/// A file size in megabytes with one decimal: 2,400,000 bytes is "2.4 MB";
/// anything under 0.1 MB is "<0.1 MB".
String formatFileSize(int bytes) {
  if (bytes < 100000) return '<0.1 MB';
  return '${_megabytesFormat.format(bytes / 1000000)} MB';
}
