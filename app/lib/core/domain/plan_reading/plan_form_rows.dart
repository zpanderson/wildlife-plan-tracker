/// The plan form as rows of wording with their boxes and blanks (S14-6;
/// plan-reading design 6.5): what a reader that goes by place looks for,
/// since long answers push whole rows down and never apart.
library;

import 'page_lines.dart';
import 'plan_form.dart';
import 'plan_text_limits.dart';

/// Wording on one line of TPWD's page, with the fields beside it.
final class PlanFormRow {
  PlanFormRow(this.page, this.baseline);

  /// From 1.
  final int page;

  final double baseline;

  /// From the left.
  final anchors = <PlanFormAnchor>[];

  final boxes = <PlanFormField>[];

  /// The blanks right of their label.
  final blanks = <PlanFormField>[];

  /// The blank under this row's label, or null.
  PlanFormField? under;

  /// The blanks over this row's labels.
  final over = <PlanFormField>[];

  /// Whether this row's cells sit in its middle, as Part I's table's do: a
  /// wrapped answer is then on both sides of its label's line. Every other
  /// row's cells sit on its last line.
  bool get isCentered =>
      blanks.isNotEmpty &&
      blanks.every((f) => f.part == 'part1' && f.number > 2);

  /// Whether this is the first line of a label that ends on the next row,
  /// as "Native" is over "Pasture/Grassland".
  bool isTopOfNext = false;

  bool get hasFields =>
      boxes.isNotEmpty || blanks.isNotEmpty || under != null || over.isNotEmpty;

  /// Every field that is known by this row's wording.
  Iterable<PlanFormField> get fields => [...boxes, ...blanks, ?under, ...over];

  /// Each of [anchors] as [planWording] gives it.
  late final List<String> wordings = [
    for (final anchor in anchors) planWording(anchor.text),
  ];
}

/// Where a blank's answer stands on TPWD's page: its line of type is 1.117
/// of its size high, with 0.19 of that under the baseline.
double blankBaseline(PlanFormField field) =>
    field.place!.bottom - 0.19 * field.place!.height;

/// From one line of [field]'s answer to its next.
double blankPitch(PlanFormField field) =>
    (field.place!.height / 1.117).roundToDouble() * PlanTextLimits.linePitch;

/// Lines of one label this near are one label.
const _oneLabel = 13.4;

/// [form]'s rows in its order.
List<PlanFormRow> planFormRows(PlanForm form) {
  final anchors =
      [
        for (final anchor in form.anchors)
          (anchor: anchor, baseline: anchorBaseline(anchor)),
      ]..sort((a, b) {
        final byPage = a.anchor.page.compareTo(b.anchor.page);
        return byPage != 0 ? byPage : a.baseline.compareTo(b.baseline);
      });
  final rows = <PlanFormRow>[];
  final rowOf = <int, PlanFormRow>{};
  for (final (:anchor, :baseline) in anchors) {
    if (rows.isEmpty ||
        rows.last.page != anchor.page ||
        baseline - rows.last.baseline > PlanTextLimits.sameLine) {
      rows.add(PlanFormRow(anchor.page, baseline));
    }
    rows.last.anchors.add(anchor);
    rowOf[anchor.id] = rows.last;
  }
  for (final field in form.fields) {
    final row = rowOf[field.anchor?.id];
    if (row == null) continue;
    switch (field.side!) {
      case AnchorSide.left:
        row.boxes.add(field);
      case AnchorSide.right:
        row.blanks.add(field);
      case AnchorSide.under:
        row.under = field;
      case AnchorSide.over:
        row.over.add(field);
    }
  }
  for (final (i, row) in rows.indexed) {
    row.anchors.sort((a, b) => a.place.left.compareTo(b.place.left));
    if (i + 1 == rows.length) break;
    final next = rows[i + 1];
    row.isTopOfNext =
        !row.hasFields &&
        next.boxes.isNotEmpty &&
        next.page == row.page &&
        next.baseline - row.baseline < _oneLabel;
  }
  return rows;
}
