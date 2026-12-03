// S04-10 AC5: the American spelling guard (O34). It reads every text file
// under lib/, test/, assets/catalog/ and ../.github/ and fails on each
// British spelling from its word list, naming the file, the line and the
// word. Stored names (D6) and third-party API names keep their own spelling
// through the allow-list below.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// This file, whose word list is the only text the guard skips.
const _guardPath = 'test/core/american_spelling_test.dart';

/// The folders scanned, relative to `app/` (where `flutter test` runs).
const _roots = ['lib', 'test', 'assets/catalog', '../.github'];

// The word list starts here: the guard skips these lines in this file only.
// spelling-guard: word list start

/// The British forms flagged, any case and any inflection listed, one line
/// per American word. A word added later is one line here.
const _britishForms = <String, List<String>>{
  'color': ['colour', 'colours', 'coloured', 'colouring', 'colourful'],
  'center': ['centre', 'centres', 'centred', 'centring'],
  'meter': ['metre', 'metres'],
  'kilometer': ['kilometre', 'kilometres'],
  'fiber': ['fibre', 'fibres'],
  'liter': ['litre', 'litres'],
  'theater': ['theatre', 'theatres'],
  'license': ['licence', 'licences'],
  'canceled': ['cancelled', 'cancelling'],
  'gray': ['grey', 'greys', 'greyed', 'greyish'],
  'labeled': ['labelled', 'labelling'],
  'modeled': ['modelled', 'modelling'],
  'traveled': ['travelled', 'travelling'],
  'neighbor': ['neighbour', 'neighbours', 'neighbouring', 'neighbourhood'],
  'behavior': ['behaviour', 'behaviours'],
  'honor': ['honour', 'honours', 'honoured', 'honouring'],
  'favor': ['favour', 'favours', 'favoured', 'favourite', 'favourites'],
  'analyze': ['analyse', 'analysed', 'analysing', 'analyser'],
  'catalog': ['catalogue', 'catalogues'],
  'dialog': ['dialogue', 'dialogues'],
  'judgment': ['judgement', 'judgements'],
  'defense': ['defence'],
  'program': ['programme', 'programmes'],
  'practice (verb)': ['practise', 'practised', 'practising'],
  'spelled': ['spelt'],
  'learned': ['learnt'],
  'while': ['whilst'],
};

/// The -ise stems of these -ize words, flagged with their -ise, -ised,
/// -ising, -iser and -isation forms. A list, not a rule for "-ise", because
/// "otherwise", "advise", "raise", "precise", "promise", "exercise" and
/// "surprise" are American.
const _iseStems = [
  'recognis',
  'initialis',
  'organis',
  'normalis',
  'serialis',
  'localis',
  'summaris',
  'prioritis',
  'minimis',
  'maximis',
  'optimis',
  'finalis',
  'customis',
  'authoris',
  'categoris',
  'standardis',
  'synchronis',
  'visualis',
  'realis',
  'emphasis',
  'utilis',
  'specialis',
  'sanitis',
  'apologis',
];

// spelling-guard: word list end

const _iseSuffixes = ['e', 'es', 'ed', 'ing', 'er', 'ers', 'ation', 'ations'];

/// Every flagged form, lower case.
final Set<String> _british = {
  for (final forms in _britishForms.values) ...forms,
  for (final stem in _iseStems)
    for (final suffix in _iseSuffixes) '$stem$suffix',
};

/// A name that keeps a British spelling: a stored name (D6) or a
/// third-party API name. [token] is matched exactly in [path]; an entry that
/// matches nothing fails the guard, so the list can't go stale.
class _Allowed {
  const _Allowed(this.path, this.token, this.reason);

  final String path;
  final String token;
  final String reason;

  @override
  String toString() => '$path: "${_plain(token)}" (${_plain(reason)})';
}

