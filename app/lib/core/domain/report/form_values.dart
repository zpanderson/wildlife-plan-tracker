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
import '../entry_rules.dart';
import '../plan_rules.dart';
import '../practice_progress.dart';
import '../practice_unit.dart';
import '../three_of_seven.dart';
import 'answer_rules.dart';
import 'census_fill_rules.dart';
import 'entry_columns.dart' show ExportPlanStatus;
import 'fill_rules.dart';
import 'form_definition.dart';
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

  @override
  String toString() => 'FilledField($key, "$value", ${source.name})';
}

/// A plan practice that may belong in an item (S06-6 AC6): marked "may
/// belong here" until it is [placed] there by an `item_for` answer of
/// `yes`.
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
    this.hasWork = false,
  }) : fields = List.unmodifiable(fields),
       practices = List.unmodifiable(practices),
       candidates = List.unmodifiable(candidates);

  final FormItem item;

  /// Its fields, depth first in the form's order.
  final List<FilledField> fields;

  /// The plan practices filled into it: those whose catalog key it alone
  /// lists, and those put in it by an `item_for` answer of `yes`.
  final List<PlannedPracticeInfo> practices;

  /// The practices that could go in several items, this one among them.
  final List<ItemCandidate> candidates;

  /// Whether [practices] have work in the year, or a done mark.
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
/// it, its amount and dates. It counts toward Part II.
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
  }) : parts = List.unmodifiable(parts),
       partTwo = List.unmodifiable(partTwo),
       _byKey = {
         for (final part in parts)
           for (final item in part.items)
             for (final field in item.fields) field.key: field,
       };

  final FormDefinition form;
  final List<FilledPart> parts;

  /// Part II's boxes, in the form's order.
  final List<PartTwoBox> partTwo;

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

typedef _AppValue = ({String value, FormValueSource source});

/// [fields] and the fields under them, depth first in the form's order.
Iterable<FormFieldDef> _walk(List<FormFieldDef> fields) sync* {
  for (final field in fields) {
    yield field;
    yield* _walk(field.fields);
  }
}

const _noValue = (value: '', source: FormValueSource.none);

final class _Filler {
  _Filler(this.report) : form = report.form;

  final YearReport report;
  final FormDefinition form;

  /// The practices whose work counts in the year, by key: the year's plan
  /// practices in plan order, then retired ones with work (design 6.6).
  final _counted = <String, PlannedPracticeInfo>{};
  final _entries = <String, List<EntryInfo>>{};
  final _done = <String>{};

