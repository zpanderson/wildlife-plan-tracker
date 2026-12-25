/// Whether a form has changes to lose, and the words of the question that
/// asks before they are lost (D31, S04-19).
///
/// A form gives one snapshot of its raw inputs: each text field's text as
/// typed and each selection, as a list (or a record of plain values). It is
/// taken when the form opens and compared with the inputs now. Typing a
/// letter and deleting it is no change, and neither is choosing another
/// value and then the first one again. A form holding invalid text can't
/// build its `…Fields`, and none of them has value equality, so they are
/// never compared (overview design 5.1).
library;

import 'formatting.dart' show cappedList;
import 'photos/photo_messages.dart' show discardLabel, keepEditingLabel;

/// The texts of "Discard changes?" (S04-19 AC2).
abstract final class DiscardTexts {
  static const title = 'Discard changes?';
  static const text = "What you changed here won't be saved.";

  /// [text], and that the [places] added to the map meanwhile stay there
  /// (S15-6, S15-7; D103).
  static String withPlaces(String text, List<String> places) => places.isEmpty
      ? text
      : '$text ${cappedList(places)} '
            '${places.length == 1 ? 'stays' : 'stay'} on the map.';
  static const keepEditing = keepEditingLabel;
  static const discard = discardLabel;

  /// Back or a tapped reminder while Save runs, on a form with no words of
  /// its own: the property form, the feature form, the chore editor and
  /// the practice editor (S04-34 AC10). The entry form keeps its own
  /// (S04-25).
  static const saving = "Saving… The form closes when it's saved.";
}

/// Whether a form's inputs [now] differ from its snapshot [opened] (AC1).
///
/// Lists compare item by item in order, sets and maps by their contents
/// (a set of chosen ids, say), and anything else with `==`. Records compare
/// with `==` too, so a record holds plain values: put a list of inputs in a
/// list, not in a record. Text is compared as typed, not trimmed.
bool inputsChanged(Object? opened, Object? now) => !_same(opened, now);

bool _same(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_same(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Set && b is Set) {
    if (a.length != b.length) return false;
    return a.every((item) => b.any((other) => _same(item, other)));
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      if (!b.containsKey(key) || !_same(value, b[key])) return false;
    }
    return true;
  }
  if (a is List || b is List || a is Set || b is Set || a is Map || b is Map) {
    return false;
  }
  return a == b;
}
