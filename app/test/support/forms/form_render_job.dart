// A render job of the bundled form, for the renderer's tests (S06-11).
// Tests run from app/.
import 'dart:io';

import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_properties.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

import 'form_fonts.dart';

/// The bundled form laid out with [values], as a job for 2026's report of
/// the property named [propertyName].
RenderJob formRenderJob([
  Map<String, String> values = const {},
  String propertyName = 'Home Ranch',
]) {
  final form = bundledForm();
  return RenderJob(
    form: layoutForm(form, values, bundledFormFonts()),
    fonts: {
      for (final file in FormFontFile.values)
        file: File(file.asset).readAsBytesSync(),
    },
    logo: File(form.logo!.asset).readAsBytesSync(),
    properties: reportProperties(
      year: 2026,
      propertyName: propertyName,
      form: form,
      appVersion: '0.6.0+7',
    ),
  );
}
