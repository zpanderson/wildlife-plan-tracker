import 'package:file_picker/file_picker.dart';

/// A file the user picked, before it is copied into app storage.
///
/// Everything here comes from the picker or the app that provides the file,
/// so it is untrusted: the name is only shown and checked for its type
/// (never used as a path), and the size may be missing or wrong, so the
/// copy is measured too.
final class PickedFile {
  const PickedFile({
    required this.name,
    required this.openRead,
    this.sizeBytes,
  });

  /// The original file name, e.g. "Plan 2024.PDF".
  final String name;

  /// The size the picker reported, if any.
  final int? sizeBytes;

  /// Reads the file's bytes.
  final Stream<List<int>> Function() openRead;
}

/// Lets the user pick a plan's files (IMP-1): documents or page photos.
/// Widget tests use a fake.
abstract interface class PlanFilePicker {
  /// The files the user picked, in the picker's order, or null when they
  /// cancelled.
  ///
  /// The picker offers files with [extensions] (lowercase, without the
  /// dot). Some pickers ignore the filter, so callers check each file's
  /// type again. [allowMultiple] lets several files be picked at once.
  Future<List<PickedFile>?> pickFiles({
    required List<String> extensions,
    required bool allowMultiple,
  });
}

/// [PlanFilePicker] on the system file picker (`file_picker`). On Android
/// this is the system's document picker, which can also show Google Drive
/// when the Drive app is installed; the app calls no Google API.
class SystemPlanFilePicker implements PlanFilePicker {
  const SystemPlanFilePicker();

  @override
  Future<List<PickedFile>?> pickFiles({
    required List<String> extensions,
    required bool allowMultiple,
  }) async {
    // file_picker 13: pickFiles always allows several files and returns an
    // empty list when cancelled; pickFile picks one, or null.
    final List<PlatformFile> files;
    if (allowMultiple) {
      files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: extensions,
      );
    } else {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: extensions,
      );
      files = [?file];
    }
    if (files.isEmpty) return null;
    return [
      for (final file in files)
        PickedFile(
          name: file.name,
          sizeBytes: file.lengthSync(),
          openRead: file.readAsByteStream,
        ),
    ];
  }
}