/// The allow-list: stored names (D6) and third-party API names only. Its
/// tokens are written with a `~` that [_plain] removes, so this file's own
/// scan doesn't flag them; the word list above is the only text skipped.
const _allowList = [
  _Allowed(
    'test/features/map/map_filters_round13a_qa_test.dart',
    "'gr~ey': Colors.gr~ey",
    "third-party API name: Flutter's Colors.gr~ey; the key builds the "
        'names the test searches lib/ for (Colors.gr~ey[500] and so on)',
  ),
];

String _plain(String s) => s.replaceAll('~', '');

/// One British spelling found.
class _Hit {
  const _Hit(this.path, this.line, this.word);

  final String path;
  final int line;
  final String word;

  @override
  String toString() => '$path:$line: $word';
}

final _letters = RegExp('[A-Za-z]+');

/// The parts of a camelCase or PascalCase run of letters: `accuracyMeters`
/// gives `accuracy` and `Meters`, `URLCenter` gives `URL` and `Center`.
/// snake_case and kebab-case names split at their `_` and `-` already.
final _camelParts = RegExp('[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+');

/// The British spellings in [text], the content of the file at [path].
/// Tokens on [allowList] for [path] pass; each entry that let one pass is
/// added to [used]. In [_guardPath], the word list's lines are skipped.
List<_Hit> _scan(
  String path,
  String text,
  List<_Allowed> allowList,
  Set<_Allowed> used,
) {
  final hits = <_Hit>[];
  final allowed = [
    for (final entry in allowList)
      if (entry.path == path) entry,
  ];
  var inWordList = false;
  final lines = const LineSplitter().convert(text);
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i];
    if (path == _guardPath) {
      if (line.trim() == '// spelling-guard: word list start') {
        inWordList = true;
      } else if (line.trim() == '// spelling-guard: word list end') {
        inWordList = false;
      }
      if (inWordList) continue;
    }
    for (final entry in allowed) {
      final token = _plain(entry.token);
      if (line.contains(token)) {
        used.add(entry);
        line = line.replaceAll(token, ' ' * token.length);
      }
    }
    for (final run in _letters.allMatches(line)) {
      for (final part in _camelParts.allMatches(run.group(0)!)) {
        final word = part.group(0)!;
        if (_british.contains(word.toLowerCase())) {
          hits.add(_Hit(path, i + 1, word));
        }
      }
    }
  }
  return hits;
}

