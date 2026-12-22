import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'work_details_file.dart';

/// Asset path of the bundled questions file (declared in `pubspec.yaml` with
/// the whole catalog folder).
const workDetailsAssetPath = 'assets/catalog/work_details.json';

/// What Log work asks about a job (S10-2), loaded once from the asset
/// bundle.
///
/// It never retries: reading the same bundled asset again can't fix a parse
/// error, so a broken or newer-format file becomes an `AsyncError` at once
/// (D01-1). The bytes are decoded here rather than by `loadString`, which
/// hands a file over 50 KB to another isolate, a size this one can grow to.
final workDetailsProvider = FutureProvider<WorkDetails>((ref) async {
  final bytes = await rootBundle.load(workDetailsAssetPath);
  return parseWorkDetails(
    utf8.decode(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    ),
  );
}, retry: (_, _) => null);
