/// An item's lines about the year's standing setup (the questions file's
/// `yearFirst`; docs/design/log-details.md 6.2, 6.7): "Total acres in food
/// plots", "Fenced", "Irrigated". Log work's row counts them, the item's
/// editor shows them first and the review marks the empty ones, so all three
/// read them here. Pure.
library;

import '../details/work_details.dart';
import 'form_definition.dart';

/// One line to fill in: a field of the form, or several asked together.
final class SetupLine {
  SetupLine({required List<FormFieldDef> fields, this.words})
    : fields = List.unmodifiable(fields);

  /// The fields, in the questions file's order; never empty.
  final List<FormFieldDef> fields;

  /// What is asked, in plain words; null when the form's own are used.
  final String? words;
}

/// [item]'s setup lines for [sets], in the questions file's order, each
/// once: two sets may ask the same lines (waterers and water checks). A
/// field the form lacks is skipped, and a line with none left is no line.
List<SetupLine> setupLinesOf(FormItem item, Iterable<DetailSet> sets) {
  final fields = {for (final field in _walk(item.fields)) field.fullKey: field};
  final lines = <String, SetupLine>{};
  for (final set in sets) {
    for (final asked in set.yearFirst) {
      final here = [for (final key in asked.fields) ?fields[key]];
      if (here.isEmpty) continue;
      lines.putIfAbsent(
        here.first.fullKey,
        () => SetupLine(fields: here, words: asked.label),
      );
    }
  }
  return lines.values.toList();
}

/// The full keys of the fields of [form]'s item [itemKey].
Set<String> itemFieldKeys(FormDefinition form, String itemKey) => {
  for (final item in form.allItems)
    if (item.key == itemKey)
      for (final field in _walk(item.fields)) field.fullKey,
};

/// The item of [form] that [set]'s setup lines are in, or null when it asks
/// none that the form has.
FormItem? setupItemOf(FormDefinition form, DetailSet set) {
  if (set.yearFirst.isEmpty) return null;
  for (final item in form.allItems) {
    if (setupLinesOf(item, [set]).isNotEmpty) return item;
  }
  return null;
}

/// Log work's row (S11-1): "About your food plots in 2026 · 1 of 3
/// answered"; without the count while the year's form isn't worked out.
String setupRowText(
  String about,
  int year,
  ({int answered, int total})? count,
) => [
  'About $about in $year',
  if (count case (:final answered, :final total))
    '$answered of $total answered',
].join(' · ');

Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
  for (final field in fields) {
    yield field;
    yield* _walk(field.fields);
  }
}