/// The text files under [_roots], keyed by their path relative to `app/`.
/// A file that isn't UTF-8 text (an image, a zip) isn't text and is passed.
Map<String, String> _textFiles() {
  final files = <String, String>{};
  for (final root in _roots) {
    final dir = Directory(root);
    expect(dir.existsSync(), isTrue, reason: '$root is scanned');
    for (final entity in dir.listSync(recursive: true)) {
      if (entity is! File) continue;
      final bytes = entity.readAsBytesSync();
      if (bytes.contains(0)) continue;
      final String text;
      try {
        text = utf8.decode(bytes);
      } on FormatException {
        continue;
      }
      files[entity.path.replaceAll(r'\', '/')] = text;
    }
  }
  return files;
}

void main() {
  group('S04-10 AC5: American spelling guard', () {
    test('S04-10 AC5: no file under lib/, test/, assets/catalog/ or '
        '../.github/ has a British spelling, and every allow-list entry '
        'matches a token', () {
      final files = _textFiles();
      expect(files.keys, contains(_guardPath));
      expect(files.keys, contains('../.github/workflows/ci.yml'));
      expect(files.keys, contains('assets/catalog/practices.json'));
      final used = <_Allowed>{};
      final hits = [
        for (final MapEntry(key: path, value: text) in files.entries)
          ..._scan(path, text, _allowList, used),
      ];
      expect(
        hits,
        isEmpty,
        reason:
            'British spellings (O34):\n'
            '${hits.join('\n')}',
      );
      final stale = [
        for (final entry in _allowList)
          if (!used.contains(entry)) entry,
      ];
      expect(stale, isEmpty, reason: 'allow-list entries matching nothing');
    });

    test('S04-10 AC5: the word list flags each form in any case', () {
      for (final word in [
        'col~our',
        'cen~tre',
        'met~res',
        'kilomet~re',
        'lic~ence',
        'can~celled',
        'can~celling',
        'gr~ey',
        'lab~elled',
        'neigh~bouring',
        'behav~iour',
        'hon~oured',
        'recog~nise',
        'initial~ised',
        'organ~isation',
        'anal~yse',
        'catal~ogue',
        'sp~elt',
        'whi~lst',
      ].map(_plain)) {
        expect(_british, contains(word));
      }
    });

    group('S04-10 AC5 self-check', () {
      // The planted British text is written with a `~` that _plain removes,
      // so it exists only in memory and this file's own scan passes.
      List<String> wordsIn(String text, {List<_Allowed> allow = const []}) => [
        for (final hit in _scan('lib/planted.dart', _plain(text), allow, {}))
          hit.word,
      ];

      test('S04-10 AC5 self-check: a planted British string fails', () {
        expect(
          wordsIn("const label = 'Point at the Cen~tre of the map';"),
          ['Cen~tre'].map(_plain),
        );
        expect(
          wordsIn("Text('Can~celled, col~our, gr~ey')"),
          ['Can~celled', 'col~our', 'gr~ey'].map(_plain),
        );
      });

      test('S04-10 AC5 self-check: a planted British identifier fails, in '
          'camelCase, SCREAMING_SNAKE_CASE and kebab-case', () {
        expect(wordsIn('final accuracyMet~res = 3.0;'), [_plain('Met~res')]);
        expect(wordsIn('const ACCURACY_MET~RES = 3;'), [_plain('MET~RES')]);
        expect(wordsIn("ValueKey('add-point-at-cen~tre')"), [
          _plain('cen~tre'),
        ]);
        expect(wordsIn('bool get isCan~celled => true;'), [
          _plain('Can~celled'),
        ]);
      });

      test('S04-10 AC5 self-check: a planted British comment fails, with '
          'its file, line and word', () {
        final hits = _scan(
          'lib/planted.dart',
          _plain('void f() {}\n/// The neigh~bour is lab~elled.\n'),
          const [],
          {},
        );
        expect(hits.map((hit) => '$hit'), [
          _plain('lib/planted.dart:2: neigh~bour'),
          _plain('lib/planted.dart:2: lab~elled'),
        ]);
      });

      test('S04-10 AC5 self-check: American words and names pass', () {
        expect(
          wordsIn(
            'propertyRepository analysis analyst cancellation '
            'otherwise advise hour cancelLabel center meters canceled '
            'gray color labeled license towards analyzer analyses',
          ),
          isEmpty,
        );
      });

      test('S04-10 AC5 self-check: an allow-listed token passes, the same '
          "word elsewhere fails, and an unused entry isn't marked used", () {
        const entry = _Allowed('lib/planted.dart', 'Colors.gr~ey', 'test');
        const other = _Allowed('lib/planted.dart', 'Colors.blueGr~ey', 'test');
        const elsewhere = _Allowed('lib/other.dart', 'Colors.gr~ey', 'test');
        final used = <_Allowed>{};
        final hits = _scan(
          'lib/planted.dart',
          _plain("final c = Colors.gr~ey;\nconst k = 'gr~ey';"),
          const [entry, other, elsewhere],
          used,
        );
        expect(hits.map((hit) => '$hit'), [
          _plain('lib/planted.dart:2: gr~ey'),
        ]);
        expect(used, {entry});
      });

      test("S04-10 AC5 self-check: only the guard's own word list is "
          'skipped', () {
        const text =
            'a\n// spelling-guard: word list start\n'
            "'cen~tre',\n// spelling-guard: word list end\n'cen~tre'\n";
        expect(
          _scan(_guardPath, _plain(text), const [], {}).map((h) => h.line),
          [5],
        );
        expect(
          _scan(
            'lib/other.dart',
            _plain(text),
            const [],
            {},
          ).map((h) => h.line),
          [3, 5],
        );
      });
    });
  });
}
