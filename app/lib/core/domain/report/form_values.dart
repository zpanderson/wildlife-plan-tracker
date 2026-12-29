/// The form, worked out (S06-6; RPT-9, PLN-11, D50, D51, D52; reports
/// design 6.6, 7): each field's value from the year's answer when there is
/// one, else from its fill rule, else blank; Part IV's items with the plan
/// practices filled into them, the candidates of a practice that could go
/// in several, and the practices on a line of their own; and Part II's
/// boxes, which follow Part IV, each with the app's reading. Pure: it reads
/// only the year's report (S06-5), which reads no clock.
///
/// The review screen (S06-8), the form's pages (S06-10) and the advice
/// (`report_advice.dart`) read it; nothing of it is stored (D51).
library;

import '../activity.dart';
import '../details/entry_answers.dart';
import '../entry_rules.dart';
import '../plan_rules.dart';
import '../practice_progress.dart';
import '../map/counted_once.dart';
import '../practice_unit.dart';
import '../three_of_seven.dart';
import 'answer_rules.dart';
import 'census_fill_rules.dart';
import 'detail_fill_rules.dart';
import 'entry_columns.dart' show ExportPlanStatus;
import 'fill_rules.dart';
import 'form_definition.dart';
import 'missing_details.dart';
import 'report_inputs.dart' show ReportAnswerInfo;
import 'year_report.dart';

/// Where a field's value comes from (design 6.1: "From your log", "From
/// the map", "From property details", "You wrote this", "Copied from
/// 2025").
enum FormValueSource {
  /// Worked out from the year's logged work and done marks.
  log,

  /// From the year's map.
  map,

  /// From today's property details: Part I (D51).
  propertyDetails,

  /// From the report itself: its year, and what the package holds.
  report,

  /// The year's answer: "You wrote this", or "Copied from 2025" while
  /// [FilledField.copiedFromYear] is set.
  answer,

  /// Nothing: no rule gives a value and there is no answer, or the field
  /// is left blank on purpose (the certification's date).
  none,
}

/// A practice on a line of its own (S06-6 AC5; design 6.6): "Not on
/// TPWD's list for this activity".
const notOnTpwdListLabel = "Not on TPWD's list for this activity";

/// Part II's hint for unplanned work, or work outside the plan's years,
/// alone (S06-6 AC4; PLN-11).
const unplannedWorkHint =
    'Unplanned work logged; it may not count until the plan is amended.';

/// The key segments of the item a fill rule never fills and the review
/// never offers: the certification (design 7, Part V).
const certificationItemKey = 'certification';

/// The certification's date, `pwd888.certification.date` (Word field 473):
/// left blank, for the owner to date the signature in ink, whatever is
/// stored (S06-6 AC10; design 7; D16, D52).
String certificationDateKey(FormDefinition form) =>
    '${form.form}.$certificationItemKey.date';

/// The key segment of an item's own box: `…checked` (design 7).
const itemBoxKey = 'checked';

/// One field of the form, worked out (S06-6 AC3).
final class FilledField {
  const FilledField({
    required this.field,
    required this.value,
    required this.source,
    this.appValue,
    this.copiedFromYear,
  });

  final FormFieldDef field;

  /// What prints: a blank's text, `yes` for a checked box, a choice's
  /// option key; empty for nothing (an unchecked box, neither box of a
  /// choice, a blank left blank). An answer `no` is kept as `no`.
  final String value;

  final FormValueSource source;

  /// The app's value when an answer overrides it (empty when the app has
  /// none); null when there is no answer.
  final String? appValue;

  /// The year the answer was copied from (RPT-10), until a person edits or
  /// keeps it; null otherwise.
  final int? copiedFromYear;

  String get key => field.fullKey;

  /// Whether the year's answer gives [value].
  bool get isAnswered => source == FormValueSource.answer;

  /// Whether a box prints checked.
  bool get isChecked => value == answerYes;

  /// Whether it prints something: a box checked, a blank or a choice with a
  /// value.
  bool get isFilledIn =>
      field.kind == FormFieldKind.check ? isChecked : value.trim().isNotEmpty;

  @override
  String toString() => 'FilledField($key, "$value", ${source.name})';
}

/// A plan practice that may belong in an item (S06-6 AC6): marked "may
/// belong here" until it is [placed] there by an `item_for` answer of
/// `yes`. Work whose own answer places it needs none (S10-3; D87), so a
/// practice with only such work is no candidate.
final class ItemCandidate {
  const ItemCandidate(this.practice, {required this.placed});

