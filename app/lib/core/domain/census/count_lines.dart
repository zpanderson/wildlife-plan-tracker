/// Counts as lines that add up (S07-3 AC10, AC11; D58; design 6.2 and
/// 6.4): a survey's totals are the sums of its live lines, and a number set
/// in a form or by "Set the count" is written as a difference against the
/// lines as stored, so a tally running on another phone keeps adding.
///
/// Plain values: a [CountLine] is what the rules need of a `census_counts`
/// row (S07-1's repositories hand them out).
library;

/// One `census_counts` row, read.
final class CountLine {
  const CountLine({
    required this.id,
    required this.speciesKey,
    required this.classKey,
    required this.count,
    this.createdAt,
    this.deleted = false,
  });

  final String id;
  final String speciesKey;
  final String classKey;

  /// The whole number on the line.
  final int count;

  /// When the line was made; newest is lowered first.
  final DateTime? createdAt;

  /// Whether the line is soft-deleted (it then adds nothing).
  final bool deleted;

  @override
  String toString() =>
      'CountLine($id, $speciesKey/$classKey, $count${deleted ? ', deleted' : ''})';
}

/// A survey's totals: for each species and class, the sum of its live
/// lines (AC10). Computed, never stored (D7).
final class SurveyTotals {
  SurveyTotals(Map<String, Map<String, int>> counts)
    : _counts = {
        for (final MapEntry(key: species, value: classes) in counts.entries)
          species: Map.unmodifiable(classes),
      };

  /// No counts.
  static final empty = SurveyTotals(const {});

  final Map<String, Map<String, int>> _counts;

  /// The species with at least one live line, in the order first seen.
  Iterable<String> get speciesKeys => _counts.keys;

  /// The count of [speciesKey] and [classKey]: 0 with no live line.
  int count(String speciesKey, String classKey) =>
      _counts[speciesKey]?[classKey] ?? 0;

  /// Every class of [speciesKey] with its count, in the order first seen.
  Map<String, int> classesOf(String speciesKey) =>
      _counts[speciesKey] ?? const {};

  /// Every class of [speciesKey] added up, whatever the class.
  int speciesTotal(String speciesKey) {
    var total = 0;
    for (final count in classesOf(speciesKey).values) {
      total += count;
    }
    return total;
  }

  /// Every line of the survey added up.
  int get total {
    var total = 0;
    for (final species in speciesKeys) {
      total += speciesTotal(species);
    }
    return total;
  }
}

/// [lines]' totals: the sum of each species and class's live lines;
/// deleted lines add nothing (AC10).
SurveyTotals countTotals(Iterable<CountLine> lines) {
  final counts = <String, Map<String, int>>{};
  for (final line in lines) {
    if (line.deleted) continue;
    final classes = counts.putIfAbsent(line.speciesKey, () => {});
    classes[line.classKey] = (classes[line.classKey] ?? 0) + line.count;
  }
  return SurveyTotals(counts);
}

/// A write that brings a species and class to the number given (AC11).
sealed class CountLineWrite {
  const CountLineWrite();
}

/// Add one line holding [count].
final class AddCountLine extends CountLineWrite {
  const AddCountLine(this.count);

  final int count;

  @override
  bool operator ==(Object other) =>
      other is AddCountLine && other.count == count;

  @override
  int get hashCode => count.hashCode;

  @override
  String toString() => 'AddCountLine($count)';
}

/// Lower line [lineId] to [count], above zero.
final class LowerCountLine extends CountLineWrite {
  const LowerCountLine(this.lineId, this.count);

  final String lineId;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is LowerCountLine && other.lineId == lineId && other.count == count;

  @override
  int get hashCode => Object.hash(lineId, count);

  @override
  String toString() => 'LowerCountLine($lineId, $count)';
}

/// Soft-delete line [lineId]: it reached zero.
final class DeleteCountLine extends CountLineWrite {
  const DeleteCountLine(this.lineId);

  final String lineId;

  @override
  bool operator ==(Object other) =>
      other is DeleteCountLine && other.lineId == lineId;

  @override
  int get hashCode => lineId.hashCode;

  @override
  String toString() => 'DeleteCountLine($lineId)';
}

/// The writes that bring one species and class, whose lines as stored are
/// [lines], to [target] (AC11; design 6.4): a rise adds one line holding
/// the difference; a fall lowers the live lines newest first (by
/// `created_at`, then id), soft-deleting a line that reaches zero, and
/// stops at zero; no change, no write. Deleted lines and lines of 0 are
/// left alone. [lines] are of one species and class; [target] is at least
/// 0 (a validated count, `censusCountError`).
List<CountLineWrite> countLineWrites(Iterable<CountLine> lines, int target) {
  if (target < 0) throw ArgumentError.value(target, 'target', 'below 0');
  final live = [
    for (final line in lines)
      if (!line.deleted && line.count > 0) line,
  ];
  var current = 0;
  for (final line in live) {
    current += line.count;
  }
  if (target == current) return const [];
  if (target > current) return [AddCountLine(target - current)];
  live.sort(_newestFirst);
  var fall = current - target;
  final writes = <CountLineWrite>[];
  for (final line in live) {
    if (fall == 0) break;
    if (line.count <= fall) {
      writes.add(DeleteCountLine(line.id));
      fall -= line.count;
    } else {
      writes.add(LowerCountLine(line.id, line.count - fall));
      fall = 0;
    }
  }
  return writes;
}

int _newestFirst(CountLine a, CountLine b) {
  final aCreated = a.createdAt;
  final bCreated = b.createdAt;
  if (aCreated != bCreated) {
    if (aCreated == null) return 1;
    if (bCreated == null) return -1;
    final byCreated = bCreated.compareTo(aCreated);
    if (byCreated != 0) return byCreated;
  }
  return b.id.compareTo(a.id);
}
