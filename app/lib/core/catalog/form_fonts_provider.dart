import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/report/font_metrics.dart';

/// The bundled Liberation fonts' metrics (S06-10, O65), read once from the
/// asset bundle: what `layoutForm` measures the form's pages with, so the
/// review (S06-8 AC8) knows the page to sign and how many pages the form
/// will have before a build.
///
/// It never retries: reading the same bundled assets again can't fix a
/// file that doesn't parse, so a failure becomes an `AsyncError` at once.
final formFontsProvider = FutureProvider<FormFonts>((ref) async {
  final metrics = <FormFontFile, FontMetrics>{};
  for (final file in FormFontFile.values) {
    final bytes = await rootBundle.load(file.asset);
    metrics[file] = FontMetrics.parse(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  }
  return FormFonts(metrics);
}, retry: (_, _) => null);