  final PlannedPracticeInfo practice;

  /// Whether the practice was put in this item (`yes`).
  final bool placed;
}

/// One item of the form, worked out.
final class FilledItem {
  FilledItem({
    required this.item,
    required Iterable<FilledField> fields,
    Iterable<PlannedPracticeInfo> practices = const [],
    Iterable<ItemCandidate> candidates = const [],
    Iterable<MissingLine> missing = const [],
    this.hasWork = false,
  }) : fields = List.unmodifiable(fields),
       practices = List.unmodifiable(practices),
       candidates = List.unmodifiable(candidates),
       missing = List.unmodifiable(missing);

  final FormItem item;

  /// Its fields, depth first in the form's order.
  final List<FilledField> fields;

  /// The plan practices filled into it: those whose catalog key it alone
  /// lists, those with an entry whose own answer names it (D87), and those
  /// put in it by an `item_for` answer of `yes`.
  final List<PlannedPracticeInfo> practices;

  /// The practices that could go in several items, this one among them.
  final List<ItemCandidate> candidates;

  /// The lines its logged work leaves blank (S10-6), in the form's order.
  final List<MissingLine> missing;

  /// Whether it has work in the year, or a done mark.
  final bool hasWork;

  /// The item's own box (`…checked`); null for an item without one.
  FilledField? get box {
    for (final field in fields) {
      if (field.field.key == itemBoxKey &&
          field.field.kind == FormFieldKind.check &&
          item.fields.contains(field.field)) {
        return field;
      }
    }
    return null;
  }

  /// Whether any field has the year's answer.
  bool get hasAnswer => fields.any((field) => field.isAnswered);
}

/// Why a practice is on a line of its own (design 6.6, 7's gaps).
enum OwnLineReason {
  /// A catalog practice the form has no item for.
  notOnForm,

  /// A practice in the plan's own words (no catalog key).
  ownWords,

  /// A practice that could go in several items, put in none yet.
  severalCandidates,
}

/// A plan practice on a line of its own under its activity, after the
/// form's items (S06-6 AC5, AC6): its box, its description as the plan has
/// it, its amount and dates. It counts toward Part II. For a practice that
/// fits several items, it is only the work no answer has placed (D87).
final class OwnLinePractice {
  OwnLinePractice({
    required this.practice,
    required this.reason,
    required this.checked,
    this.amount = '',
    this.dates = '',
    Iterable<FormItem> candidates = const [],
  }) : candidates = List.unmodifiable(candidates);

  final PlannedPracticeInfo practice;
  final OwnLineReason reason;

  /// Its box: work in the year, or a done mark.
  final bool checked;

  /// The year's amounts with their units ("12.5 acres"); empty for none.
  final String amount;

  /// The dates of its work (`workDates`); empty for none.
  final String dates;

  /// For [OwnLineReason.severalCandidates], the items it may belong in.
  final List<FormItem> candidates;
}

/// One of Part II's seven boxes (S06-6 AC4).
final class PartTwoBox {
  const PartTwoBox({
    required this.activity,
    required this.field,
    required this.state,
    required this.reading,
    required this.unplannedOnly,
  });

  final Activity activity;

  /// The box, worked out from Part IV (`anyChecked`) or answered.
  final FilledField field;

  /// The app's reading of the activity (LOG-7); [ActivityState.notInPlan]
  /// with no plan in effect.
  final ActivityState state;

  /// The reading as the screen shows it: "Met", "In progress: 40 of 60
  /// acres", "In progress", "Not started", "Not in plan".
  final String reading;

  /// Whether only unplanned work, or work outside the plan's years, was
  /// logged under the activity: [unplannedWorkHint] shows.
  final bool unplannedOnly;

  bool get isChecked => field.isChecked;
}

/// One part of the form, worked out.
final class FilledPart {
  FilledPart({
    required this.part,
    required Iterable<FilledItem> items,
    Iterable<OwnLinePractice> ownLines = const [],
  }) : items = List.unmodifiable(items),
       ownLines = List.unmodifiable(ownLines);

  final FormPart part;
  final List<FilledItem> items;

  /// The practices on a line of their own, after [items] (Part IV's
  /// activities only).
  final List<OwnLinePractice> ownLines;
}

