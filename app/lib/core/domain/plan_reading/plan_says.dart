/// Whether what is entered is still what the attached plan says, for the
/// wizard's "From your plan" (S14-4; plan-reading design 6.1).
library;

import '../activity.dart';
import '../practice_unit.dart';
import '../text_input.dart';
import 'plan_form.dart';
import 'plan_reading.dart';

/// What the draft's attached plan forms say. With none that could be read,
/// everything here is false or empty, and the wizard is as it is without
/// reading.
final class PlanSays {
  const PlanSays(this.readings);

  final List<PlanReading> readings;

  Iterable<String> _values(PlanReading reading, PlanField field) => [
    for (final read in reading.values)
      if (read.target == field) ?read.value,
  ];

  /// Whether the plan gives [field] this [value], as the reading writes it.
  bool value(PlanField field, String? value) {
    if (value == null || value.trim().isEmpty) return false;
    final entered = collapseSpaces(value);
    return readings.any(
      (r) => _values(r, field).any((v) => collapseSpaces(v) == entered),
    );
  }

  /// Whether the plan gives [field] this [number].
  bool number(PlanField field, double? number) =>
      number != null &&
      readings.any(
        (r) => _values(r, field).any((v) => double.tryParse(v) == number),
      );

  /// Whether the plan's list for [field] is exactly [values], in any order.
  bool list(PlanField field, Iterable<String> values) {
    Set<String> keys(Iterable<String> list) => {
      for (final v in list) collapseSpaces(v).toLowerCase(),
    };
    final entered = keys(values);
    return entered.isNotEmpty &&
        readings.any((r) {
          final said = keys(_values(r, field));
          return said.length == entered.length && said.containsAll(entered);
        });
  }

  /// What the plan says of the catalog practice [catalogKey] under
  /// [activity]; empty for a practice in the plan's own words.
  List<ReadPractice> practices(Activity activity, String? catalogKey) => [
    if (catalogKey != null)
      for (final reading in readings)
        for (final practice in reading.practices)
          if (practice.activity == activity &&
              practice.choices.contains(catalogKey))
            practice,
  ];

  /// Whether a practice's [target] in [unit] is the plan's.
  bool amount(
    Activity activity,
    String? catalogKey,
    double? target,
    PracticeUnit? unit,
  ) =>
      target != null &&
      practices(
        activity,
        catalogKey,
      ).any((p) => p.amount?.value == target && p.amount?.unit == unit);

  /// Whether a practice of the draft is still the plan's: the plan names
  /// it, and gives it this target or none.
  bool practice(
    Activity activity,
    String? catalogKey,
    double? target,
    PracticeUnit unit,
  ) => practices(activity, catalogKey).any(
    (p) =>
        p.amount?.value == null ||
        p.amount!.value == target && p.amount!.unit == unit,
  );
}
