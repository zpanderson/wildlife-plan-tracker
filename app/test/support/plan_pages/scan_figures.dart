// How well the scan reader reads a drawn page (S14-8): what it made of each
// box and blank, against what was drawn there.
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_scan_answers.dart';

import 'plan_page_layout.dart';

/// Counts of boxes, or of blanks of one kind.
final class ScanCount {
  int right = 0;
  int wrong = 0;

  /// The app said it couldn't tell.
  int unread = 0;

  int get all => right + wrong + unread;

  void add(ScanCount other) {
    right += other.right;
    wrong += other.wrong;
    unread += other.unread;
  }

  @override
  String toString() => '$right of $all right, $unread unread, $wrong wrong';
}

final class ScanFigures {
  final boxes = ScanCount();
  final empty = ScanCount();

  /// Typed answers on one line, and over several.
  final oneLine = ScanCount();
  final wrapped = ScanCount();

  /// What was read wrongly.
  final wrong = <String>[];
  final unread = <String>[];

  void add(ScanFigures other) {
    boxes.add(other.boxes);
    empty.add(other.empty);
    oneLine.add(other.oneLine);
    wrapped.add(other.wrapped);
    wrong.addAll(other.wrong);
    unread.addAll(other.unread);
  }

  @override
  String toString() =>
      'boxes $boxes; one-line values $oneLine; wrapped $wrapped; '
      'empty blanks $empty';
}

/// What [read] made of page [number] of [pages].
ScanFigures scanFigures(PlanPages pages, int number, ScannedPlanPage read) {
  final figures = ScanFigures();
  void count(ScanCount kind, String name, String drawn, String? got) {
    if (got == null) {
      kind.unread++;
      figures.unread.add('$name "$drawn"');
    } else if (got == drawn) {
      kind.right++;
    } else {
      kind.wrong++;
      figures.wrong.add('$name "$drawn" read "$got"');
    }
  }

  for (final mark in pages.pages[number - 1]) {
    switch (mark) {
      case PlanText():
        break;
      case PlanBox(:final field):
        count(
          figures.boxes,
          '${field.number} ${field.label}',
          pages.answers.containsKey(field.number) ? 'X' : '',
          read.fields[field.number],
        );
      case PlanRule(:final field):
        final answer = pages.answers[field.number];
        count(
          answer == null
              ? figures.empty
              : answer.wrapped
              ? figures.wrapped
              : figures.oneLine,
          '${field.number} ${field.label}',
          [
            for (final line in answer?.lines ?? const <PlanAnswerLine>[])
              line.text,
          ].join('\n'),
          read.fields[field.number],
        );
    }
  }
  return figures;
}