/// The form, worked out for the year (D52).
final class FilledForm {
  FilledForm({
    required this.form,
    required Iterable<FilledPart> parts,
    required Iterable<PartTwoBox> partTwo,
    Iterable<EntryToFinish> entriesToFinish = const [],
  }) : parts = List.unmodifiable(parts),
       partTwo = List.unmodifiable(partTwo),
       entriesToFinish = List.unmodifiable(entriesToFinish),
       _byKey = {
         for (final part in parts)
           for (final item in part.items)
             for (final field in item.fields) field.key: field,
       };

  final FormDefinition form;
  final List<FilledPart> parts;

  /// Part II's boxes, in the form's order.
  final List<PartTwoBox> partTwo;

  /// The year's entries with a question asked first and no answer (S10-6),
  /// practice by practice.
  final List<EntryToFinish> entriesToFinish;

  final Map<String, FilledField> _byKey;

  /// The field with full key [key], or null.
  FilledField? operator [](String key) => _byKey[key];

  /// Every field, in the form's order.
  Iterable<FilledField> get fields => _byKey.values;

  /// Every item, in the form's order.
  Iterable<FilledItem> get items => parts.expand((part) => part.items);

  /// Every practice on a line of its own.
  Iterable<OwnLinePractice> get ownLines =>
      parts.expand((part) => part.ownLines);

  /// What the form's pages print, by full key (`layoutForm`): every field
  /// with a value; the certification's date never.
  Map<String, String> get printedValues => {
    for (final field in fields)
      if (field.value.isNotEmpty) field.key: field.value,
  };
}

final _filled = Expando<FilledForm>('filled form');

/// The year's report's form, worked out once per report.
extension YearReportForm on YearReport {
  FilledForm get filledForm => _filled[this] ??= fillForm(this);
}

/// The form of [report], worked out (S06-6). See [FilledForm].
FilledForm fillForm(YearReport report) => _Filler(report).run();

/// The keys of the fields the app has a value for in the year of [report],
/// answered or not: what "Start from last year" leaves to the app (S13-2).
/// Not "Additional Information", which is the person's own words.
/// A number the map has is among them under a box a person unticked, where
/// it doesn't print.
///
/// [placing] are `item_for` answers about to be copied: they put practices
/// in items, whose lines the app then fills.
Set<String> appFilledKeys(
  YearReport report, {
  Map<String, String> placing = const {},
}) => (_Filler(report, placing: placing)..run())._appFilled;

typedef _AppValue = ({String value, FormValueSource source});

/// [fields] and the fields under them, depth first in the form's order.
Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
  for (final field in fields) {
    yield field;
    yield* _walk(field.fields);
  }
}

const _noValue = (value: '', source: FormValueSource.none);

/// A practice's work in one place of the form: all of the year's, or the
/// entries placed there (S10-3; log-details.md F3, 6.5).
final class _Work {
  const _Work(this.practice, this.entries, {required this.done});

  final PlannedPracticeInfo practice;
  final List<EntryInfo> entries;

  /// Whether the practice's done mark counts here.
  final bool done;

  bool get isWorked => entries.isNotEmpty || done;
}

final class _Filler {
  _Filler(this.report, {this.placing = const {}}) : form = report.form;

  final YearReport report;
  final FormDefinition form;

  /// `item_for` answers read where the year has none.
  final Map<String, String> placing;

  /// The fields whose rule gave a value.
  final _appFilled = <String>{};

  /// The practices whose work counts in the year, by key: the year's plan
  /// practices in plan order, then retired ones with work (design 6.6).
  final _counted = <String, PlannedPracticeInfo>{};
  final _entries = <String, List<EntryInfo>>{};
  final _done = <String>{};

  /// What entries say about their work, by entry id, as it counts.
  final _answers = <String, Map<String, DetailAnswer>>{};

  /// Each entry's place in the year's work, which date order falls back on.
  final _orderOf = <String, int>{};

  /// The lines and entries with details missing; null without the questions
  /// file.
  late final _missing = switch (report.workDetails) {
    final questions? => MissingDetails(questions, report.entryDetails),
    null => null,
  };

  final _itemWork = <String, List<_Work>>{};
  final _itemCandidates = <String, List<ItemCandidate>>{};
  final _ownLines = <Activity, List<OwnLinePractice>>{};

