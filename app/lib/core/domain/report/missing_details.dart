/// What the year's logged work still leaves blank on the form (S10-6;
/// D88; docs/design/log-details.md F4, 6.8): the lines the review marks
/// "Missing", and the entries whose first questions have no answer.
///
/// A line is missing when it is empty, no person has answered it, and it
/// is either filled by a question asked first that an entry behind it
/// leaves unanswered, or one of the lines about the year's setup
/// (`yearFirst`) of a practice with an entry in the item (a done mark alone
/// is no logged work). Advice only: nothing reads this to stop a save or a
/// build. Pure.
library;

import '../details/detail_values.dart';
import '../details/work_details.dart';
import '../entry_rules.dart';
import '../plan_rules.dart';
import 'form_definition.dart';

/// One line of the form to fill in, or several filled together: the boxes
/// of one question, a box with its blank.
final class MissingLine {
  MissingLine({
    required List<FormFieldDef> fields,
    required this.isSetup,
    this.words,
  }) : fields = List.unmodifiable(fields);

  /// The fields, in the form's order; never empty.
  final List<FormFieldDef> fields;

  /// Whether it is about the year's setup, answered on the review; else a
  /// question about each job fills it.
  final bool isSetup;

  /// What is asked, in plain words; null for a setup line that is asked in
  /// the form's own.
  final String? words;

  FormFieldDef get first => fields.first;

  /// The one field the others belong to; null for fields side by side.
  FormFieldDef? get root =>
      fields.skip(1).every((field) => _holds(first, field)) ? first : null;

  /// The form's heading over all of them ("Techniques used:"); null for
  /// none.
  String? get group {
    final groups = {
      for (final field in fields)
        if (!fields.any((other) => _holds(other, field))) field.group,
    };
    return groups.length == 1 ? groups.single : null;
  }
}

bool _holds(FormFieldDef parent, FormFieldDef field) => parent.fields.any(
  (child) => child.fullKey == field.fullKey || _holds(child, field),
);

/// One of the year's entries with first questions still to answer.
final class EntryToFinish {
  EntryToFinish({
    required this.practice,
    required this.entry,
    required List<DetailQuestion> questions,
  }) : questions = List.unmodifiable(questions);

  final PlannedPracticeInfo practice;
  final EntryInfo entry;

  /// The unanswered ones, in the order Edit entry asks them; never empty.
  final List<DetailQuestion> questions;
}

/// Whether a field prints something, and whether a person's answer says
/// what (a blank on purpose included).
typedef FieldState = ({bool isFilled, bool isAnswered});

/// Finds the year's missing lines item by item ([linesOf]), then the
/// entries to finish ([entriesToFinish]).
final class MissingDetails {
  MissingDetails(this.questions, this.answers);

  final WorkDetails questions;

  /// The entries' answers as stored, by entry id.
  final Map<String, Map<String, String>> answers;

  /// The questions of an entry that some line takes, and those of them
  /// whose line no person has settled: answering the others would change
  /// nothing on the form.
  final _taken = <(String, String)>{};
  final _wanted = <(String, String)>{};

  /// The questions asked first of [practice]'s entries.
  Iterable<DetailQuestion> _first(PlannedPracticeInfo practice) =>
      (questions.setFor(practice.catalogKey)?.questions ?? const []).where(
        (question) => question.kind != null && question.isAskedFirst,
      );

  /// Whether [entry] leaves [question] unanswered. An answer only a newer
  /// version can read is an answer (D16).
  bool _isOpen(EntryInfo entry, DetailQuestion question) {
    final stored = answers[entry.id]?[question.detailKey];
    return !isDetailAnswered(question, stored) &&
        !hasUnreadablePart(question, stored);
  }

  /// [item]'s missing lines, in the form's order. [scopeOf] gives the
  /// entries a field's rule reads, each with its practice; [worked] are the
  /// practices with an entry in the item.
  List<MissingLine> linesOf(
    FormItem item, {
    required FieldState Function(FormFieldDef field) stateOf,
    required Iterable<(PlannedPracticeInfo, EntryInfo)> Function(FillRule rule)
    scopeOf,
    required Iterable<PlannedPracticeInfo> worked,
  }) {
    final lines = [..._jobLines(item, scopeOf), ..._setupLines(item, worked)];
    final missing = <MissingLine>[];
    for (final line in lines) {
      final states = line.fields.map(stateOf);
      final settled = states.any((state) => state.isAnswered);
      _taken.addAll(line.open);
      if (!settled) _wanted.addAll(line.open);
      if (settled || states.any((state) => state.isFilled)) continue;
      if (line.isSetup || line.open.isNotEmpty) {
        missing.add(
          MissingLine(
            fields: line.fields,
            isSetup: line.isSetup,
            words: line.words,
          ),
        );
      }
    }
    final order = [for (final field in _walk(item.fields)) field.fullKey];
    return missing..sort(
      (a, b) => order
          .indexOf(a.first.fullKey)
          .compareTo(order.indexOf(b.first.fullKey)),
    );
  }

