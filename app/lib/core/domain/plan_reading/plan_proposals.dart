/// From a filled plan form's answers to what the app can use of them
/// (S14-3; plan-reading design 3 and 6.4; D94 to D96, D101).
///
/// A blank is better than a wrong value: a value starts ticked only when it
/// is exactly what was typed, the app's own field would take it, and it is
/// in a part whose wording is the form's. Everything else is still there to
/// show, in the plan's words.
library;

import '../activity.dart';
import '../ecoregion.dart';
import '../high_fence.dart';
import '../plan_input.dart';
import '../practice_input.dart';
import '../practice_unit.dart';
import '../property_details_input.dart';
import '../property_input.dart';
import '../text_input.dart';
import 'plan_answers.dart';
import 'plan_form.dart';
import 'plan_reading.dart';
import 'plan_shape.dart';
import 'plan_ticks.dart';

/// The lists a name must be on to be used.
final class PlanLists {
  const PlanLists({required this.county, required this.ecoregions});

  /// The Texas county a name is exactly, or null: the county directory's
  /// `matchCounty`.
  final ({String fips, String name})? Function(String text) county;

  final EcoregionData ecoregions;
}

/// Why a value doesn't start ticked, as the screen says it.
abstract final class ReadDoubts {
  static const fromPicture = 'Read from a picture. Check it against your plan.';
  static const photosDisagree =
      'Two photos of this page give different answers. Check it against your '
      'plan.';
  static const severalLines =
      'This answer runs over several lines, so a word may be missing.';
  static const besideOther =
      "There's other writing beside this answer on the form.";
  static const saysNothing = 'The plan gives no value here.';
  static const mayNotAnswer = 'These words may not be an answer.';
  static const notANumber = "This isn't only a number.";
  static const unitNotSaid =
      "The form doesn't say which unit this number is in.";
  static const notOneCounty = "This isn't the name of one Texas county.";
  static const notAnEcoregion = "This isn't one of TPWD's ecoregions by name.";
  static const notYears = "This isn't one year, or a first and last year.";
  static const notCityStateZip = "This isn't a city, a state and a ZIP code.";
  static const twoBoxes = 'More than one box is ticked.';
  static const notATick = 'This box has words in it, not an X.';
  static const pickPractice =
      "The form doesn't say which practice this is. Pick one. You can add "
      'another in the Practices step.';
  static const notNamed =
      "The app's practice may not be the one your plan means here.";
  static const boxEmpty =
      "Its box isn't ticked, but something is written under it.";
  static const activityNotTicked =
      "It's ticked in Part VIII, but its activity isn't in Part V.";
  static const oneIsNotANumber =
      "These amounts can't be added up: one isn't only a number.";
  static const oneNotRead = "One of this practice's amounts couldn't be read.";
  static const twoPractices =
      "This is one amount for two practices. Enter each one's own.";
}

/// What a filled [form] says, from its [answers]. [today] is for the plan's
/// years, which the wizard's own rule limits.
///
/// Gives [PlanReadOutcome.otherForm] when a Word file isn't this form.
PlanReading readPlan(
  PlanForm form,
  PlanAnswers answers, {
  required PlanLists lists,
  required DateTime today,
}) {
  final placed = placeAnswers(form, answers);
  if (placed == null) {
    return const PlanReading.notRead(PlanReadOutcome.otherForm);
  }
  return _Proposals(
    form,
    answers.readBy,
    placed,
    lists,
    today,
    answers.pagesNotRead,
  ).read();
}

/// A filled field.
typedef _Filled = ({PlanFormField field, String text});

/// A practice as one item gives it, before items that are the same practice
/// are joined.
typedef _Proposed = ({
  PlanFormItem item,
  List<String> choices,
  String? why,
  ReadAmount? amount,
  List<_Filled> words,
});

final class _Proposals {
  _Proposals(
    this.form,
    this.readBy,
    this.placed,
    this.lists,
    this.today,
    this.pagesNotRead,
  ) : filled = [
        for (final field in form.fields)
          if (field.kind != PlanFormFieldKind.hidden)
            if (placed.texts[field.number] case final text?
                when text.isNotEmpty)
              (field: field, text: text),
      ];

  final PlanForm form;
  final PlanReadBy readBy;
  final PlacedAnswers placed;
  final PlanLists lists;
  final DateTime today;
  final List<PlanPageNotRead> pagesNotRead;

  /// The filled fields, in the form's order.
  final List<_Filled> filled;

