/// What a stored document is. Persist by [name], never by index.
enum DocumentKind {
  /// The plan's source PDF or DOCX (PLN-3).
  planSource,
  receipt,
  letter,
  other;

  /// The kind whose [name] is [name].
  ///
  /// Throws a [FormatException] for an unknown name.
  static DocumentKind fromName(String name) {
    final kind = values.asNameMap()[name];
    if (kind == null) {
      throw FormatException('Unknown document kind "$name"', name);
    }
    return kind;
  }
}