  FilledForm run() {
    _readWork();
    _place();
    final parts = [for (final part in form.parts) _fillPart(part)];
    final boxes = <PartTwoBox>[];
    final withPartTwo = [
      for (final part in parts)
        FilledPart(
          part: part.part,
          items: [
            for (final item in part.items)
              FilledItem(
                item: item.item,
                fields: [
                  for (final field in item.fields)
                    if (field.field.fill?.known == FillRuleName.anyChecked)
                      _partTwo(field.field, parts, boxes)
                    else
                      field,
                ],
                practices: item.practices,
                candidates: item.candidates,
                missing: item.missing,
                hasWork: item.hasWork,
              ),
          ],
          ownLines: part.ownLines,
        ),
    ];
    return FilledForm(
      form: form,
      parts: withPartTwo,
      partTwo: boxes,
      entriesToFinish:
          _missing?.entriesToFinish([
            for (final practice in _counted.values)
              (practice, _entriesOf(practice)),
          ]) ??
          const [],
    );
  }

  // ------------------------------------------------------------ the work

  void _readWork() {
    for (final practice
        in report.plan?.practices ?? const <PlannedPracticeInfo>[]) {
      _counted[practice.practiceKey] = practice;
    }
    for (final group in report.work) {
      final practice = group.practice;
      if (practice == null ||
          (group.status != ExportPlanStatus.planned &&
              group.status != ExportPlanStatus.retired)) {
        continue;
      }
      _counted.putIfAbsent(practice.practiceKey, () => practice);
      _entries.putIfAbsent(practice.practiceKey, () => []).addAll([
        for (final entry in group.entries) entry.entry.info,
      ]);
      for (final entry in group.entries) {
        _orderOf[entry.entry.id] = _orderOf.length;
      }
    }
    for (final progress
        in report.summary?.practices ?? const <PracticeProgress>[]) {
      if (progress.markedDone) _done.add(progress.practice.practiceKey);
    }
  }

  List<EntryInfo> _entriesOf(PlannedPracticeInfo practice) =>
      _entries[practice.practiceKey] ?? const [];

  /// All of [practice]'s work in the year.
  _Work _workOf(PlannedPracticeInfo practice) => _Work(
    practice,
    _entriesOf(practice),
    done: _done.contains(practice.practiceKey),
  );

  /// [entries] with a place counted once for a practice (S13-1, D91), among
  /// these entries alone: an item's amount is what its own entries worked,
  /// though another item's worked there too.
  List<EntryInfo> _once(Iterable<EntryInfo> entries) =>
      countedOnce(entries, report.pickedPlaces, year: report.year).entries;

  /// The total of [work] in its practice's unit, as Home sums it
  /// (`evaluatePractice`). Amounts are never added across practices (O89).
  UnitTotals _totals(_Work work) {
    final total = evaluatePractice(
      practice: work.practice,
      year: report.year,
      entries: _once(work.entries),
    ).loggedTotal;
    return total == 0 ? const {} : {work.practice.unit: total};
  }

  List<WorkSpan> _spans(Iterable<_Work> works) => [
    for (final work in works)
      for (final entry in work.entries)
        (start: entry.startDate, end: entry.endDate),
  ];

  String _summary(Iterable<_Work> works) => workSummariesText([
    for (final work in works)
      (
        description: work.practice.description,
        entryCount: work.entries.length,
        totals: _totals(work),
        spans: _spans([work]),
      ),
  ]);

  /// What [entry] says about its work, by detail key: only the answers that
  /// count (`readAnswers`).
  Map<String, DetailAnswer> _answersOf(EntryInfo entry) =>
      _answers[entry.id] ??= switch ((
        report.workDetails,
        report.entryDetails[entry.id],
      )) {
        (final questions?, final stored?) => {
          for (final answer in readAnswers(questions, stored))
            answer.question.detailKey: answer,
        },
        _ => const {},
      };

  /// The entries of [works] with their answers, in date order.
  List<DetailedEntry> _detailed(Iterable<_Work> works) =>
      [
        for (final work in works)
          for (final entry in work.entries)
            DetailedEntry(entry, _answersOf(entry)),
      ]..sort((a, b) {
        final byDate = a.entry.startDate.compareTo(b.entry.startDate);
        return byDate != 0
            ? byDate
            : _orderOf[a.entry.id]!.compareTo(_orderOf[b.entry.id]!);
      });

