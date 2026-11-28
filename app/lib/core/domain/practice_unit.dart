/// Units a practice's amount is measured in (LOG-3).
///
/// Persist by [name], never by index.
enum PracticeUnit {
  acres,
  miles,
  each,
  gallons,
  hours,
  head;

  /// User-facing label: the same lowercase word, never made singular.
  String get label => name;

  /// The unit whose [name] is [name].
  ///
  /// Throws a [FormatException] for an unknown name.
  static PracticeUnit fromName(String name) {
    final unit = values.asNameMap()[name];
    if (unit == null) {
      throw FormatException('Unknown unit "$name"', name);
    }
    return unit;
  }
}