  /// [item]'s lines that questions asked first fill: a question's boxes are
  /// one line, with the blank under one of them.
  List<_Line> _jobLines(
    FormItem item,
    Iterable<(PlannedPracticeInfo, EntryInfo)> Function(FillRule rule) scopeOf,
  ) {
    final lines = <_Line>[];
    for (final field in _walk(item.fields)) {
      final rule = field.fill;
      if (rule == null || rule.details.isEmpty) continue;
      final asked = <DetailQuestion>{};
      final open = <(String, String)>{};
      for (final (practice, entry) in scopeOf(rule)) {
        for (final question in _first(practice)) {
          if (!rule.details.contains(question.detailKey)) continue;
          asked.add(question);
          if (_isOpen(entry, question)) {
            open.add((entry.id, question.detailKey));
          }
        }
      }
      if (asked.isEmpty) continue;
      final line = lines.where((line) {
        if (line.asked.intersection(asked).isEmpty) return false;
        return field.kind == FormFieldKind.check
            ? line.first.kind == FormFieldKind.check
            : _holds(line.first, field);
      }).firstOrNull;
      if (line == null) {
        lines.add(_Line([field], asked.first.label, asked: asked, open: open));
      } else {
        line.fields.add(field);
        line.asked.addAll(asked);
        line.open.addAll(open);
      }
    }
    return lines;
  }

  /// [item]'s lines about the year's setup, each once.
  List<_Line> _setupLines(FormItem item, Iterable<PlannedPracticeInfo> worked) {
    final fields = {
      for (final field in _walk(item.fields)) field.fullKey: field,
    };
    final lines = <String, _Line>{};
    for (final practice in worked) {
      for (final asked
          in questions.setFor(practice.catalogKey)?.yearFirst ??
              const <YearLines>[]) {
        final here = [for (final key in asked.fields) ?fields[key]];
        if (here.isEmpty) continue;
        lines.putIfAbsent(
          here.first.fullKey,
          () => _Line(here, asked.label, isSetup: true),
        );
      }
    }
    return lines.values.toList();
  }

  /// The entries of [work] with a question to answer, practice by practice,
  /// each in date order. Call it once every item's [linesOf] is worked out:
  /// a question whose only lines a person filled in on the review isn't
  /// asked for again.
  List<EntryToFinish> entriesToFinish(
    Iterable<(PlannedPracticeInfo, List<EntryInfo>)> work,
  ) {
    final toFinish = <EntryToFinish>[];
    for (final (practice, entries) in work) {
      final asked = _first(practice).toList();
      if (asked.isEmpty) continue;
      for (final entry in _byDate(entries)) {
        final open = [
          for (final question in asked)
            if (_isOpen(entry, question) && _isWanted(entry, question))
              question,
        ];
        if (open.isEmpty) continue;
        toFinish.add(
          EntryToFinish(practice: practice, entry: entry, questions: open),
        );
      }
    }
    return toFinish;
  }

  bool _isWanted(EntryInfo entry, DetailQuestion question) {
    final key = (entry.id, question.detailKey);
    return !_taken.contains(key) || _wanted.contains(key);
  }

  /// [entries] by first day, those of one day as given.
  static List<EntryInfo> _byDate(List<EntryInfo> entries) {
    final indexed = entries.indexed.toList()
      ..sort((a, b) {
        final byDate = a.$2.startDate.compareTo(b.$2.startDate);
        return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
      });
    return [for (final (_, entry) in indexed) entry];
  }
}

/// A line while it is put together.
final class _Line {
  _Line(
    this.fields,
    this.words, {
    this.isSetup = false,
    Set<DetailQuestion>? asked,
    Set<(String, String)>? open,
  }) : asked = asked ?? {},
       open = open ?? {};

  final List<FormFieldDef> fields;
  final String? words;
  final bool isSetup;

  /// The first questions that fill it.
  final Set<DetailQuestion> asked;

  /// The (entry, question) pairs behind it with no answer.
  final Set<(String, String)> open;

  FormFieldDef get first => fields.first;
}

/// [fields] and the fields under them, depth first in the form's order.
Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
  for (final field in fields) {
    yield field;
    yield* _walk(field.fields);
  }
}