  /// The census records behind [works] (S07-14; design 6.7, "the
  /// item's records"): the year's surveys, harvest records and nest box
  /// rounds (S17-8) whose entry counts toward them, the entries `workLogged`
  /// counts. Unplanned census work isn't among them (O64).
  CensusItemRecords _records(Iterable<_Work> works) {
    final ids = {
      for (final work in works)
        for (final entry in work.entries) entry.id,
    };
    return CensusItemRecords(report.census, ids, nestBoxes: report.nestBoxes);
  }

  // ---------------------------------------------------------- placement

  String? _answer(String key) {
    final answer = report.answers[key];
    return answer != null && readsAsAnswer(form, key, answer.value)
        ? answer.value
        : placing[key];
  }

  void _place() {
    final itemsOf = <String, List<FormItem>>{};
    for (final item in form.allItems) {
      for (final key in item.catalogKeys) {
        itemsOf.putIfAbsent(key, () => []).add(item);
      }
    }
    void ownLine(
      _Work work,
      OwnLineReason reason, [
      List<FormItem> candidates = const [],
    ]) {
      final practice = work.practice;
      _ownLines
          .putIfAbsent(practice.activity, () => [])
          .add(
            OwnLinePractice(
              practice: practice,
              reason: reason,
              checked: work.isWorked,
              amount: amountsText(_totals(work), countWord: practice.countWord),
              dates: workDatesText(_spans([work])),
              candidates: candidates,
            ),
          );
    }

    for (final practice in _counted.values) {
      final catalogKey = practice.catalogKey;
      final items = catalogKey == null
          ? const <FormItem>[]
          : itemsOf[catalogKey] ?? const <FormItem>[];
      if (items.isEmpty) {
        ownLine(
          _workOf(practice),
          catalogKey == null ? OwnLineReason.ownWords : OwnLineReason.notOnForm,
        );
      } else if (items.length == 1) {
        _itemWork
            .putIfAbsent(items.single.key, () => [])
            .add(_workOf(practice));
      } else {
        _placeAmong(items, practice, ownLine);
      }
    }
  }

  /// Places [practice]'s work among the several [items] it fits (S06-6 AC6;
  /// S10-3, D87; log-details.md 6.5): an entry goes in each item its own
  /// answer names. One that names none, and the done mark, follow the
  /// practice's `item_for` answers: into each answered `yes` (`no` reads as
  /// no answer), else a line of its own.
  void _placeAmong(
    List<FormItem> items,
    PlannedPracticeInfo practice,
    void Function(_Work, OwnLineReason, List<FormItem>) ownLine,
  ) {
    final chosen = {
      for (final item in items)
        if (_answer(itemForKey(form, practice.catalogKey!, item.key)) ==
            answerYes)
          item.key,
    };
    bool names(EntryInfo entry, FormItem item) {
      final place = item.placeBy;
      return place != null &&
          (_answersOf(entry)[place.detail]?.options.any(
                (option) => option.key == place.option,
              ) ??
              false);
    }

    final all = _workOf(practice);
    final unplaced = [
      for (final entry in all.entries)
        if (!items.any((item) => names(entry, item))) entry,
    ];
    // Work, or a plan's practice with none yet, that still needs a place. A
    // done mark needs none once an entry has said where the work was.
    final needsPlace = unplaced.isNotEmpty || all.entries.isEmpty;
    for (final item in items) {
      final here = chosen.contains(item.key);
      final entries = [
        for (final entry in all.entries)
          if (names(entry, item) || (here && unplaced.contains(entry))) entry,
      ];
      final placedHere = here && (needsPlace || all.done);
      if (entries.isNotEmpty || placedHere) {
        _itemWork
            .putIfAbsent(item.key, () => [])
            .add(_Work(practice, entries, done: here && all.done));
      }
      if (needsPlace || placedHere) {
        _itemCandidates
            .putIfAbsent(item.key, () => [])
            .add(ItemCandidate(practice, placed: here));
      }
    }
    if (chosen.isEmpty && needsPlace) {
      ownLine(
        _Work(practice, unplaced, done: all.done),
        OwnLineReason.severalCandidates,
        items,
      );
    }
  }

  // ------------------------------------------------------------- fields

  FilledPart _fillPart(FormPart part) => FilledPart(
    part: part,
    items: [for (final item in part.items) _fillItem(part, item)],
    ownLines: part.activity == null
        ? const []
        : _ownLines[part.activity] ?? const [],
  );

