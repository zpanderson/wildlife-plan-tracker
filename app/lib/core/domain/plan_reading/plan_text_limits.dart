/// Every tolerance of the PDF text reader (S14-6; plan-reading design 6.5),
/// in points on TPWD's own page unless it says otherwise.
///
/// They were set from TPWD's PDF, which Word made, and from LibreOffice's
/// PDFs of filled copies. No PDF of a filled copy saved by Word had been
/// seen. Each is meant to be loosened only with such a file in hand: too
/// tight leaves an answer unread, and too loose can read a wrong one.
library;

import 'plan_form.dart';

abstract final class PlanTextLimits {
  // --- Is there text at all?

  /// A page with fewer letters has no text to read. The form's emptiest page
  /// has about 1,000; a scanning app's own stamp has about 30.
  static const lettersOnAPage = 80;

  /// How much of a page, from 0 to 1, a picture covers when the page is a
  /// picture. A letterhead or a map is less.
  static const pictureCover = 0.8;

  /// How many of a page's letters, from 0 to 1, are on pictures, whatever
  /// their size, when the page is more than that a picture too.
  static const lettersOnPictures = 0.5;

  /// How many of a file's pages are read. The form has 10, and is seldom
  /// over 20 with long answers and pages attached.
  static const pagesRead = 60;

  // --- Letters to lines.

  /// Baselines this near are one line. Labels and answers on one line of
  /// the form are up to 1 apart, and its closest lines are 8 apart.
  static const sameLine = 2.2;

  /// Letters one after another in the file are one run of type while the
  /// next starts no further on than this, or back than [runBack].
  static const runOn = 9.0;
  static const runBack = 2.0;

  // --- The form's wording.

  /// How far right of its place on TPWD's page a label can be. Nothing on
  /// the form pushes one right but a word typed in a box.
  static const labelRight = 4.0;

  /// How far left. An X is narrower than the spaces it replaces, so each
  /// tick pulls the labels after it on its line about 3 to the left, up to
  /// the next tab stop; one that passes a tab stop jumps back 36. The most
  /// seen is 43.
  static const labelLeft = 62.0;

  /// The same for a label with no box before it on its row, which nothing
  /// pulls.
  static const labelLeftAlone = 3.0;

  /// A label's width against the form's: the fonts are the same, or made to
  /// measure the same, but a gap inside a heading can differ by 15. A share
  /// of the width, and at least [labelWidthLeast].
  static const labelWidth = 0.06;
  static const labelWidthLeast = 3.0;

  /// Two places for one label on a line this near alike are a doubt.
  static const labelTwice = 6.0;

  /// A row comes no nearer to the one before it than this share of what it
  /// is on the form: answers only push rows apart. LibreOffice's are up to a
  /// seventh nearer, because its lines are lower.
  static const rowGapLeast = 0.75;

  /// The rows are placed where most letters of the form's wording agree. A
  /// row is in doubt when another reading has this few letters less.
  static const rowDoubt = 4;

  // --- The page's scale.

  /// Wording this long is on the form once, and says whether the file was
  /// made at another size.
  static const scaleLetters = 40;

  /// A page nearer its own size than this is taken as it is.
  static const scaleSame = 0.003;

  /// How far a page can be scaled. Less can't be told from another form.
  static const scaleLeast = 0.7;
  static const scaleMost = 1.45;

  // --- Answers.

  /// Where a mark in a box starts, from the box's left edge as its label
  /// has it. A mark is narrower than the spaces it replaces and pulls the
  /// label nearer, so it can seem to start in the middle of the box.
  static const tickLeft = -1.0;
  static const tickRight = 7.0;

  /// How far a mark's end is from its label, at least.
  static const tickNear = 0.4;

  /// From an answer's line to its next, in the size of its type: Arial's and
  /// Times New Roman's own line height.
  static const linePitch = 1.15;

  /// An answer can have one empty line between two paragraphs.
  static const linePitches = 2;

  /// Where a page ends inside a row, a word processor can leave the end of an
  /// answer under its label. There, a line belongs to the next row only when
  /// it is at least this share of the form's row gap under the row before,
  /// and isn't one line of type under it.
  static const firstLineGap = 0.85;

  /// Where a page's text begins, at most: a row that starts higher may go on
  /// from the page before.
  static const pageTop = 105.0;
}

/// How near an answer has to be to where the form has it. A picture's words
/// are placed less exactly than a PDF's letters, so its reader has its own
/// (`scan_limits.dart`).
final class AnswerLimits {
  const AnswerLimits({
    required this.blankLeft,
    required this.blankRight,
    required this.blankEnd,
    required this.wordGap,
    required this.answerLine,
    required this.underLine,
    required this.linePitchOff,
  });

  static const pdf = AnswerLimits(
    blankLeft: -1.6,
    blankRight: 3.6,
    blankEnd: 3,
    wordGap: 13,
    answerLine: 2.2,
    underLine: 4.5,
    linePitchOff: 1.1,
  );

  /// Where a line of an answer starts, from its blank's left edge. In a PDF
  /// a letter is drawn up to 1.5 from where it starts.
  final double blankLeft;
  final double blankRight;

  /// How far past its blank a line can end: the cells are a little wider
  /// than the blanks.
  final double blankEnd;

  /// The widest space inside an answer: three or four spaces. Wider is a tab,
  /// or two things.
  final double wordGap;

  /// An answer's last line against its label's, or its first against where
  /// the form starts it.
  final double answerLine;

  /// The same for a blank under or over its label, which LibreOffice moves
  /// a little more.
  final double underLine;

  /// How far a line can be from where [PlanTextLimits.linePitch] puts it.
  final double linePitchOff;

  /// Whether something that starts at [left] starts a line of [field].
  bool startsIn(PlanFormField field, double left) {
    final off = left - field.place!.left;
    return off >= blankLeft && off <= blankRight;
  }
}
