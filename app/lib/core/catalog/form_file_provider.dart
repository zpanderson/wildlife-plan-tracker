import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/plan_reading/plan_form.dart';
import '../domain/report/form_definition.dart';
import 'form_file.dart';
import 'plan_form_file.dart';

/// Asset path of TPWD's annual report form (declared in `pubspec.yaml`,
/// S06-2). The logo's path is not here: it comes only from the form's file
/// (S06-2 AC6).
const pwd888AssetPath = 'assets/forms/pwd_888.json';

/// Asset path of TPWD's plan form (S14-1), whose filled copies the app
/// reads.
const pwd885AssetPath = 'assets/forms/pwd_885.json';

/// TPWD's annual report form (PWD-888), loaded once from the asset bundle.
///
/// It never retries: reading the same bundled asset again can't fix a
/// parse error, so a broken file becomes an `AsyncError` at once (D01-1).
/// The bytes are decoded here rather than by `loadString`, which hands a
/// file this size (over 50 KB) to another isolate.
final formDefinitionProvider = FutureProvider<FormDefinition>(
  (ref) async => parseFormDefinition(await _loadText(pwd888AssetPath)),
  retry: (_, _) => null,
);

/// TPWD's plan form (PWD-885), loaded once, when a plan is first read, as
/// [formDefinitionProvider] loads the report form.
final planFormProvider = FutureProvider<PlanForm>(
  (ref) async => parsePlanForm(await _loadText(pwd885AssetPath)),
  retry: (_, _) => null,
);

Future<String> _loadText(String path) async {
  final bytes = await rootBundle.load(path);
  return utf8.decode(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
}