  FilledItem _fillItem(FormPart part, FormItem item) {
    final works = _itemWork[item.key] ?? const <_Work>[];
    final fields = _withoutUnticked(item.fields, {
      for (final field in _walk(item.fields))
        field.fullKey: _fill(field, _ruleValue(field, part, item)),
    });
    return FilledItem(
      item: item,
      fields: fields,
      practices: [for (final work in works) work.practice],
      candidates: _itemCandidates[item.key] ?? const [],
      missing: _missingLines(item, fields, works),
      hasWork: works.any((work) => work.isWorked),
    );
  }

  /// The [filled] fields of [defs] in order, but for what the map gives
  /// under a box a person unticked (S13-2): "no bat boxes" has no number.
  List<FilledField> _withoutUnticked(
    List<FormFieldDef> defs,
    Map<String, FilledField> filled, {
    bool unticked = false,
  }) => [
    for (final def in defs)
      if (filled[def.fullKey]! case final field) ...[
        unticked && field.source == FormValueSource.map
            ? FilledField(field: def, value: '', source: FormValueSource.none)
            : field,
        ..._withoutUnticked(
          def.fields,
          filled,
          unticked:
              unticked ||
              def.kind == FormFieldKind.check &&
                  field.isAnswered &&
                  !field.isChecked,
        ),
      ],
  ];

  /// The lines of [item] its [works] leave blank (S10-6). A rule that names
  /// its practices reads their work wherever it is placed, so "Method of
  /// control:" is missing for a trapping job placed under Coyotes.
  List<MissingLine> _missingLines(
    FormItem item,
    List<FilledField> fields,
    List<_Work> works,
  ) {
    final byKey = {for (final field in fields) field.key: field};
    return _missing?.linesOf(
          item,
          stateOf: (def) {
            final field = byKey[def.fullKey]!;
            return (isFilled: field.isFilledIn, isAnswered: field.isAnswered);
          },
          scopeOf: (rule) => [
            for (final entry in _scope(rule, works))
              if (_counted[entry.entry.practiceKey] case final practice?)
                (practice, entry.entry),
          ],
          worked: [
            for (final work in works)
              if (work.entries.isNotEmpty) work.practice,
          ],
        ) ??
        const [];
  }

  /// [field] with the year's answer over [app], the rule's value (S06-6
  /// AC3, AC10).
  FilledField _fill(FormFieldDef field, _AppValue app) {
    // "Additional Information" is the person's own words: the app's summary
    // is there for a year without any, so last year's still copy.
    if (app.value.isNotEmpty && field.kind != FormFieldKind.longText) {
      _appFilled.add(field.fullKey);
    }
    if (field.fullKey == certificationDateKey(form)) {
      // Left for ink, whatever is stored (AC10): kept, never printed.
      return FilledField(field: field, value: '', source: FormValueSource.none);
    }
    final answer = report.answers[field.fullKey];
    if (answer != null &&
        !_givesWay(field, answer, app) &&
        readsAsAnswer(form, field.fullKey, answer.value)) {
      return FilledField(
        field: field,
        value: answer.value!,
        source: FormValueSource.answer,
        appValue: app.value,
        copiedFromYear: answer.copiedFromYear,
      );
    }
    return FilledField(
      field: field,
      value: app.value,
      source: app.value.isEmpty ? FormValueSource.none : app.source,
    );
  }

  /// Whether [answer] is last year's, copied and not looked at yet, on a
  /// line the app has this year's value for: this year's prints (D13-1).
  /// "Additional Information" is the person's own words, so it stays.
  bool _givesWay(FormFieldDef field, ReportAnswerInfo answer, _AppValue app) =>
      answer.copiedFromYear != null &&
      app.value.isNotEmpty &&
      field.kind != FormFieldKind.longText;

  /// The entries [rule], a detail rule, reads: those of the item's [works],
  /// or of the practices it names, that meet its `when`.
  List<DetailedEntry> _scope(FillRule rule, List<_Work> works) => entriesWhere(
    _detailed(
      rule.catalogKeys.isEmpty
          ? works
          : [
              for (final practice in _counted.values)
                if (rule.catalogKeys.contains(practice.catalogKey))
                  _workOf(practice),
            ],
    ),
    rule.when,
  );

  /// How many features of type [featureType] were on the year's map.
  int _onMap(String? featureType) => report.mapFeatures
      .where((feature) => feature.type.name == featureType)
      .length;

