/// Which of the form's fields each answer of a Word file is (S14-3;
/// plan-reading design 6.4, D96), and what is written outside them.
///
/// A Word file's fields are known only by their order and by the wording
/// between them, so each part of the form is looked for by its own wording:
/// a part with a field deleted, or with other wording, is not read, and the
/// parts after it still are.
library;

import 'dart:typed_data';

import '../text_input.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_reading.dart';
import 'plan_ticks.dart';

/// Something written that no value came from, with where it goes among the
/// others: the form's number of the field it is at, or half on from it.
typedef PlacedWords = ({double order, ReadWords words});

/// A filled form's answers by the form's field numbers.
final class PlacedAnswers {
  const PlacedAnswers({
    required this.texts,
    this.besideOther = const {},
    this.loose = const [],
    this.partsNotRead = const [],
    this.elsewhere = const {},
    this.disagreeing = const {},
  });

  /// Form field number to what is in it, trimmed; blank when it is empty. A
  /// field that couldn't be read, or is in a part that wasn't, is missing.
  final Map<int, String> texts;

  /// The fields with other writing beside them, outside any field.
  final Set<int> besideOther;

  /// Text in no field, and the answers in [partsNotRead].
  final List<PlacedWords> loose;

  final List<PlanFormPart> partsNotRead;

  /// The fields that aren't in the file at all: [PlanAnswers.elsewhere].
  final Set<int> elsewhere;

  /// [PlanAnswers.disagreeing].
  final Set<int> disagreeing;
}

/// The [answers] by [form]'s own field numbers, or null when a Word file's
/// wording doesn't have the form's title: it is no such form.
PlacedAnswers? placeAnswers(PlanForm form, PlanAnswers answers) =>
    answers.readBy == PlanReadBy.word
    ? _WordShape(form, answers).place()
    : _placeFound(form, answers);

PlacedAnswers _placeFound(PlanForm form, PlanAnswers answers) {
  final parts = {for (final part in form.parts) part.key: part};
  final read = {for (final answer in answers.fields) answer.number};
  final count = form.fields.length;
  return PlacedAnswers(
    elsewhere: answers.elsewhere,
    disagreeing: answers.disagreeing,
    texts: {
      for (final answer in answers.fields)
        if (answer.number >= 1 && answer.number <= count)
          answer.number: _cleaned(answer.text),
    },
    loose: [
      for (final loose in answers.loose)
        if (loose.text.trim().isNotEmpty)
          (
            order: (loose.after ?? count) + 0.5,
            words: ReadWords(
              text: loose.text.trim(),
              part: switch (loose.after) {
                final after? when after >= 1 && after <= count =>
                  parts[_fieldNear(form, after, read).part],
                _ => null,
              },
            ),
          ),
    ],
    partsNotRead: [
      for (final part in form.parts)
        if ([
              for (final field in form.fields)
                if (field.part == part.key &&
                    field.kind != PlanFormFieldKind.hidden)
                  field.number,
            ]
            case final fields
            when fields.isNotEmpty &&
                !fields.any(read.contains) &&
                !fields.every(answers.elsewhere.contains))
          part,
    ],
  );
}

/// The field whose part text after field [after] is most likely in: the
/// next one when only that wasn't read, as at the head of a part, or else
/// [after] itself.
PlanFormField _fieldNear(PlanForm form, int after, Set<int> read) {
  final here = form.fields[after - 1];
  if (!read.contains(after)) return here;
  final next = form.fields
      .skip(after)
      .where((field) => field.kind != PlanFormFieldKind.hidden)
      .firstOrNull;
  return next == null || read.contains(next.number) ? here : next;
}

/// An answer's text with Word's line ends as `\n`, trimmed of the en spaces
/// an empty field holds.
String _cleaned(String text) =>
    text.replaceAll(RegExp('\r\n|\r|\u000b'), '\n').trim();

/// A word of a wording: letters and digits, or a check mark typed beside a
/// box. Punctuation and spacing differ between copies of the same form.
final _wordPattern = RegExp(r'[\p{L}\p{N}✓✔√☑☒]+', unicode: true);

/// A wording's words, lowercase, with where each is in it.
final class _Words {
  _Words(this.text) : matches = _wordPattern.allMatches(text).toList();

  final String text;
  final List<RegExpMatch> matches;
  late final List<String> list = [for (final m in matches) m[0]!.toLowerCase()];

  /// The index of the first of [words], one after another, or -1.
  int find(List<String> words) {
    for (var i = 0; i + words.length <= list.length; i++) {
      var k = 0;
      while (k < words.length && list[i + k] == words[k]) {
        k++;
      }
      if (k == words.length) return i;
    }
    return -1;
  }

