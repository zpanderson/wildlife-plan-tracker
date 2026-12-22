// S10-1 (D84; log details design 6.1, 6.10): the shape of a detail's key
// and value, and the one written form of each kind of answer.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/detail_values.dart';

void main() {
  test('S10-1: a detail key is two lowercase words joined with a dot', () {
    for (final key in ['food_plot.crops', 'brush.other_method', 'a.b2']) {
      expect(isDetailKey(key), isTrue, reason: key);
    }
    for (final key in [
      '',
      ' ',
      'crops',
      'food_plot.',
      '.crops',
      'food_plot.crops.more',
      'Food.crops',
      'food plot.crops',
      '2food.crops',
      'food_plot.crops\n',
    ]) {
      expect(isDetailKey(key), isFalse, reason: '"$key"');
    }
  });

  test('S10-1: each kind has one written form, and blank is not answered', () {
    for (final (kind, given, written) in [
      (DetailValueKind.text, '  Milo, cowpeas \n', 'Milo, cowpeas'),
      (DetailValueKind.number, ' 2.50 ', '2.5'),
      (DetailValueKind.number, '2.0', '2'),
      (DetailValueKind.number, '000', '0'),
      (DetailValueKind.number, '100', '100'),
      (DetailValueKind.number, '0.0000001', '0.0000001'),
      (DetailValueKind.yesNo, 'yes', 'yes'),
      (DetailValueKind.choice, 'strips', 'strips'),
      (DetailValueKind.choices, '["b","a","b"]', '["a","b"]'),
      (DetailValueKind.choices, '[ "a" ]', '["a"]'),
      (DetailValueKind.choices, '[]', null),
    ]) {
      expect(cleanDetailValue(kind, given), written, reason: given);
      expect(detailValueProblem(kind, written), isNull, reason: given);
    }
    for (final kind in DetailValueKind.values) {
      for (final blank in [null, '', '  ', '\n']) {
        expect(cleanDetailValue(kind, blank), isNull);
      }
      expect(detailValueProblem(kind, null), isNull);
    }
  });

  test('S10-1 (design 6.10): a value not of its kind\'s shape is refused, and '
      'the limits themselves are taken', () {
    void refused(DetailValueKind kind, String value) => expect(
      detailValueProblem(kind, cleanDetailValue(kind, value)),
      isNotNull,
      reason: '${kind.name} $value',
    );
    void taken(DetailValueKind kind, String value) => expect(
      detailValueProblem(kind, cleanDetailValue(kind, value)),
      isNull,
      reason: '${kind.name} $value',
    );

    // Characters as a person counts them: each of these is one.
    taken(DetailValueKind.text, '👨‍👩‍👧' * 200);
    refused(DetailValueKind.text, 'x' * 201);

    taken(DetailValueKind.number, '0');
    taken(DetailValueKind.number, '1000000000');
    taken(DetailValueKind.number, '1000000000.00');
    for (final value in [
      '-1',
      '+1',
      '1,000',
      '1e3',
      '.5',
      '5.',
      'two',
      '2 acres',
      'NaN',
      '1000000001',
      '1000000000.0000000000001',
      '9' * 400,
    ]) {
      refused(DetailValueKind.number, value);
    }

    for (final value in ['Yes', 'true', '1', 'unknown']) {
      refused(DetailValueKind.yesNo, value);
    }
    for (final value in ['["strips"]', 'Strips', 'a b', 'a,b']) {
      refused(DetailValueKind.choice, value);
    }
    for (final value in [
      'strips',
      '{"a":1}',
      '[1]',
      '["a",null]',
      '["a b"]',
      '[""]',
      '["a"',
    ]) {
      refused(DetailValueKind.choices, value);
    }
  });

  test('S10-1 (D16): an option the answer already had is kept whatever it '
      'is; a new one must be an option key', () {
    expect(
      detailValueProblem(
        DetailValueKind.choices,
        '["New Tool","dozer"]',
        opened: '["New Tool"]',
      ),
      isNull,
    );
    expect(
      detailValueProblem(
        DetailValueKind.choices,
        '["New Tool","dozer"]',
        opened: '["dozer"]',
      ),
      isNotNull,
    );
  });

  test('S10-1 (D16): a changed list is the stored one with the changed '
      'options added or removed', () {
    for (final (stored, opened, now, next) in [
      // Nothing stored yet.
      (null, null, '["b","a"]', '["a","b"]'),
      // Another phone added z, and this form added b and removed a.
      ('["a","z"]', '["a"]', '["b"]', '["b","z"]'),
      // An option this build doesn't know stays.
      ('["a","New Tool"]', '["a","New Tool"]', '["New Tool"]', '["New Tool"]'),
      // Cleared: everything the form opened with goes.
      ('["a","b"]', '["a","b"]', null, null),
      ('["a","z"]', '["a"]', null, '["z"]'),
      // Cleared meanwhile: only what the form added.
      (null, '["a"]', '["a","b"]', '["b"]'),
      // A value that isn't a list gives way to what was picked.
      ('{"a":1}', '{"a":1}', '["b"]', '["b"]'),
    ]) {
      expect(
        mergeDetailChoices(stored: stored, opened: opened, now: now),
        next,
        reason: '$stored, $opened -> $now',
      );
    }
  });
}
