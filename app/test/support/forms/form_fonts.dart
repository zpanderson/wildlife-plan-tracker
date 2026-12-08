// The bundled form and fonts, read from disk for the form's layout tests
// (S06-10). Tests run from app/.
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

FormFonts? _fonts;
FormDefinition? _form;

/// The five bundled font files' metrics, read once.
FormFonts bundledFormFonts() => _fonts ??= FormFonts({
  for (final file in FormFontFile.values)
    file: FontMetrics.parse(File(file.asset).readAsBytesSync()),
});

/// The bundled PWD-888 form file, parsed once.
FormDefinition bundledForm() => _form ??= parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);

/// The reference table of the blank form, page by page (S06-17, S06-19).
Map<String, Object?> formReference() => jsonDecode(
  File('test/support/forms/pwd_888_reference.json').readAsStringSync(),
) as Map<String, Object?>;