  /// Whether all of [words] are here in order, whatever is between them.
  bool holds(List<String> words) {
    var found = 0;
    for (final word in list) {
      if (found == words.length) break;
      if (word == words[found]) found++;
    }
    return found == words.length;
  }

  /// The text from word [first] to word [last] with its punctuation.
  String slice(int first, int last) {
    final limit = last + 1 < matches.length
        ? matches[last + 1].start
        : text.length;
    var end = matches[last].end;
    while (end < limit && text[end].trim().isNotEmpty) {
      end++;
    }
    return collapseSpaces(text.substring(matches[first].start, end));
  }
}

/// A part of the form as a run of its fields.
final class _PartRun {
  _PartRun(this.part, this.first, this.last);

  final PlanFormPart part;
  final int first;
  final int last;
  int get count => last - first + 1;

  /// Its heading's words.
  late final List<String> title = _Words(part.title).list;

  /// Where its first field is in the Word file, from 0, or null.
  int? at;
}

final class _WordShape {
  _WordShape(this.form, this.answers)
    : chunks = [
        for (final field in answers.fields) _Words(field.before),
        _Words(answers.after),
      ],
      wording = [for (final text in form.shape.wording) _Words(text)] {
    for (final field in form.fields) {
      if (runs.isNotEmpty && runs.last.part.key == field.part) {
        final run = runs.removeLast();
        runs.add(_PartRun(run.part, run.first, field.number));
      } else {
        runs.add(
          _PartRun(
            form.parts.firstWhere((p) => p.key == field.part),
            field.number,
            field.number,
          ),
        );
      }
    }
  }

  final PlanForm form;
  final PlanAnswers answers;

  /// The file's wording: `chunks[i]` is before its field `i`, from 0.
  final List<_Words> chunks;

  /// The form's: `wording[i]` is before its field `i + 1`.
  final List<_Words> wording;

  final runs = <_PartRun>[];
  final loose = <PlacedWords>[];

  /// The file's fields, from 0, with other writing beside them.
  final besideOther = <int>{};

  PlacedAnswers? place() {
    final all = [for (final chunk in chunks) ...chunk.list].join();
    if (!form.title.every((line) => all.contains(comparableWording(line)))) {
      return null;
    }
    var from = 0;
    for (var r = 0; r < runs.length; r++) {
      from = _locate(r, from);
    }
    _PartRun? before;
    final missed = <_PartRun>[];
    for (final run in runs) {
      if (run.at == null) {
        missed.add(run);
        continue;
      }
      _between(before, missed, run);
      for (var i = 1; i < run.count; i++) {
        _other(
          [run.at! + i],
          wording[run.first - 1 + i].list,
          [run],
          run.first + i - 0.5,
        );
      }
      before = run;
      missed.clear();
    }
    _between(before, missed, null);
    final texts = <int, String>{};
    final beside = <int>{};
    for (final run in runs) {
      final at = run.at;
      if (at == null) continue;
      for (var i = 0; i < run.count; i++) {
        texts[run.first + i] = _cleaned(answers.fields[at + i].text);
        if (besideOther.contains(at + i)) beside.add(run.first + i);
      }
    }
    return PlacedAnswers(
      texts: texts,
      besideOther: beside,
      loose: loose,
      partsNotRead: [
        for (final run in runs)
          if (run.at == null) run.part,
      ],
    );
  }

  /// Finds part [r] in the file from field [from] on. Returns where the
  /// next part can start.
  int _locate(int r, int from) {
    final run = runs[r];
    final start = wording[run.first - 1];
    final head = start.find(run.title);
    final end = wording[run.last];
    final nextTitle = r + 1 < runs.length ? runs[r + 1].title : null;
    final next = nextTitle == null ? -1 : end.find(nextTitle);
    // The wording at each end can be a neighbor's too; only its own counts.
    final wanted = [
      start.list.sublist(head < 0 ? 0 : head),
      for (var i = run.first; i < run.last; i++) wording[i].list,
      end.list.sublist(0, next < 0 ? end.list.length : next),
    ];
    for (var at = from; at + run.count < chunks.length; at++) {
      // With its last field deleted, the next part's heading comes before
      // the field that would be taken for it.
      var i = 0;
      while (i < wanted.length &&
          chunks[at + i].holds(wanted[i]) &&
          (i == wanted.length - 1 ||
              nextTitle == null ||
              chunks[at + i].find(nextTitle) < 0)) {
        i++;
      }
      if (i == wanted.length) {
        run.at = at;
        return at + run.count;
      }
    }
    return from;
  }

