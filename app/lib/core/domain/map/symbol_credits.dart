/// The map icons' credits for About's "Data sources" (S04-6 AC9; design
/// 4.6, "Credits"), built from the library's own pictures, so a picture
/// added later can't ship uncredited.
library;

import 'symbol_library.dart';

/// One set's credit: "Map icons by Pictogrammers, Material Design Icons,
/// Apache 2.0", with the set's home page and its license's text.
final class SymbolCredit {
  const SymbolCredit({
    required this.set,
    required this.authors,
    required this.licenses,
    required this.text,
    required this.home,
    required this.licenseLink,
  });

  /// The set, as the library names it ("game-icons.net").
  final String set;

  /// Its authors, most pictures first, ties by name.
  final List<String> authors;

  /// Its pictures' licenses, most pictures first, ties by name.
  final List<String> licenses;

  /// The line About shows.
  final String text;

  /// The set's home page, and its license's text (null for a set the
  /// [symbolSetLinks] table doesn't list, which a test refuses).
  final Uri? home;
  final Uri? licenseLink;

  @override
  String toString() => 'SymbolCredit($text)';
}

/// Each credited set's home page and its license's text (design 4.6).
final symbolSetLinks = <String, ({Uri home, Uri license})>{
  'game-icons.net': (
    home: Uri.parse('https://game-icons.net/'),
    license: Uri.parse('https://creativecommons.org/licenses/by/3.0/'),
  ),
  'Material Design Icons': (
    home: Uri.parse('https://pictogrammers.com/library/mdi/'),
    license: Uri.parse('https://www.apache.org/licenses/LICENSE-2.0'),
  ),
};

/// One line per set of [pictures] that has authors (the library's by
/// default): "Map icons by Delapouite, Lorc, Caro Asercion, Sbed and Skoll,
/// game-icons.net, CC BY 3.0". Sets with the most pictures come first,
/// ties by name. Material's own glyphs have no authors and no line.
List<SymbolCredit> symbolCredits([Iterable<SymbolPicture>? pictures]) {
  final authors = <String, Map<String, int>>{};
  final licenses = <String, Map<String, int>>{};
  final sizes = <String, int>{};
  for (final picture in pictures ?? symbolPictures.values) {
    if (picture is! PathPicture) continue;
    final set = picture.set;
    sizes[set] = (sizes[set] ?? 0) + 1;
    final byAuthor = authors.putIfAbsent(set, () => {});
    byAuthor[picture.author] = (byAuthor[picture.author] ?? 0) + 1;
    final byLicense = licenses.putIfAbsent(set, () => {});
    byLicense[picture.license] = (byLicense[picture.license] ?? 0) + 1;
  }
  final sets = _byCount(sizes);
  return [
    for (final set in sets)
      _credit(set, _byCount(authors[set]!), _byCount(licenses[set]!)),
  ];
}

SymbolCredit _credit(String set, List<String> authors, List<String> licenses) {
  final links = symbolSetLinks[set];
  return SymbolCredit(
    set: set,
    authors: authors,
    licenses: licenses,
    text: 'Map icons by ${joinNames(authors)}, $set, ${joinNames(licenses)}',
    home: links?.home,
    licenseLink: links?.license,
  );
}

/// The keys of [counts], the largest count first, ties by name.
List<String> _byCount(Map<String, int> counts) =>
    counts.keys.toList()..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });

/// [names] as a sentence's list: "A", "A and B", "A, B and C".
String joinNames(List<String> names) => switch (names) {
  [] => '',
  [final one] => one,
  [...final first, final last] => '${first.join(', ')} and $last',
};