  final values = <ReadValue>[];
  final alsoWritten = <PlacedWords>[];
  final unplaced = <PlacedWords>[];

  late final _parts = {for (final part in form.parts) part.key: part};

  PlanReading read() {
    // What a PDF or a scan has in no field, the reader couldn't place. A
    // Word file's fields hold every answer, so what is outside them is a
    // note, unless its part wasn't read.
    for (final loose in placed.loose) {
      final lost =
          readBy != PlanReadBy.word ||
          placed.partsNotRead.contains(loose.words.part);
      (lost ? unplaced : alsoWritten).add(loose);
    }
    // A one-point field prints nothing, but something can be typed in it.
    for (final field in form.fields) {
      final text = placed.texts[field.number] ?? '';
      if (field.kind == PlanFormFieldKind.hidden && text.isNotEmpty) {
        alsoWritten.add((
          order: field.number.toDouble(),
          words: ReadWords(text: text, part: _parts[field.part]),
        ));
      }
    }
    for (final answer in filled) {
      final target = answer.field.target;
      if (answer.field.item != null) continue;
      if (target == null) {
        if (!_saidBesideIt(answer)) _also(answer);
      } else if (target.fill.first == PlanField.propertyHighFence) {
        // Read once, from all of its boxes together, below.
      } else {
        _value(answer, target);
      }
    }
    _highFence();
    values.sort((a, b) => a.field.number.compareTo(b.field.number));

    final ticked = _tickedActivities();
    final practices = _practices(ticked);
    return PlanReading(
      readBy: readBy,
      form: form,
      answered: filled.length,
      values: List.unmodifiable(values),
      practices: List.unmodifiable(practices),
      mismatches: [
        for (final activity in Activity.values)
          if (ticked[activity] == false &&
              filled.any(
                (a) =>
                    a.field.item?.activity == activity &&
                    _fills(a.field, PlanField.practiceCatalogKey) &&
                    isTick(a.text),
              ))
            activity,
      ],
      alsoWritten: _inOrder(alsoWritten),
      unplaced: _inOrder(unplaced),
      partsNotRead: placed.partsNotRead,
      pagesNotRead: pagesNotRead,
      partsPartlyRead: [
        for (final part in form.parts)
          if (!placed.partsNotRead.contains(part) &&
              form.fields.any(
                (field) =>
                    field.part == part.key &&
                    field.kind != PlanFormFieldKind.hidden &&
                    !placed.texts.containsKey(field.number) &&
                    !placed.elsewhere.contains(field.number),
              ))
            part,
      ],
    );
  }

  /// [all] in the form's order; at one place, as they were found.
  static List<ReadWords> _inOrder(List<PlacedWords> all) {
    final order = [for (final (i, words) in all.indexed) (words: words, i: i)]
      ..sort((a, b) {
        final byPlace = a.words.order.compareTo(b.words.order);
        return byPlace != 0 ? byPlace : a.i.compareTo(b.i);
      });
    return [for (final entry in order) entry.words.words];
  }

  // -------------------------------------------------------------------------
  // What holds a value back, whatever it says.

  /// Why nothing read from [answer] starts ticked, or null.
  String? _doubt(_Filled answer) {
    if (placed.disagreeing.contains(answer.field.number)) {
      return ReadDoubts.photosDisagree;
    }
    if (readBy == PlanReadBy.scan) return ReadDoubts.fromPicture;
    if (placed.besideOther.contains(answer.field.number)) {
      return ReadDoubts.besideOther;
    }
    if (_isWrapped(answer)) return ReadDoubts.severalLines;
    return null;
  }

  /// Whether [answer] is a page's lines, which can have lost a space or a
  /// letter where they break.
  bool _isWrapped(_Filled answer) =>
      readBy != PlanReadBy.word && answer.text.contains('\n');

  /// The fields that take a number or a name on a list, which an answer
  /// over several lines never gives (design 6.5, step 5).
  static const _exactWords = {
    PlanField.planStartYear,
    PlanField.planTargetSpecies,
    PlanField.propertyCounty,
    PlanField.propertyAdditionalCounties,
    PlanField.propertyTotalAcres,
    PlanField.propertyEcoregion,
  };

  static bool _fills(PlanFormField field, PlanField target) =>
      field.target?.fill.contains(target) ?? false;