  /// What is between [before] and [next], two parts that were found one
  /// after the other, or an end of the file: only their shared wording, or
  /// all of the [missed] parts between them.
  void _between(_PartRun? before, List<_PartRun> missed, _PartRun? next) {
    final firstChunk = before == null ? 0 : before.at! + before.count;
    final lastChunk = next == null ? chunks.length - 1 : next.at!;
    final parts = [?before, ...missed, ?next];
    if (parts.isEmpty) return;
    final order = (before?.last ?? 0) + 0.5;
    final partOf = _other(
      [for (var c = firstChunk; c <= lastChunk; c++) c],
      [
        for (
          var w = before?.last ?? 0;
          w < (next?.first ?? wording.length);
          w++
        )
          ...wording[w].list,
      ],
      parts,
      order,
      flag: {firstChunk, lastChunk},
    );
    for (var i = firstChunk; i < lastChunk; i++) {
      final text = _cleaned(answers.fields[i].text);
      if (text.isEmpty) continue;
      // A blank's label is before it, and a box's after it.
      final tick = isTick(text);
      final label = collapseSpaces(chunks[tick ? i + 1 : i].text);
      loose.add((
        order: order,
        words: ReadWords(
          text: text,
          part: partOf[i - firstChunk],
          label: label.isEmpty ? null : label,
          ticked: tick && label.isNotEmpty,
        ),
      ));
    }
  }

  /// Adds the words of the chunks [at] that aren't the form's [own]. The
  /// chunks run over [parts], each from its heading on. Returns the part
  /// each chunk ends in.
  List<PlanFormPart> _other(
    List<int> at,
    List<String> own,
    List<_PartRun> parts,
    double order, {
    Set<int>? flag,
  }) {
    final words = [
      for (final c in at)
        for (var i = 0; i < chunks[c].list.length; i++) (chunk: c, index: i),
    ];
    final other = _unmatched([
      for (final word in words) chunks[word.chunk].list[word.index],
    ], own);
    final byChunk = <int, List<int>>{};
    for (final o in other) {
      (byChunk[words[o].chunk] ??= []).add(words[o].index);
    }
    final ends = <PlanFormPart>[];
    var current = 0;
    for (final c in at) {
      final chunk = chunks[c];
      // Where each part's heading is in this chunk.
      final heads = [
        for (var p = current + 1; p < parts.length; p++)
          (part: p, index: chunk.find(parts[p].title)),
      ]..removeWhere((head) => head.index < 0);
      final mine = byChunk[c] ?? const <int>[];
      for (var i = 0; i < mine.length; i++) {
        final first = mine[i];
        while (i + 1 < mine.length && mine[i + 1] == mine[i] + 1) {
          i++;
        }
        var part = current;
        for (final head in heads) {
          if (head.index <= first) part = head.part;
        }
        loose.add((
          order: order,
          words: ReadWords(
            text: chunk.slice(first, mine[i]),
            part: parts[part].part,
          ),
        ));
        if (flag == null || flag.contains(c)) besideOther.addAll([c - 1, c]);
      }
      if (heads.isNotEmpty) current = heads.last.part;
      ends.add(parts[current].part);
    }
    return ends;
  }
}

/// More words than this times the form's, and [_unmatched] gives them all.
const _maxCompared = 4000000;

/// The indexes of the [words] left when the most of [own] are matched, in
/// order: what was added to the form's wording.
List<int> _unmatched(List<String> words, List<String> own) {
  final n = words.length;
  final m = own.length;
  var same = n == m;
  for (var i = 0; same && i < n; i++) {
    same = words[i] == own[i];
  }
  if (same) return const [];
  if (n * m > _maxCompared) return [for (var i = 0; i < n; i++) i];
  // most[i * (m + 1) + j]: the most matches of words from i and own from j.
  final most = Uint32List((n + 1) * (m + 1));
  final row = m + 1;
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      final here = i * row + j;
      final skip = most[here + row] > most[here + 1]
          ? most[here + row]
          : most[here + 1];
      most[here] = words[i] == own[j] && most[here + row + 1] + 1 > skip
          ? most[here + row + 1] + 1
          : skip;
    }
  }
  final out = <int>[];
  var i = 0;
  var j = 0;
  while (i < n) {
    if (j < m &&
        words[i] == own[j] &&
        most[i * row + j] == most[(i + 1) * row + j + 1] + 1) {
      i++;
      j++;
    } else if (j < m && most[i * row + j + 1] == most[i * row + j]) {
      j++;
    } else {
      out.add(i++);
    }
  }
  return out;
}