  /// How many places of type [featureType] the entries of [works] name,
  /// each once, those deleted since included; empty for none.
  String _placesNamed(List<_Work> works, String featureType) {
    final entries = {
      for (final work in works)
        for (final entry in work.entries) entry.id,
    };
    final count = report.workByPlace.entries
        .where(
          (place) =>
              report.placeTypes[place.key]?.name == featureType &&
              place.value.any((work) => entries.contains(work.entry.id)),
        )
        .length;
    return count == 0 ? '' : '$count';
  }

  _AppValue _ruleValue(FormFieldDef field, FormPart part, FormItem item) {
    final rule = field.fill;
    final known = rule?.known;
    if (rule == null || known == null) return _noValue;
    final works = _itemWork[item.key] ?? const <_Work>[];
    _AppValue log(String value) => (value: value, source: FormValueSource.log);
    _AppValue details(String? value) =>
        (value: value?.trim() ?? '', source: FormValueSource.propertyDetails);
    final owner = report.owners.firstOrNull;
    final cover = report.cover;
    switch (known) {
      case FillRuleName.workLogged:
        final only = rule.catalogKeys;
        final counted = only.isEmpty
            ? works
            : works.where((work) => only.contains(work.practice.catalogKey));
        return log(counted.any((work) => work.isWorked) ? answerYes : '');
      case FillRuleName.loggedAmount:
        final unit = PracticeUnit.values.asNameMap()[rule.unit];
        if (unit == null) return _noValue;
        return log(practiceAmountsText(works.map(_totals), unit));
      case FillRuleName.largestAmount:
        final unit = PracticeUnit.values.asNameMap()[rule.unit];
        if (unit == null) return _noValue;
        return log(largestAmountText(works.map(_totals), unit));
      case FillRuleName.workDates:
        return log(workDatesText(_spans(works)));
      case FillRuleName.workDate:
        final number = rule.number;
        if (number == null) return _noValue;
        return log(workDateText(_spans(works), number));
      case FillRuleName.featureCount:
        final count = _onMap(rule.featureType);
        return (value: count == 0 ? '' : '$count', source: FormValueSource.map);
      case FillRuleName.featureAny:
        return (
          value: _onMap(rule.featureType) == 0 ? '' : answerYes,
          source: FormValueSource.map,
        );
      case FillRuleName.placesAmount:
        if (rule.featureType case final type?) {
          return log(_placesNamed(works, type));
        }
        final unit = PracticeUnit.values.asNameMap()[rule.unit];
        if (unit == null) return _noValue;
        return log(
          largestAmountText([
            for (final work in works) _totals(work),
            {
              unit: distinctPlacesAmount(
                [for (final work in works) ...work.entries],
                report.pickedPlaces,
                year: report.year,
                unit: unit,
              ),
            },
          ], unit),
        );
      case FillRuleName.boxTargetSpecies:
        return (
          value: report.boxTargetNames.join(', '),
          source: FormValueSource.map,
        );
      case FillRuleName.workSummary:
        final activity = part.activity;
        final scope = rule.scope == 'activity' && activity != null
            ? [
                for (final practice in _counted.values)
                  if (practice.activity == activity) _workOf(practice),
              ]
            : works;
        return log(_summary(scope));
      case FillRuleName.detailChecked:
        return log(
          detailIsChecked(_scope(rule, works), rule.details, rule.options)
              ? answerYes
              : '',
        );
      case FillRuleName.detailText:
        return log(detailListText(_scope(rule, works), rule.details));
      case FillRuleName.detailChoice:
        return log(detailYesNo(_scope(rule, works), rule.details.single));
      case FillRuleName.detailSum:
        return log(detailSumText(_scope(rule, works), rule.details.single));
      case FillRuleName.detailEach:
        return log(
          [
            detailEachText(
              _scope(rule, works),
              rule.details.single,
              withAmount: rule.withAmount,
              withDate: rule.withDate,
            ),
            if (rule.withNestBoxChecks) nestBoxCheckDatesText(_records(works)),
          ].where((text) => text.isNotEmpty).join('; '),
        );
      case FillRuleName.amountWhere:
        final unit = PracticeUnit.values.asNameMap()[rule.unit];
        if (unit == null) return _noValue;
        return log(
          amountWhereText([
            for (final entry in _once([
              for (final DetailedEntry(:entry) in _scope(rule, works)) entry,
            ]))
              DetailedEntry(entry, const {}),
          ], unit),
        );
      case FillRuleName.anyChecked:
        // Worked out once Part IV is (run's second pass).
        return _noValue;
      case FillRuleName.censusSpecies:
        return log(censusSpeciesText(_records(works)));
      case FillRuleName.routeLength:
        return log(routeLengthText(_records(works)));
      case FillRuleName.routeVisibility:
        return log(routeVisibilityText(_records(works)));
      case FillRuleName.censusSummary:
        // With no census record behind the item, `workSummary`'s sentence
        // (S07-14 AC4): a plain entry reads as in v0.6.0.
        return log(censusSummaryText(_records(works)) ?? _summary(works));
      case FillRuleName.observedFrom:
        final from = rule.from;
        if (from == null) return _noValue;
        return log(observedFromChecked(_records(works), from) ? answerYes : '');
      case FillRuleName.harvestHas:
        final what = rule.what;
        if (what == null) return _noValue;
        return log(harvestHasChecked(_records(works), what) ? answerYes : '');
      case FillRuleName.year:
        return (value: '${report.year}', source: FormValueSource.report);
      case FillRuleName.accounts:
        return details(
          accountsText(
            cover.accounts,
            withCounties: accountsNameCounties(
              additionalCounties: cover.additionalCounties,
              accounts: cover.accounts,
            ),
          ),
        );
      case FillRuleName.ownerNames:
        return details(
          ownerNamesText([for (final owner in report.owners) owner.name]),
        );
      case FillRuleName.ownerStreet:
        return details(owner?.street);
      case FillRuleName.ownerCityStateZip:
        return details(owner == null ? null : cityStateZipText(owner));
      case FillRuleName.ownerPhone:
        return details(owner?.phone);
      case FillRuleName.propertyName:
        return details(cover.propertyName);
      case FillRuleName.propertyCounty:
        return details(cover.majorityCounty);
      case FillRuleName.propertyAdditionalCounties:
        return details(cover.additionalCounties.join(', '));
      case FillRuleName.attachments:
        return (
          value: attachmentsText(
            workEntries: report.workEntries.length,
            photos: report.photos.length,
            documents: report.documents.length,
          ),
          source: FormValueSource.report,
        );
    }
  }

