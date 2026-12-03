import 'dart:io';

import '../data/database.dart';
import '../data/mappers.dart';
import 'file_store.dart';

/// The copy of [document] in [store], at the path built from its checked
/// ids (S03-23, D12), to hand to another app. Its stored `local_path` is
/// never read. Null when the row names no file the store can reach (ids
/// that aren't UUIDs, or an unknown type): the app treats that as a missing
/// file.
Future<File?> documentFile(FileStore store, Document document) async {
  final key = document.fileKey;
  return key == null ? null : store.open(key);
}