  final _itemPractices = <String, List<PlannedPracticeInfo>>{};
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
                hasWork: item.hasWork,
              ),
          ],
          ownLines: part.ownLines,
        ),
    ];
    return FilledForm(form: form, parts: withPartTwo, partTwo: boxes);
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
    }
    for (final progress
        in report.summary?.practices ?? const <PracticeProgress>[]) {
      if (progress.markedDone) _done.add(progress.practice.practiceKey);
    }
  }

  List<EntryInfo> _entriesOf(PlannedPracticeInfo practice) =>
      _entries[practice.practiceKey] ?? const [];

  bool _hasWork(PlannedPracticeInfo practice) =>
      _entriesOf(practice).isNotEmpty || _done.contains(practice.practiceKey);

  /// The year's totals of [practices], each in its own unit as Home sums
  /// it (`evaluatePractice`), added up by unit (S06-6 AC7).
  UnitTotals _totals(Iterable<PlannedPracticeInfo> practices) {
    final totals = <PracticeUnit, double>{};
    for (final practice in practices) {
      final total = evaluatePractice(
        practice: practice,
        year: report.year,
        entries: _entriesOf(practice),
      ).loggedTotal;
      if (total == 0) continue;
      final sum = (totals[practice.unit] ?? 0) + total;
      totals[practice.unit] = (sum * 100).round() / 100;
    }
    return totals;
  }

  List<WorkSpan> _spans(Iterable<PlannedPracticeInfo> practices) => [
    for (final practice in practices)
      for (final entry in _entriesOf(practice))
        (start: entry.startDate, end: entry.endDate),
  ];

  int _entryCount(Iterable<PlannedPracticeInfo> practices) =>
      practices.fold(0, (sum, p) => sum + _entriesOf(p).length);

  /// The census records behind [practices] (S07-14; design 6.7, "the
  /// item's records"): the year's surveys and harvest records whose entry
  /// counts toward them, the entries `workLogged` counts. Unplanned census
  /// work isn't among them (O64).
  CensusItemRecords _records(Iterable<PlannedPracticeInfo> practices) {
    final census = report.census;
    final ids = {
      for (final practice in practices)
        for (final entry in _entriesOf(practice)) entry.id,
    };
    return census == null
        ? CensusItemRecords.none
        : CensusItemRecords(census, ids);
  }

  // ---------------------------------------------------------- placement

  String? _answer(String key) {
    final answer = report.answers[key];
    return answer != null && readsAsAnswer(form, key, answer.value)
        ? answer.value
        : null;
  }

  void _place() {
    final itemsOf = <String, List<FormItem>>{};
    for (final item in form.allItems) {
      for (final key in item.catalogKeys) {
        itemsOf.putIfAbsent(key, () => []).add(item);
      }
    }
    void ownLine(
      PlannedPracticeInfo practice,
      OwnLineReason reason, [
      List<FormItem> candidates = const [],
    ]) {
      _ownLines
          .putIfAbsent(practice.activity, () => [])
          .add(
            OwnLinePractice(
              practice: practice,
              reason: reason,
              checked: _hasWork(practice),
              amount: amountsText(
                _totals([practice]),
                countWord: practice.countWord,
              ),
              dates: workDatesText(_spans([practice])),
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
          practice,
          catalogKey == null ? OwnLineReason.ownWords : OwnLineReason.notOnForm,
        );
      } else if (items.length == 1) {
        _itemPractices.putIfAbsent(items.single.key, () => []).add(practice);
      } else {
        // Several candidates (S06-6 AC6): filled into each answered `yes`;
        // `no` reads as no answer.
        final placed = {
          for (final item in items)
            if (_answer(itemForKey(form, catalogKey!, item.key)) == answerYes)
              item.key,
        };
        for (final item in items) {
          final here = placed.contains(item.key);
          if (here) {
            _itemPractices.putIfAbsent(item.key, () => []).add(practice);
          }
          _itemCandidates
              .putIfAbsent(item.key, () => [])
              .add(ItemCandidate(practice, placed: here));
        }
        if (placed.isEmpty) {
          ownLine(practice, OwnLineReason.severalCandidates, items);
        }
      }
    }
  }

  // ------------------------------------------------------------- fields

  FilledPart _fillPart(FormPart part) => FilledPart(
    part: part,
    items: [
      for (final item in part.items)
        FilledItem(
          item: item,
          fields: [
            for (final field in _walk(item.fields))
              _fill(field, _ruleValue(field, part, item)),
          ],
          practices: _itemPractices[item.key] ?? const [],
          candidates: _itemCandidates[item.key] ?? const [],
          hasWork: (_itemPractices[item.key] ?? const []).any(_hasWork),
        ),
    ],
    ownLines: part.activity == null
        ? const []
        : _ownLines[part.activity] ?? const [],
  );

  /// [field] with the year's answer over [app], the rule's value (S06-6
  /// AC3, AC10).
  FilledField _fill(FormFieldDef field, _AppValue app) {
    if (field.fullKey == certificationDateKey(form)) {
      // Left for ink, whatever is stored (AC10): kept, never printed.
      return FilledField(field: field, value: '', source: FormValueSource.none);
    }
    final answer = report.answers[field.fullKey];
    if (answer != null && readsAsAnswer(form, field.fullKey, answer.value)) {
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

  _AppValue _ruleValue(FormFieldDef field, FormPart part, FormItem item) {
    final rule = field.fill;
    final known = rule?.known;
    if (rule == null || known == null) return _noValue;
    final practices = _itemPractices[item.key] ?? const <PlannedPracticeInfo>[];
    _AppValue log(String value) => (value: value, source: FormValueSource.log);
    _AppValue details(String? value) =>
        (value: value?.trim() ?? '', source: FormValueSource.propertyDetails);
    final owner = report.owners.firstOrNull;
    final cover = report.cover;
    switch (known) {
      case FillRuleName.workLogged:
        final only = rule.catalogKeys;
        final counted = only.isEmpty
            ? practices
            : practices.where((p) => only.contains(p.catalogKey));
        return log(counted.any(_hasWork) ? answerYes : '');
      case FillRuleName.loggedAmount:
        final unit = PracticeUnit.values.asNameMap()[rule.unit];
        if (unit == null) return _noValue;
        return log(loggedAmountText(_totals(practices), unit));
      case FillRuleName.workDates:
        return log(workDatesText(_spans(practices)));
      case FillRuleName.workDate:
        final number = rule.number;
        if (number == null) return _noValue;
        return log(workDateText(_spans(practices), number));
      case FillRuleName.featureCount:
        final count = report.mapFeatures
            .where((feature) => feature.type.name == rule.featureType)
            .length;
        return (value: count == 0 ? '' : '$count', source: FormValueSource.map);
      case FillRuleName.workSummary:
        final activity = part.activity;
        final scope = rule.scope == 'activity' && activity != null
            ? [
                for (final practice in _counted.values)
                  if (practice.activity == activity) practice,
              ]
            : practices;
        return log(
          workSummaryText(
            entryCount: _entryCount(scope),
            totals: _totals(scope),
            spans: _spans(scope),
          ),
        );
      case FillRuleName.anyChecked:
        // Worked out once Part IV is (run's second pass).
        return _noValue;
      case FillRuleName.censusSpecies:
        return log(censusSpeciesText(_records(practices)));
      case FillRuleName.routeLength:
        return log(routeLengthText(_records(practices)));
      case FillRuleName.routeVisibility:
        return log(routeVisibilityText(_records(practices)));
      case FillRuleName.censusSummary:
        // With no census record behind the item, `workSummary`'s sentence
        // (S07-14 AC4): a plain entry reads as in v0.6.0.
        return log(
          censusSummaryText(_records(practices)) ??
              workSummaryText(
                entryCount: _entryCount(practices),
                totals: _totals(practices),
                spans: _spans(practices),
              ),
        );
      case FillRuleName.observedFrom:
        final from = rule.from;
        if (from == null) return _noValue;
        return log(
          observedFromChecked(_records(practices), from) ? answerYes : '',
        );
      case FillRuleName.harvestHas:
        final what = rule.what;
        if (what == null) return _noValue;
        return log(
          harvestHasChecked(_records(practices), what) ? answerYes : '',
        );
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
