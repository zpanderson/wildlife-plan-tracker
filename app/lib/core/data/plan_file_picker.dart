import 'package:file_picker/file_picker.dart';

import '../domain/plan_document.dart';

/// A file the user picked, before it is copied into app storage.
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

/// Lets the user pick a plan document (IMP-1). Widget tests use a fake.
abstract interface class PlanFilePicker {
  /// The picked file, or null when the user cancelled.
  Future<PickedFile?> pickPlanDocument();
}

/// [PlanFilePicker] on the system file picker, filtered to PDF and DOCX.
///
/// Some pickers ignore the filter, so callers check the extension again
/// with `planDocumentExtension`.
class SystemPlanFilePicker implements PlanFilePicker {
  const SystemPlanFilePicker();

  @override
  Future<PickedFile?> pickPlanDocument() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: planDocumentExtensions,
    );
    if (file == null) return null;
    return PickedFile(
      name: file.name,
      sizeBytes: file.lengthSync(),
      openRead: file.readAsByteStream,
    );
  }
}