  /// Whether [answer] is only the tick of a box whose own blank, after it,
  /// is filled: the blank's words then say it all.
  bool _saidBesideIt(_Filled answer) {
    final field = answer.field;
    if (field.kind != PlanFormFieldKind.box || !isTick(answer.text)) {
      return false;
    }
    if (field.number >= form.fields.length) return false;
    final next = form.fields[field.number];
    return next.kind == PlanFormFieldKind.blank &&
        next.label == field.label &&
        (placed.texts[next.number] ?? '').isNotEmpty;
  }

  ReadWords _words(_Filled answer) => ReadWords(
    text: answer.text,
    part: _parts[answer.field.part],
    field: answer.field,
    label: answer.field.label,
    ticked: answer.field.kind == PlanFormFieldKind.box && isTick(answer.text),
  );

  void _also(_Filled answer) => alsoWritten.add((
    order: answer.field.number.toDouble(),
    words: _words(answer),
  ));

  // -------------------------------------------------------------------------
  // Parts I to V and the preparer.

  void _add(
    _Filled answer,
    PlanField target, {
    String? value,
    String? shown,
    String? why,
    String? asWritten,
  }) => values.add(
    ReadValue(
      target: target,
      field: answer.field,
      asWritten: asWritten ?? answer.text,
      value: value,
      shown: shown,
      why: value == null
          ? why
          : why ??
                (mayNotAnswer(asWritten ?? answer.text)
                    ? ReadDoubts.mayNotAnswer
                    : _doubt(answer)),
    ),
  );

  /// Adds [value] when [problem], its field's own validation, is null; else
  /// only the words, with the problem.
  void _addChecked(
    _Filled answer,
    PlanField target,
    String? value,
    String? problem,
  ) => problem == null && value != null
      ? _add(answer, target, value: value)
      : _add(answer, target, why: problem ?? ReadDoubts.saysNothing);

  void _value(_Filled answer, PlanFormTarget target) {
    final field = target.fill.first;
    final text = answer.text;
    if (target.option case final option?) {
      return isTick(text)
          ? _add(
              answer,
              field,
              value: option,
              shown: field == PlanField.planActivities
                  ? Activity.fromName(option).label
                  : null,
            )
          : _add(answer, field, why: ReadDoubts.notATick);
    }
    if (saysNothing(text)) {
      return _add(answer, field, why: ReadDoubts.saysNothing);
    }
    if (_isWrapped(answer) && _exactWords.contains(field)) {
      return _add(answer, field, why: ReadDoubts.severalLines);
    }
    final line = cleanSingleLine(text);
    switch (field) {
      case PlanField.planStartYear:
        _years(answer);
      case PlanField.planTargetSpecies:
        _species(answer);
      case PlanField.planPreparer:
        _addChecked(answer, field, line, preparerError(text));
      case PlanField.propertyName:
        _addChecked(answer, field, line, propertyNameError(text));
      case PlanField.propertyCounty:
        final county = lists.county(text);
        county == null
            ? _add(answer, field, why: ReadDoubts.notOneCounty)
            : _add(answer, field, value: county.fips, shown: county.name);
      case PlanField.propertyAdditionalCounties:
        _additionalCounties(answer);
      case PlanField.propertyTotalAcres:
        final acres = numberOnly(text, PracticeUnit.acres);
        acres == null
            ? _add(answer, field, why: ReadDoubts.notANumber)
            : _addChecked(answer, field, acres, acresError(acres));
      case PlanField.propertyEcoregion:
        final ecoregion = lists.ecoregions.matchName(text);
        ecoregion == null
            ? _add(answer, field, why: ReadDoubts.notAnEcoregion)
            : _add(answer, field, value: ecoregion.key, shown: ecoregion.name);
      case PlanField.propertyLocationDescription:
        _addChecked(
          answer,
          field,
          cleanMultiline(text),
          locationDescriptionError(text),
        );
      case PlanField.propertyLegalDescription:
        _addChecked(
          answer,
          field,
          cleanMultiline(text),
          legalDescriptionError(text),
        );
      case PlanField.propertyHighFenceNote:
        _addChecked(
          answer,
          field,
          cleanMultiline(text),
          highFenceNoteError(text),
        );
      case PlanField.accountNumber:
        _addChecked(
          answer,
          field,
          cleanAccountNumber(text),
          accountNumberError(text),
        );
      case PlanField.ownerName:
        _addChecked(answer, field, line, ownerError(text));
      case PlanField.ownerMailingStreet:
        _addChecked(answer, field, line, streetError(text));
      case PlanField.ownerMailingCity:
        _cityStateZip(answer);
      case PlanField.ownerPhone:
        _addChecked(answer, field, line, phoneError(text));
      // Read with another field, or in Part VIII.
      case PlanField.planEndYear ||
          PlanField.planActivities ||
          PlanField.propertyHighFence ||
          PlanField.ownerMailingState ||
          PlanField.ownerMailingZip ||
          PlanField.practiceCatalogKey ||
          PlanField.practiceTargetAmount:
        _also(answer);
    }
  }

