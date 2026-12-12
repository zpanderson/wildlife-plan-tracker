// S06-10 AC8's worst case, shared with S06-11 AC4 (T2: no test imports
// another test): the longest allowed value in every field of the bundled
// form, and one longText with a typed line break after every character.
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

/// The worst-case values by full key, and the longText whose every
/// character is a line of its own ([stepped]).
({Map<String, String> values, String stepped}) worstCaseFormValues(
  FormDefinition form,
) {
  const words =
      'Mesquite and cedar cleared, 42.5 acres; '
      'Supercalifragilisticexpialidocious fences ';
  String longest(int length) =>
      (words * (length ~/ words.length + 1)).substring(0, length);
  final values = <String, String>{};
  String? stepped;
  for (final field in form.allFields) {
    switch (field.kind) {
      case FormFieldKind.text:
        values[field.fullKey] = longest(formTextMaxLength);
      case FormFieldKind.longText:
        if (stepped == null) {
          stepped = field.fullKey;
          values[field.fullKey] = [
            for (var i = 0; i < formLongTextMaxLength ~/ 2; i++)
              String.fromCharCode(0x41 + i % 26),
          ].join('\n');
        } else {
          values[field.fullKey] = longest(formLongTextMaxLength);
        }
      case FormFieldKind.check:
        values[field.fullKey] = 'yes';
      case FormFieldKind.choice:
        values[field.fullKey] = field.options.first.key;
      case FormFieldKind.unknown:
        break;
    }
  }
  if (stepped == null) throw StateError('The form has no longText field');
  return (values: values, stepped: stepped);
}
