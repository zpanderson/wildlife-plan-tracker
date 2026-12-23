// The drawn pages of the PWD-885 as PDFium reads them, and what a word
// processor or a careless copy does to such pages, for S14-6's tests.
// Test support only.
import 'dart:io';
import 'dart:math';

import 'package:wildlife_plan_tracker/core/domain/plan_reading/page_text.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/platform/pdf_pages.dart';

import 'plan_page_layout.dart';
import 'plan_page_pdf.dart';

/// PDFium's text of the drawn [pages], through the app's own adapter.
/// [folder] is for the file and pdfrx's cache.
Future<List<PageText>> planPagesText(
  PlanPages pages,
  Directory folder, {
  PlanTextOrder order = PlanTextOrder.byCell,
}) async {
  final file = File('${folder.path}/drawn.pdf')
    ..writeAsBytesSync(await planPagesPdf(pages, order: order));
  final read = await PdfiumPdfPages(cacheFolder: () async => folder)
      .read(file.path, maxPages: 60);
  return (read as PdfTextPages).pages;
}

/// Where a page's text ends and its footer begins.
const _foot = 735.0;

PageText withLetters(PageText page, List<PageLetter> letters) =>
    PageText(width: page.width, height: page.height, letters: letters);

/// [page] with the letters [where] says moved [across] and [down], and all of
/// it [scale] times as large.
PageText movedLetters(
  PageText page,
  bool Function(FormRect place) where, {
  double across = 0,
  double down = 0,
  double scale = 1,
}) => withLetters(page, [
  for (final PageLetter(:text, :place) in page.letters)
    where(place)
        ? PageLetter(
            text,
            FormRect(
              place.left * scale + across,
              place.top * scale + down,
              place.right * scale + across,
              place.bottom * scale + down,
            ),
          )
        : PageLetter(text, place),
]);

/// [page] with [text] written on it from [x] on [baseline].
PageText withTyped(PageText page, String text, double x, double baseline) =>
    withLetters(page, [
      ...page.letters,
      const PageLetter('\n', FormRect(0, 0, 0, 0)),
      for (final (i, letter) in text.split('').indexed)
        PageLetter(
          letter,
          FormRect(x + i * 6, baseline - 8, x + i * 6 + 5, baseline),
        ),
    ]);

/// [page] without what is between [top] and [bottom].
PageText withoutBand(PageText page, double top, double bottom) =>
    withLetters(page, [
      for (final letter in page.letters)
        if (letter.place.top < top || letter.place.bottom > bottom) letter,
    ]);

/// [page] cut between two lines at [y]: what is under it goes on over the
/// next page, as a word processor cuts a row that doesn't fit.
List<PageText> cutPage(PageText page, double y) {
  bool isFoot(PageLetter letter) => letter.place.bottom > _foot;
  final under = [
    for (final letter in page.letters)
      if (!isFoot(letter) && letter.place.top >= y) letter,
  ];
  final first = under
      .where((letter) => letter.text.trim().isNotEmpty)
      .map((letter) => letter.place.top)
      .reduce(min);
  final foot = page.letters.where(isFoot);
  return [
    withLetters(page, [
      for (final letter in page.letters)
        if (!isFoot(letter) && letter.place.top < y) letter,
      ...foot,
    ]),
    movedLetters(
      withLetters(page, [...under, ...foot]),
      (place) => place.bottom <= _foot,
      down: 74 - first,
    ),
  ];
}

/// The heights between [page]'s lines where nothing is printed.
List<double> gapsOf(PageText page) {
  final places = [
    for (final letter in page.letters)
      if (letter.text.trim().isNotEmpty && letter.place.bottom <= _foot)
        letter.place,
  ]..sort((a, b) => a.top.compareTo(b.top));
  final gaps = <double>[];
  var reached = double.infinity;
  for (final place in places) {
    if (place.top > reached + 0.2) gaps.add((place.top + reached) / 2);
    reached = reached.isInfinite ? place.bottom : max(reached, place.bottom);
  }
  return gaps;
}