  static final _oneYear = RegExp(r'^([0-9]{4})$');
  static final _span = RegExp(
    r'^([0-9]{4})\s*(?:-|–|—|\bto\b|\bthrough\b|\bthru\b)\s*([0-9]{4})$',
    caseSensitive: false,
  );
  static final _pair = RegExp(
    r'^([0-9]{4})\s*(?:,|&|/|\band\b)\s*([0-9]{4})$',
    caseSensitive: false,
  );

  /// One year is a plan for that year: leaving its end year empty would say
  /// "Ongoing", which the form doesn't. Two years joined by "and" are a
  /// first and a last only when they are next to each other.
  void _years(_Filled answer) {
    final text = answer.text;
    final one = _oneYear.firstMatch(text);
    final span = _span.firstMatch(text);
    final pair = _pair.firstMatch(text);
    final start = (one ?? span ?? pair)?[1];
    final end = one?[1] ?? span?[2] ?? pair?[2];
    if (start == null ||
        end == null ||
        pair != null && int.parse(end) != int.parse(start) + 1) {
      _add(answer, PlanField.planStartYear, why: ReadDoubts.notYears);
      return;
    }
    final problem =
        planStartYearError(start, today: today) ??
        planEndYearError(end, startYear: readYear(start));
    if (problem != null) {
      _add(answer, PlanField.planStartYear, why: problem);
      return;
    }
    _add(answer, PlanField.planStartYear, value: start);
    _add(answer, PlanField.planEndYear, value: end);
  }

  /// A list's names, as the plan writes them.
  static List<String> _names(String text, Pattern between) =>
      cleanEntries(text.split(between).map(collapseSpaces));

  /// Each species of a list, as written. One already read isn't repeated.
  void _species(_Filled answer) {
    for (final name in _names(answer.text, RegExp('[,;\n]'))) {
      if (saysNothing(name)) {
        _add(
          answer,
          PlanField.planTargetSpecies,
          why: ReadDoubts.saysNothing,
          asWritten: name,
        );
        continue;
      }
      final before = [
        for (final value in values)
          if (value.target == PlanField.planTargetSpecies) ?value.value,
      ];
      if (before.any((v) => v.toLowerCase() == name.toLowerCase())) continue;
      final problem = targetSpeciesError([...before, name].join(','));
      _add(
        answer,
        PlanField.planTargetSpecies,
        value: problem == null ? name : null,
        why: problem,
        asWritten: name,
      );
    }
  }

  /// Each additional county by name; not the county itself, or one twice.
  void _additionalCounties(_Filled answer) {
    const target = PlanField.propertyAdditionalCounties;
    final names = _names(
      answer.text,
      RegExp(r'[,;&/\n]|\band\b', caseSensitive: false),
    );
    for (final name in names) {
      final county = lists.county(name);
      if (county == null) {
        _add(answer, target, why: ReadDoubts.notOneCounty, asWritten: name);
      } else if (!values.any(
        (v) =>
            v.value == county.fips &&
            (v.target == target || v.target == PlanField.propertyCounty),
      )) {
        _add(
          answer,
          target,
          value: county.fips,
          shown: county.name,
          asWritten: name,
        );
      }
    }
  }

  static final _cityStateZipPattern = RegExp(
    r'^([^0-9,]+?)[,\s]\s*([A-Za-z]{2}|Texas)\.?[,\s]\s*([0-9]{5}(?:-[0-9]{4})?)$',
    caseSensitive: false,
  );

  void _cityStateZip(_Filled answer) {
    final match = _cityStateZipPattern.firstMatch(answer.text);
    final city = match?[1]?.trim() ?? '';
    final written = match?[2]?.toUpperCase();
    final state = written == 'TEXAS' ? 'TX' : written;
    if (match == null ||
        city.isEmpty ||
        cityError(city) != null ||
        stateError(state!) != null) {
      _add(answer, PlanField.ownerMailingCity, why: ReadDoubts.notCityStateZip);
      return;
    }
    _add(answer, PlanField.ownerMailingCity, value: collapseSpaces(city));
    _add(answer, PlanField.ownerMailingState, value: state);
    _add(answer, PlanField.ownerMailingZip, value: match[3]);
  }

