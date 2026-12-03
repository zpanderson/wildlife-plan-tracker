import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_credits.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';

PathPicture _picture(String id, String set, String author, String license) =>
    PathPicture(
      id: id,
      label: id,
      set: set,
      viewBox: 24,
      paths: const ['M0 0h24v24H0z'],
      author: author,
      license: license,
    );

void main() {
  group('S04-6 AC9: the credits', () {
    test('S04-6 AC9: joinNames with one, two, three and five names', () {
      expect(joinNames(['Lorc']), 'Lorc');
      expect(joinNames(['Lorc', 'Skoll']), 'Lorc and Skoll');
      expect(
        joinNames(['Delapouite', 'Lorc', 'Skoll']),
        'Delapouite, Lorc and Skoll',
      );
      expect(
        joinNames(['Delapouite', 'Lorc', 'Caro Asercion', 'Sbed', 'Skoll']),
        'Delapouite, Lorc, Caro Asercion, Sbed and Skoll',
      );
    });

    test("S04-6 AC9: the library's two lines, game-icons.net's first", () {
      expect(
        [for (final credit in symbolCredits()) credit.text],
        [
          'Map icons by Delapouite, Lorc, Caro Asercion, Sbed and Skoll, '
              'game-icons.net, CC BY 3.0',
          'Map icons by Pictogrammers, Material Design Icons, Apache 2.0',
        ],
      );
    });

    test('S04-6 AC9: every set, author and license in the library is in a '
        'line, and every such set has a home link and a license link', () {
      final credits = symbolCredits();
      final paths = [
        for (final picture in symbolPictures.values)
          if (picture is PathPicture) picture,
      ];
      for (final picture in paths) {
        final credit = credits.where((c) => c.set == picture.set).single;
        expect(credit.text, contains(picture.set), reason: picture.id);
        expect(credit.authors, contains(picture.author), reason: picture.id);
        expect(credit.text, contains(picture.author), reason: picture.id);
        expect(credit.licenses, contains(picture.license), reason: picture.id);
        expect(credit.text, contains(picture.license), reason: picture.id);
      }
      for (final credit in credits) {
        expect(credit.home, isNotNull, reason: credit.set);
        expect(credit.home!.scheme, 'https', reason: credit.set);
        expect(credit.licenseLink, isNotNull, reason: credit.set);
        expect(credit.licenseLink!.scheme, 'https', reason: credit.set);
      }
      expect(credits.map((c) => (c.home, c.licenseLink)), [
        (
          Uri.parse('https://game-icons.net/'),
          Uri.parse('https://creativecommons.org/licenses/by/3.0/'),
        ),
        (
          Uri.parse('https://pictogrammers.com/library/mdi/'),
          Uri.parse('https://www.apache.org/licenses/LICENSE-2.0'),
        ),
      ]);
      // Material's own glyphs have no authors and get no line.
      expect(credits.map((c) => c.set), isNot(contains(materialGlyphSet)));
    });

    test('S04-6 AC9: authors once each, most pictures first, ties by name; '
        'a set the links table lacks has no links, which the test above '
        'refuses', () {
      final credits = symbolCredits([
        _picture('a', 'Set B', 'Zed', 'L1'),
        _picture('b', 'Set B', 'Amy', 'L1'),
        _picture('c', 'Set B', 'Zed', 'L1'),
        _picture('d', 'Set B', 'Bob', 'L2'),
        _picture('e', 'Set A', 'Cy', 'L3'),
        const GlyphPicture(
          id: 'material:place',
          label: 'Pin',
          set: materialGlyphSet,
          glyph: 'place',
        ),
      ]);
      expect(credits.map((c) => c.text), [
        'Map icons by Zed, Amy and Bob, Set B, L1 and L2',
        'Map icons by Cy, Set A, L3',
      ]);
      expect(credits.first.authors, ['Zed', 'Amy', 'Bob']);
      expect(credits.first.home, isNull);
      expect(credits.first.licenseLink, isNull);
      expect(symbolCredits(const []), isEmpty);
    });
  });
}
