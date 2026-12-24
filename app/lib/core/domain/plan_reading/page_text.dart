/// A PDF's text as a PDF engine gives it, each letter with its place
/// (S14-6; plan-reading design 6.5). Pure Dart: the engine is behind
/// `core/platform/pdf_pages.dart`.
library;

import 'plan_form.dart';

/// One page's text.
final class PageText {
  const PageText({
    required this.width,
    required this.height,
    required this.letters,
    this.isPicture = false,
  });

  /// In points.
  final double width;
  final double height;

  /// In the order the file has them, white space with the others. That
  /// order says which letters are one word; it doesn't say which words are
  /// one answer.
  final List<PageLetter> letters;

  /// Whether the page is a picture: one covers it, or most of its letters
  /// are on pictures. Its text, if it has any, is then what a scanner made of
  /// the picture.
  final bool isPicture;
}

/// One letter, or white space.
final class PageLetter {
  const PageLetter(this.text, this.place);

  final String text;

  /// The smallest rectangle around it as it is drawn, in points from the
  /// page's top left. White space may have none, with no width.
  final FormRect place;
}
