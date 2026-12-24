/// Every tolerance of the scan reader (S14-8; plan-reading design 6.6; D96,
/// D101), in points on TPWD's own page unless it says otherwise.
///
/// They were set on ML Kit's reading of drawn pages of one set of invented
/// answers, and checked on others (`test/support/plan_pages/`). No page
/// that was printed and scanned, or photographed, had been seen.
library;

import 'plan_text_limits.dart';

abstract final class ScanLimits {
  // --- Is the page clear enough? One that isn't gives nothing.

  /// The share of the form's wording that has to be found between the
  /// page's first and last lines of it.
  static const wordingFound = 0.6;

  /// A page without that is only another form's, or none, with fewer of the
  /// form's long labels than this. The form's own pages have 14 or more.
  static const labelsOfForm = 3;

  /// The lowest middle height of the page's words, in pixels.
  static const wordPixels = 14.0;

  /// The lowest middle confidence of the page's words, from 0 to 1.
  static const confidence = 0.78;

  /// A page on which more than this share of the boxes can't be told is too
  /// unclear for its words too.
  static const boxesUnclear = 0.4;

  /// The fewest boxes that say so.
  static const boxesOnAPage = 6;

  /// A page with fewer words found than this has nothing to go by.
  static const wordsOnAPage = 25;

  /// The share of a page's lines, by their length, that have to run the same
  /// way, up, down or across, to say which way up the page is.
  static const oneWay = 0.7;

  // --- Words to lines.

  /// A recognized word's middle is this far over its baseline, whatever its
  /// letters.
  static const middleUp = 3.6;

  /// Words whose middles are this near are on one line. The most seen on one
  /// line is 3 apart, and the form's closest lines are 8.
  static const sameLine = 4.5;

  // --- The form's wording, with the recognizer's slips.

  /// The share of a label's letters that can be wrong, missing or extra. One
  /// of up to [exactLetters] has to be right.
  static const wrongLetters = 0.25;
  static const exactLetters = 3;

  /// Wording this long says how large the page is and where it starts.
  static const scaleLetters = 15;

  /// Two ends of wording at least this far apart say how large the page is.
  static const scaleApart = 90.0;

  /// How far a label's first letter is from where the form has it. The
  /// recognizer can put a box's border in the label's first word, whose start
  /// is then a guess.
  static const labelOff = 12.0;

  /// Letters that can be stuck to a label: a box's border read as "O" or
  /// "|", or the mark in it.
  static const stuckLetters = 2;

  /// The share of a row's letters that say it is this row.
  static const rowLetters = 0.5;

  /// What leaving out a row costs, by its letters, against finding one.
  static const rowLeftOut = 0.5;

  // --- A box's ink.

  /// How far a box is looked for from where its label has it.
  static const boxAcross = 6.0;
  static const boxDown = 4.0;

  /// How dark all four of a box's sides are, at least, from 0 (the paper
  /// beside it) to 1 (black). Without them there is no box to look in.
  static const boxSide = 0.25;

  /// The paper inside a box starts this far in from its outer edge.
  static const boxInset = 2.3;

  /// A box with this little ink inside is empty, and with this much is
  /// ticked. Between them the app can't tell.
  static const inkEmpty = 0.04;
  static const inkTicked = 0.12;

  // --- Answers.

  /// An answer the recognizer missed: a blank with no words is only empty
  /// when no part of it this wide has this much ink.
  static const missedWide = 5.0;
  static const missedInk = 0.06;

  /// Rows missing between a file's page and its next, up to this many, are
  /// ones that weren't found. More are a page that isn't there.
  static const rowsBetweenPages = 6;

  static const answers = AnswerLimits(
    blankLeft: -3,
    blankRight: 7,
    blankEnd: 5,
    wordGap: 16,
    answerLine: 3.5,
    underLine: 5,
    linePitchOff: 2,
  );
}
