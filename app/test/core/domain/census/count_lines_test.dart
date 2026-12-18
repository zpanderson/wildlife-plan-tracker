// S07-3 AC10 and AC11: counts are lines that add up (D58; design 6.4).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';

CountLine _line(
  String id,
  int count, {
  String species = 'white_tailed_deer',
  String cls = 'adultFemale',
  int minute = 0,
  bool deleted = false,
}) => CountLine(
  id: id,
  speciesKey: species,
  classKey: cls,
  count: count,
  createdAt: DateTime.utc(2026, 8, 12, 3, minute),
  deleted: deleted,
);

void main() {
  group('S07-3 AC10: a count is the sum of its live lines', () {
    test('S07-3 AC10: the lines of a species and class add up; deleted lines '
        'add nothing', () {
      final totals = countTotals([
        _line('a', 1),
        _line('b', 1),
        _line('c', 12),
        _line('d', 5, deleted: true),
        _line('e', 3, cls: 'adultMale'),
        _line('f', 2, species: 'feral_hog', cls: 'unidentified'),
        _line('g', 9, species: 'coyote', cls: 'unidentified', deleted: true),
      ]);
      expect(totals.count('white_tailed_deer', 'adultFemale'), 14);
      expect(totals.count('white_tailed_deer', 'adultMale'), 3);
      expect(totals.count('white_tailed_deer', 'young'), 0);
      expect(totals.speciesTotal('white_tailed_deer'), 17);
      expect(totals.speciesTotal('feral_hog'), 2);
      expect(totals.speciesKeys, ['white_tailed_deer', 'feral_hog']);
      expect(totals.total, 19);
      expect(totals.count('coyote', 'unidentified'), 0);
    });

    test('S07-3 AC10: no lines, nothing counted', () {
      final totals = countTotals(const []);
      expect(totals.total, 0);
      expect(totals.speciesKeys, isEmpty);
      expect(SurveyTotals.empty.total, 0);
    });
  });

  group('S07-3 AC11: the writes that set a species and class to a number', () {
    // Lines 5 and 3, the 3 newest.
    final lines = [_line('five', 5, minute: 1), _line('three', 3, minute: 2)];

    test('S07-3 AC11: set to 10 adds a line of 2', () {
      expect(countLineWrites(lines, 10), [const AddCountLine(2)]);
    });

    test('S07-3 AC11: set to 6 lowers the 3 to 1', () {
      expect(countLineWrites(lines, 6), [const LowerCountLine('three', 1)]);
    });

    test('S07-3 AC11: set to 2 deletes the 3 and lowers the 5 to 2', () {
      expect(countLineWrites(lines, 2), [
        const DeleteCountLine('three'),
        const LowerCountLine('five', 2),
      ]);
    });

    test('S07-3 AC11: set to 0 deletes both', () {
      expect(countLineWrites(lines, 0), [
        const DeleteCountLine('three'),
        const DeleteCountLine('five'),
      ]);
    });

    test('S07-3 AC11: no change, no write', () {
      expect(countLineWrites(lines, 8), isEmpty);
      expect(countLineWrites(const [], 0), isEmpty);
    });

    test('S07-3 AC11: newest first by created_at, then by id; deleted lines '
        'and lines of 0 are left alone', () {
      final tied = [
        _line('a', 2, minute: 5),
        _line('b', 2, minute: 5),
        _line('old', 4, minute: 1),
        _line('gone', 7, minute: 9, deleted: true),
        _line('zero', 0, minute: 9),
      ];
      expect(countLineWrites(tied, 5), [
        const DeleteCountLine('b'),
        const LowerCountLine('a', 1),
      ]);
      // A line with no created time sorts as the oldest.
      final unknown = [
        const CountLine(
          id: 'x',
          speciesKey: 'coyote',
          classKey: 'unidentified',
          count: 3,
        ),
        _line('y', 3, species: 'coyote', cls: 'unidentified'),
      ];
      expect(countLineWrites(unknown, 4), [const LowerCountLine('y', 1)]);
    });

    test('S07-3 AC11: from no lines, a rise adds one line', () {
      expect(countLineWrites(const [], 7), [const AddCountLine(7)]);
      expect(() => countLineWrites(lines, -1), throwsArgumentError);
    });
  });
}
