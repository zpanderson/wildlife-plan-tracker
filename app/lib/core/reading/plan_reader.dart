/// The seam every reader of an attached plan is behind (S14-3; D95;
/// plan-reading design 6.2): Word fields, then PDF text, then a scan.
library;

import '../domain/plan_reading/plan_reading.dart';

/// One of a plan version's attached files, as a reader is given it.
final class PlanSourceFile {
  const PlanSourceFile({required this.name, required this.path});

  /// The name the person knows it by, with its extension.
  final String name;

  /// Where it is on the phone.
  final String path;
}

abstract interface class PlanReader {
  /// Whether this reader reads this kind of file, by its name.
  bool reads(PlanSourceFile file);

  /// What [file] says. Never throws: a file that can't be read gives a
  /// [PlanReading] whose outcome says why. Reads only [file] and changes
  /// nothing.
  Future<PlanReading> read(PlanSourceFile file);
}
