// A document row's file in the store. It reads a database row, so it lives
// in `core/data/`: `core/platform/` imports nothing from here (D10; S04-35
// AC5).
import 'dart:io';

import '../platform/file_store.dart';
import 'database.dart';
import 'mappers.dart';

/// The copy of [document] in [store], at the path built from its checked
/// ids (S03-23, D12), to hand to another app. Its stored `local_path` is
/// never read. Null when the row names no file the store can reach (ids
/// that aren't UUIDs, or an unknown type): the app treats that as a missing
/// file.
Future<File?> documentFile(FileStore store, Document document) async {
  final key = document.fileKey;
  return key == null ? null : store.open(key);
}
