/// Whether the appraisal district requires an annual report (CAD-2).
/// Persisted by name.
enum ReportRequirement {
  /// Not known yet: "Unknown, check with your appraisal district".
  unknown,
  required,
  notRequired;

  /// The value named [name]; throws a [FormatException] for any other text.
  static ReportRequirement fromName(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => throw FormatException('Unknown report requirement', name),
  );
}