  /// The three high fence boxes together: one tick is the answer.
  void _highFence() {
    final boxes = [
      for (final answer in filled)
        if (_fills(answer.field, PlanField.propertyHighFence)) answer,
    ];
    final ticks = [
      for (final box in boxes)
        if (isTick(box.text)) box,
    ];
    if (ticks.length > 1) {
      _add(
        ticks.first,
        PlanField.propertyHighFence,
        why: ReadDoubts.twoBoxes,
        asWritten: joinWithAnd([for (final box in ticks) box.field.label]),
      );
      return;
    }
    for (final box in boxes) {
      final option = box.field.target!.option!;
      isTick(box.text)
          ? _add(
              box,
              PlanField.propertyHighFence,
              value: option,
              shown: HighFence.values.asNameMap()[option]?.label,
            )
          : _add(box, PlanField.propertyHighFence, why: ReadDoubts.notATick);
    }
  }

  /// Part V: whether each activity's box is ticked. An activity whose box
  /// wasn't read is missing: nothing is known of it.
  Map<Activity, bool> _tickedActivities() => {
    for (final field in form.fields)
      if (_fills(field, PlanField.planActivities))
        if (placed.texts[field.number] case final text?)
          Activity.fromName(field.target!.option!): isTick(text),
  };

  // -------------------------------------------------------------------------
  // Part VIII.

  List<ReadPractice> _practices(Map<Activity, bool> ticked) {
    final proposed = <_Proposed>[];
    final general = <_Filled>[];
    for (final item in form.items) {
      final answers = [
        for (final answer in filled)
          if (answer.field.item == item) answer,
      ];
      if (item.catalogKeys.isEmpty) {
        general.addAll(answers);
      } else if (answers.isNotEmpty) {
        proposed.addAll(_item(item, answers, ticked));
      }
    }
    final joined = <List<_Proposed>>[];
    for (final one in proposed) {
      final same = joined.where(
        (group) =>
            group.first.item.activity == one.item.activity &&
            _sameKeys(group.first.choices, one.choices),
      );
      same.isEmpty ? joined.add([one]) : same.first.add(one);
    }
    // A row of methods is for every practice it names; "Additional
    // Information" for a whole activity is no one practice's.
    final shown = <int>{};
    final practices = [
      for (final group in joined)
        _practice(group, [
          for (final answer in general)
            if (answer.field.target?.catalogKeys.any(
                  group.first.choices.contains,
                ) ??
                false)
              answer,
        ], shown),
    ];
    for (final answer in general) {
      if (!shown.contains(answer.field.number) && !_saidBesideIt(answer)) {
        _also(answer);
      }
    }
    return practices;
  }

  static bool _sameKeys(List<String> a, List<String> b) =>
      a.length == b.length && a.every(b.contains);

  ReadPractice _practice(
    List<_Proposed> group,
    List<_Filled> general,
    Set<int> shown,
  ) {
    shown.addAll([for (final answer in general) answer.field.number]);
    final whys = [for (final one in group) one.why];
    return ReadPractice(
      activity: group.first.item.activity,
      items: [for (final one in group) one.item],
      choices: group.first.choices,
      amount: [for (final one in group) ?one.amount].firstOrNull,
      words: [
        for (final answer in [
          for (final one in group) ...one.words,
          ...general,
        ])
          if (!_saidBesideIt(answer)) _words(answer),
      ],
      // One item that is sure, or only needs a pick, is enough.
      why: whys.contains(null)
          ? null
          : whys.contains(ReadDoubts.pickPractice)
          ? ReadDoubts.pickPractice
          : whys.first,
    );
  }

