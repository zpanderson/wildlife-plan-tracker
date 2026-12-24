/// A filled plan form's answers from a PDF's text, by where its words are
/// (S14-6; plan-reading design 6.5; D100).
///
/// The form's own wording is found first (`plan_row_finder.dart`).
/// Everything else on a page is an answer, and has to be just where the form
/// puts one: in a box beside its label, or from a blank's left edge on the
/// lines the form gives it. What isn't is given to no field, and the fields
/// around it are left unread: a wrong value is worse than none.
library;

import 'page_lines.dart';
import 'page_text.dart';
import 'plan_answer_reader.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_form_rows.dart';
import 'plan_row_finder.dart';
import 'plan_text_limits.dart';

/// What a PDF's text is.
sealed class PlanTextRead {
  const PlanTextRead();
}

/// It is the form, with [answers]. A field that isn't among them couldn't
/// be read; one with no text is empty.
final class PlanTextAnswers extends PlanTextRead {
  const PlanTextAnswers(this.answers);

  final PlanAnswers answers;
}

/// There is almost no text, or only what a scanner made of pictures.
final class PlanTextIsScan extends PlanTextRead {
  const PlanTextIsScan();
}

/// Its title and footer aren't the form's.
final class PlanTextOtherForm extends PlanTextRead {
  const PlanTextOtherForm();
}

/// Reads [pages] as a filled [form].
PlanTextRead readPlanText(PlanForm form, List<PageText> pages) {
  final withText = pages.where(_hasText).length;
  if (withText == 0) return const PlanTextIsScan();
  // A page with little on it can hold the end of an answer.
  final typed = [
    for (final (i, page) in pages.indexed)
      if (!page.isPicture) (number: i + 1, page: page),
  ];
  var lines = [
    for (final (:number, :page) in typed) ...pageLines(page, number),
  ];
  if (!_isForm(form, lines)) {
    return withText * 2 <= pages.length
        ? const PlanTextIsScan()
        : const PlanTextOtherForm();
  }
  final rows = planFormRows(form);
  final (:scale, :across) = _scaleOf(rows, lines);
  if (scale != 1 || across != 0) {
    lines = [
      for (final (:number, :page) in typed)
        ...pageLines(page, number, scale: scale, across: across),
    ];
  }
  lines = _withoutFooters(form, lines);
  return PlanTextAnswers(
    PlanAnswerReader(
      form,
      rows,
      lines,
      findRows(rows, lines),
      readBy: PlanReadBy.pdf,
    ).read(),
  );
}

bool _hasText(PageText page) =>
    !page.isPicture &&
    page.letters.where((letter) => letter.text.trim().isNotEmpty).length >=
        PlanTextLimits.lettersOnAPage;

/// Whether the title's lines and the footer are all there. The PWD-888 has
/// the title's first line too.
bool _isForm(PlanForm form, List<PageLine> lines) =>
    [...form.title, form.footer]
        .map(planWording)
        .every(
          (text) => lines.any((line) => labelPlaces(line, text).isNotEmpty),
        );

/// What takes a place on these pages to TPWD's, from the form's longest
/// lines: 1 and 0 for a page of its own size.
({double scale, double across}) _scaleOf(
  List<PlanFormRow> rows,
  List<PageLine> lines,
) {
  final found = <({double scale, double left, double formLeft})>[];
  for (final row in rows) {
    if (row.anchors.length > 1 || row.boxes.isNotEmpty) continue;
    final anchor = row.anchors.single;
    final wording = row.wordings.single;
    if (wording.length < PlanTextLimits.scaleLetters) continue;
    final places = [for (final line in lines) ...labelPlaces(line, wording)];
    if (places.length != 1) continue;
    final (:left, :right, first: _, last: _) = places.single;
    found.add((
      scale: anchor.place.width / (right - left),
      left: left,
      formLeft: anchor.place.left,
    ));
  }
  if (found.isEmpty) return (scale: 1, across: 0);
  double middle(Iterable<double> values) {
    final sorted = [...values]..sort();
    return sorted[sorted.length ~/ 2];
  }

  var scale = middle(found.map((f) => f.scale));
  if (scale < PlanTextLimits.scaleLeast ||
      scale > PlanTextLimits.scaleMost ||
      (scale - 1).abs() < PlanTextLimits.scaleSame) {
    scale = 1;
  }
  final across = middle(found.map((f) => f.formLeft - f.left * scale));
  return (scale: scale, across: across.abs() < 1 ? 0 : across);
}

/// [lines] without each page's footer and what is under it.
List<PageLine> _withoutFooters(PlanForm form, List<PageLine> lines) {
  final footer = planWording(form.footer);
  final foot = <int, double>{
    for (final line in lines)
      if (labelPlaces(line, footer).isNotEmpty) line.page: line.baseline,
  };
  return [
    for (final line in lines)
      if (line.baseline <
          (foot[line.page] ?? double.infinity) - PlanTextLimits.sameLine)
        line,
  ];
}
