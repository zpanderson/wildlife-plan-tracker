// S10-3: the form file, the questions file and the practice catalog
// together: where each line of the form gets its answer
// (docs/design/log-details.md 5 and 9). This is the lasting form of the
// check of section 5's table.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

import '../../support/report_fixtures.dart';

/// The rules over what entries say.
const _detailRules = {
  FillRuleName.detailChecked,
  FillRuleName.detailText,
  FillRuleName.detailChoice,
  FillRuleName.detailSum,
  FillRuleName.detailEach,
  FillRuleName.amountWhere,
};

/// The lines nothing about the year's work could fill (log-details.md 5's
/// "Review" and "Not ours").
const _noPractice = {
  'pwd888.part3.member',
  'pwd888.part3.association_name',
  'pwd888.certification.date',
};

/// The options that fill no line, so that a true answer exists for work the
/// form has no box for (QA Sprint 10, observation 1): a trough or guzzler is
/// on the form as the year's setup, by kind and number.
const _fillsNoLine = {'water_work.work waterer'};

void main() {
  final form = pwd888;
  final questions = bundledWorkDetails;
  final catalogKeys = {
    for (final practice in parseCatalog(
      File('assets/catalog/practices.json').readAsStringSync(),
    ).practices)
      practice.key,
  };
  final itemOf = {
    for (final item in form.allItems)
      for (final field in form.allFields)
        if (field.fullKey.startsWith('${form.form}.${item.key}.'))
          field.fullKey: item,
  };
  final jobFields = [
    for (final field in form.allFields)
      if (_detailRules.contains(field.fill?.known)) field,
  ];

  /// The practices [question] is asked of.
  Set<String> askedOf(DetailQuestion question) => {
    for (final set in questions.sets)
      if (set.key == question.setKey) ...set.catalogKeys,
  };

  /// The detail keys a rule reads, its condition's among them.
  List<String> readBy(FillRule rule) => [...rule.details, ?rule.when?.detail];

  test('S10-3: 205 fields are filled from what entries say, and none of them '
      'copies from last year (F6, Q293)', () {
    expect(jobFields, hasLength(205));
    expect([
      for (final field in jobFields)
        if (field.carry) field.fullKey,
    ], isEmpty);
  });

  test('S10-3: every rule\'s questions and options exist, are of a kind the '
      'rule reads, and are asked of a practice whose work it reads', () {
    for (final field in jobFields) {
      final rule = field.fill!;
      final scope = rule.catalogKeys.isEmpty
          ? itemOf[field.fullKey]!.catalogKeys
          : rule.catalogKeys;
      expect(scope, isNotEmpty, reason: field.fullKey);
      expect(catalogKeys, containsAll(scope), reason: field.fullKey);
      expect(readBy(rule), isNotEmpty, reason: field.fullKey);
      final read = [for (final key in readBy(rule)) questions.questionFor(key)];
      expect(read, isNot(contains(null)), reason: field.fullKey);
      for (final question in read.nonNulls) {
        expect(
          askedOf(question).intersection(scope.toSet()),
          isNotEmpty,
          reason: '${field.fullKey} reads ${question.detailKey}',
        );
      }
      // Each option is one of a question the rule reads it from.
      final offered = {
        for (final question in read.nonNulls)
          for (final option in question.options) option.key,
      };
      expect(
        offered,
        containsAll([...rule.options, ...?rule.when?.options]),
        reason: field.fullKey,
      );
      final kinds = {for (final question in read.nonNulls) question.kind};
      switch (rule.known!) {
        case FillRuleName.detailChecked:
          expect(field.kind, FormFieldKind.check, reason: field.fullKey);
        case FillRuleName.detailChoice:
          expect(kinds, {DetailKind.yesNo}, reason: field.fullKey);
          expect(field.kind, FormFieldKind.choice, reason: field.fullKey);
          expect(
            {for (final option in field.options) option.key},
            {for (final option in yesNoOptions) option.key},
          );
        case FillRuleName.detailSum:
          expect(kinds, {DetailKind.number}, reason: field.fullKey);
        case FillRuleName.amountWhere:
          expect(
            PracticeUnit.values.asNameMap().keys,
            contains(rule.unit),
            reason: field.fullKey,
          );
        default:
          expect(field.kind, FormFieldKind.text, reason: field.fullKey);
      }
    }
  });

  test('S10-3: every question fills a line or places the work, and so does '
      'every option', () {
    final used = <String>{};
    for (final field in jobFields) {
      final rule = field.fill!;
      used.addAll(readBy(rule));
      for (final (detail, options) in [
        for (final detail in rule.details) (detail, rule.options),
        if (rule.when case final only?) (only.detail, only.options),
      ]) {
        used.addAll([for (final option in options) '$detail $option']);
      }
    }
    for (final item in form.allItems) {
      if (item.placeBy case final place?) {
        used.addAll([place.detail, '${place.detail} ${place.option}']);
      }
    }
    final asked = [for (final set in questions.sets) ...set.questions];
    expect([
      for (final question in asked) ...[
        if (!used.contains(question.detailKey)) question.detailKey,
        if (question.kind != DetailKind.yesNo)
          for (final option in question.options)
            if (!used.contains('${question.detailKey} ${option.key}') &&
                !_fillsNoLine.contains('${question.detailKey} ${option.key}'))
              '${question.detailKey} ${option.key}',
      ],
    ], isEmpty);
  });

  test('S10-3: every line of the form has a source: a rule, or an item with a '
      'practice whose setup it asks about, or it is about no work', () {
    expect([
      for (final field in form.allFields)
        if (field.fill == null &&
            itemOf[field.fullKey]!.catalogKeys.isEmpty &&
            !_noPractice.contains(field.fullKey))
          field.fullKey,
    ], isEmpty);
    // The 281 lines with no rule before this story, less the 205, less the
    // seven the map fills since S13-2 and the boxes' species (S17-8).
    expect(form.allFields.where((field) => field.fill == null), hasLength(68));
  });

  test('S10-3 (S10-10): an item that shares its practices with other items is '
      'placed by an answer of theirs, each by its own option', () {
    bool isShared(String key) =>
        form.allItems.where((i) => i.catalogKeys.contains(key)).length > 1;
    final places = <String>{};
    for (final item in form.allItems) {
      final shared = item.catalogKeys.any(isShared);
      expect(item.placeBy != null, shared, reason: item.key);
      final place = item.placeBy;
      if (place == null) continue;
      final question = questions.questionFor(place.detail)!;
      expect(
        [for (final option in question.options) option.key],
        contains(place.option),
        reason: item.key,
      );
      // S17-4: nest box checks fit this item only, so they need no answer.
      expect(
        askedOf(question),
        containsAll([
          for (final key in item.catalogKeys)
            if (isShared(key)) key,
        ]),
        reason: item.key,
      );
      expect(places.add('${place.detail} ${place.option}'), isTrue);
    }
    expect(places, hasLength(14));
  });
}