  // ------------------------------------------------------------ Part II

  /// Part II's box [field] (`anyChecked`, S06-6 AC4): checked when an item
  /// of its activity has its own box checked, by the app or the user, or a
  /// practice on a line of its own under it has work; an answer wins.
  FilledField _partTwo(
    FormFieldDef field,
    List<FilledPart> parts,
    List<PartTwoBox> boxes,
  ) {
    final activity = field.fill?.activity;
    if (activity == null) return _fill(field, _noValue);
    final checked = parts.any(
      (part) =>
          part.part.activity == activity &&
          (part.items.any((item) => item.box?.isChecked ?? false) ||
              part.ownLines.any((line) => line.checked)),
    );
    final filled = _fill(field, (
      value: checked ? answerYes : '',
      source: FormValueSource.log,
    ));
    final state =
        report.summary?.threeOfSeven?.states[activity] ??
        ActivityState.notInPlan;
    final countedWork = _counted.values.any(
      (p) => p.activity == activity && _entriesOf(p).isNotEmpty,
    );
    final otherWork = report.work.any(
      (group) =>
          group.activity == activity &&
          (group.status == ExportPlanStatus.unplanned ||
              group.status == ExportPlanStatus.outsidePlanYears),
    );
    boxes.add(
      PartTwoBox(
        activity: activity,
        field: filled,
        state: state,
        reading: _reading(activity, state),
        unplannedOnly: otherWork && !countedWork,
      ),
    );
    return filled;
  }

  /// "In progress: 40 of 60 acres" for an activity with one practice in
  /// progress that has a target; otherwise the state's label.
  String _reading(Activity activity, ActivityState state) {
    if (state != ActivityState.inProgress) return state.label;
    final inProgress = [
      for (final progress
          in report.summary?.practices ?? const <PracticeProgress>[])
        if (progress.practice.activity == activity &&
            progress.status == PracticeStatus.inProgress)
          progress,
    ];
    final label = inProgress.length == 1
        ? inProgress.single.progressLabel
        : null;
    return label == null ? state.label : '${state.label}: $label';
  }
}
