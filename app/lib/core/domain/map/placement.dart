/// Where a feature or a boundary was over time, as rows (S05-1; D35, D36,
/// D16; map history design 6.2): the value the repositories hand out for a
/// `map_feature_placements` row and a `property_boundaries` row alike, so
/// the rules of design 6.3 take either.
library;

import 'geometry.dart';

/// One row of a feature's placements or a property's boundary rows: from
/// [effectiveFrom] (null: from the beginning), the shape [shapeText], or
/// "not there" when it has none.
///
/// Read tolerantly (D16): a shape this version can't read keeps its text in
/// [shapeText], with no [geometry] and an [unreadableReason]; a date that
/// isn't a real date keeps its text in [unreadableDate], with no
/// [effectiveFrom]. Nothing here is ever rewritten from what was read.
final class Placement {
  const Placement({
    required this.id,
    this.effectiveFrom,
    this.unreadableDate,
    this.shapeText,
    this.geometry,
    this.unreadableReason,
    this.createdAt,
  });

  /// The row as stored: [effectiveFromText] (`YYYY-MM-DD` or null) and
  /// [shapeText] (GeoJSON text or null), read by [readShape]. Never throws.
  factory Placement.read({
    required String id,
    required String? effectiveFromText,
    required String? shapeText,
    required ({Geometry? geometry, String? reason}) Function(String text)
    readShape,
    DateTime? createdAt,
  }) {
    final date = effectiveFromText == null
        ? null
        : readWorkDate(effectiveFromText);
    final shape = shapeText == null ? null : readShape(shapeText);
    return Placement(
      id: id,
      effectiveFrom: date,
      unreadableDate: effectiveFromText != null && date == null
          ? effectiveFromText
          : null,
      shapeText: shapeText,
      geometry: shape?.geometry,
      unreadableReason: shape?.reason,
      createdAt: createdAt,
    );
  }

  /// The row's id.
  final String id;

  /// The first day the row holds, a date-only UTC value (D2), or null when
  /// it holds from the beginning or its stored date can't be read.
  final DateTime? effectiveFrom;

  /// The stored date when it isn't a real date (`2026-02-30`), or null.
  final String? unreadableDate;

  /// The shape as stored, or null for "not there from this date".
  final String? shapeText;

  /// The shape, or null when there is none or this version can't read it.
  final Geometry? geometry;

  /// Why [shapeText] couldn't be read, or null.
  final String? unreadableReason;

  /// When the row was made; of two rows with one date, the later counts.
  final DateTime? createdAt;

  /// Whether the row has a shape, readable or not.
  bool get hasShape =>
      shapeText != null || geometry != null || unreadableReason != null;

  /// Whether the row says "not there from this date".
  bool get isNotThere => !hasShape;

  /// Whether the row holds from the beginning: no date stored.
  bool get isFromTheBeginning =>
      effectiveFrom == null && unreadableDate == null;

  /// A row with no date and no shape says nothing and is ignored (design
  /// 6.2).
  bool get saysNothing => isFromTheBeginning && isNotThere;

  @override
  bool operator ==(Object other) =>
      other is Placement &&
      other.id == id &&
      other.effectiveFrom == effectiveFrom &&
      other.unreadableDate == unreadableDate &&
      other.shapeText == shapeText &&
      other.geometry == geometry &&
      other.unreadableReason == unreadableReason &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    effectiveFrom,
    unreadableDate,
    shapeText,
    geometry,
    unreadableReason,
    createdAt,
  );

  @override
  String toString() =>
      'Placement($id, from: ${effectiveFrom ?? unreadableDate ?? 'the '
              'beginning'}, ${hasShape ? 'shape' : 'not there'})';
}

final _workDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// The work date `YYYY-MM-DD` in [text] as a date-only UTC value (D2), or
/// null when it isn't one: another form, or a day that doesn't exist
/// (`2026-02-30`). Never throws.
DateTime? readWorkDate(String text) {
  final match = _workDate.firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final date = DateTime.utc(year, month, day);
  return date.year == year && date.month == month && date.day == day
      ? date
      : null;
}