  /// The practices [item] gives: none, one (perhaps with a choice), or each
  /// one that something under it names.
  List<_Proposed> _item(
    PlanFormItem item,
    List<_Filled> answers,
    Map<Activity, bool> ticked,
  ) {
    final box = [
      for (final answer in answers)
        if (_fills(answer.field, PlanField.practiceCatalogKey)) answer,
    ].firstOrNull;
    final under = [
      for (final answer in answers)
        if (answer != box) answer,
    ];
    if (box == null && under.every((answer) => mayNotAnswer(answer.text))) {
      under.forEach(_also);
      return const [];
    }
    final named = _named(item, under);
    final all = named.isEmpty
        ? [item.catalogKeys]
        : [
            for (final k in named) [k],
          ];
    // "None planned" beside a practice that something else names is still
    // shown.
    for (final answer in under) {
      if (!all.any((choices) => _isFor(answer, choices))) _also(answer);
    }
    String? why;
    if (box != null && !isTick(box.text)) {
      why = '${ReadDoubts.notATick} It says "${box.text}".';
    } else if (box == null) {
      why = ReadDoubts.boxEmpty;
    } else if (ticked[item.activity] == false) {
      why = ReadDoubts.activityNotTicked;
    } else {
      why = _doubt(box);
    }
    return [
      for (final choices in all)
        (
          item: item,
          choices: choices,
          why:
              why ??
              (choices.length > 1
                  ? ReadDoubts.pickPractice
                  : named.isEmpty && _isNamed(item)
                  ? ReadDoubts.notNamed
                  : null),
          amount: _amount(item, under, choices, several: all.length > 1),
          words: [
            for (final answer in under)
              if (!_fills(answer.field, PlanField.practiceTargetAmount) &&
                  _isFor(answer, choices))
                answer,
          ],
        ),
    ];
  }

  /// Whether [answer] says something about any of [choices].
  static bool _isFor(_Filled answer, List<String> choices) {
    final keys = answer.field.target?.catalogKeys ?? const [];
    return keys.isEmpty || keys.any(choices.contains);
  }

  /// Whether answers under [item] say which practice it is.
  bool _isNamed(PlanFormItem item) => form.fields.any(
    (field) =>
        field.item == item && (field.target?.catalogKeys.isNotEmpty ?? false),
  );

  /// Which of [item]'s practices the answers [under] it name. Empty when
  /// none does.
  List<String> _named(PlanFormItem item, List<_Filled> under) {
    final keys = {
      for (final answer in under)
        if (answer.field.kind == PlanFormFieldKind.box
            ? isTick(answer.text)
            : !mayNotAnswer(answer.text))
          ...?answer.field.target?.catalogKeys,
    };
    return [
      for (final key in item.catalogKeys)
        if (keys.contains(key)) key,
    ];
  }

  /// The amount for a practice of [item], from its blanks that hold one.
  /// Several add up only when every one of them reads as a number.
  ReadAmount? _amount(
    PlanFormItem item,
    List<_Filled> under,
    List<String> choices, {
    required bool several,
  }) {
    final written = [
      for (final answer in under)
        if (_fills(answer.field, PlanField.practiceTargetAmount) &&
            _isFor(answer, choices))
          answer,
    ];
    if (written.isEmpty) return null;
    final unit = written.first.field.target!.unit!;
    ReadAmount amount({double? value, String? why}) => ReadAmount(
      unit: unit,
      written: [for (final answer in written) _words(answer)],
      value: value,
      why: why,
    );
    if (several && written.any((a) => a.field.target!.catalogKeys.isEmpty)) {
      return amount(why: ReadDoubts.twoPractices);
    }
    if (written.any(_isWrapped)) return amount(why: ReadDoubts.severalLines);
    final numbers = [for (final a in written) numberOnly(a.text, unit)];
    if (numbers.contains(null)) {
      return amount(
        why: written.length == 1
            ? ReadDoubts.notANumber
            : ReadDoubts.oneIsNotANumber,
      );
    }
    for (final number in numbers) {
      final problem = targetAmountError(number!);
      if (problem != null) return amount(why: problem);
    }
    var sum = 0.0;
    for (final number in numbers) {
      sum += double.parse(number!);
    }
    // Two decimal places is the most each can have.
    final value = double.parse(sum.toStringAsFixed(2));
    final problem = targetAmountError(value.toString());
    if (problem != null) return amount(why: problem);
    final missing = form.fields.any(
      (field) =>
          field.item == item &&
          _fills(field, PlanField.practiceTargetAmount) &&
          !placed.texts.containsKey(field.number),
    );
    final noUnit = written.any((a) => !a.field.target!.unitOnForm);
    return amount(
      value: value,
      why:
          [for (final answer in written) ?_doubt(answer)].firstOrNull ??
          (missing ? ReadDoubts.oneNotRead : null) ??
          (noUnit ? ReadDoubts.unitNotSaid : null),
    );
  }
}
