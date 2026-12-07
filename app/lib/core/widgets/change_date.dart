import 'package:material_ui/material_ui.dart';

import '../domain/map/change_box.dart';
import '../domain/map/placement_changes.dart';

/// The first day "Change date" offers when an answer's limits have none
/// (a place from the beginning): Jan 1, 1900.
final changeDateEarliest = DateTime(1900);

/// "Change date" (S05-4 AC2; design 6.1): Flutter's date picker, offering
/// only the days of [limits] (both ends included; with no first day, from
/// [changeDateEarliest]), opened on [initial] (kept inside the limits),
/// with the helper "Not sure of the day? Use Jan 1 of that year." Returns
/// the day picked as a date-only UTC value (D2), or null when canceled.
///
/// The picker keeps its dialog in a `SafeArea` (QA round 14), so it needs
/// no row on S04-43's guard list.
Future<DateTime?> pickChangeDate(
  BuildContext context, {
  required DateLimits limits,
  required DateTime initial,
}) async {
  final firstLimit = limits.first;
  final first = firstLimit == null
      ? changeDateEarliest
      : DateTime(firstLimit.year, firstLimit.month, firstLimit.day);
  final last = DateTime(limits.last.year, limits.last.month, limits.last.day);
  var start = DateTime(initial.year, initial.month, initial.day);
  if (start.isBefore(first)) start = first;
  if (start.isAfter(last)) start = last;
  final picked = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: first,
    lastDate: last,
    helpText: ChangeBoxTexts.changeDateHelp,
  );
  if (picked == null) return null;
  return DateTime.utc(picked.year, picked.month, picked.day);
}
