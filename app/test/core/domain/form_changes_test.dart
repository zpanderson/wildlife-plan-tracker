// S04-19 AC1: "changed" is a form's raw inputs now against its snapshot
// when it opened (D31).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

/// A small form's inputs: two texts, a selection, a switch, chosen ids and
/// photo rows.
List<Object?> inputs({
  String name = 'Brush work',
  String notes = '',
  Activity activity = Activity.habitatControl,
  PracticeUnit? unit,
  bool range = false,
  Set<String> places = const {},
  List<(String, String?)> photos = const [],
}) => [name, notes, activity, unit, range, places, photos];

void main() {
  group('S04-19 AC1: changed means different from the snapshot', () {
    final opened = inputs(places: {'f1'}, photos: [('p1', 'Gate')]);

    test('S04-19 AC1: the same inputs are no change', () {
      expect(
        inputsChanged(opened, inputs(places: {'f1'}, photos: [('p1', 'Gate')])),
        isFalse,
      );
    });

    test('S04-19 AC1: typing a letter is a change, and deleting it again '
        'is none', () {
      var notes = '';
      notes += 'H';
      expect(
        inputsChanged(
          opened,
          inputs(notes: notes, places: {'f1'}, photos: [('p1', 'Gate')]),
        ),
        isTrue,
      );
      notes = notes.substring(0, notes.length - 1);
      expect(
        inputsChanged(
          opened,
          inputs(notes: notes, places: {'f1'}, photos: [('p1', 'Gate')]),
        ),
        isFalse,
      );
    });

    test('S04-19 AC1: choosing another value is a change, and choosing the '
        'first one again is none', () {
      final base = inputs(unit: PracticeUnit.acres);
      expect(inputsChanged(base, inputs(unit: PracticeUnit.each)), isTrue);
      expect(inputsChanged(base, inputs(unit: PracticeUnit.acres)), isFalse);
      expect(inputsChanged(base, inputs()), isTrue, reason: 'unit cleared');
      expect(
        inputsChanged(inputs(), inputs(activity: Activity.census)),
        isTrue,
      );
      expect(inputsChanged(inputs(), inputs(range: true)), isTrue);
      expect(inputsChanged(inputs(range: true), inputs()), isTrue);
    });

    test('S04-19 AC1: text is compared as typed, not trimmed', () {
      expect(inputsChanged(inputs(), inputs(name: 'Brush work ')), isTrue);
      expect(inputsChanged(inputs(), inputs(name: ' Brush work')), isTrue);
      expect(inputsChanged(inputs(), inputs(name: 'brush work')), isTrue);
      expect(inputsChanged(inputs(notes: ''), inputs(notes: ' ')), isTrue);
    });

    test('S04-19 AC1: chosen ids compare by content, in any order; a list '
        'of rows compares in order', () {
      expect(
        inputsChanged(inputs(places: {'a', 'b'}), inputs(places: {'b', 'a'})),
        isFalse,
      );
      expect(
        inputsChanged(inputs(places: {'a', 'b'}), inputs(places: {'a'})),
        isTrue,
      );
      expect(
        inputsChanged(inputs(places: {'a'}), inputs(places: {'a', 'b'})),
        isTrue,
      );
      final two = [('p1', 'Gate'), ('p2', null)];
      expect(
        inputsChanged(inputs(photos: two), inputs(photos: [...two])),
        isFalse,
      );
      expect(
        inputsChanged(
          inputs(photos: two),
          inputs(photos: two.reversed.toList()),
        ),
        isTrue,
        reason: 'reordered',
      );
      expect(
        inputsChanged(inputs(photos: two), inputs(photos: [two.first])),
        isTrue,
        reason: 'one removed',
      );
      expect(
        inputsChanged(
          inputs(photos: two),
          inputs(photos: [('p1', 'Gate post'), ('p2', null)]),
        ),
        isTrue,
        reason: 'a caption edited',
      );
    });

    test('S04-19 AC1: maps compare by content; a list never equals a set or '
        'a map', () {
      expect(inputsChanged({'a': 1, 'b': 2}, {'b': 2, 'a': 1}), isFalse);
      expect(inputsChanged({'a': 1}, {'a': 2}), isTrue);
      expect(inputsChanged({'a': 1}, {'b': 1}), isTrue);
      expect(inputsChanged(<Object?>[], <Object?>{}), isTrue);
      expect(inputsChanged(<Object?>[], <Object?, Object?>{}), isTrue);
      expect(inputsChanged(<Object?>['a'], 'a'), isTrue);
      expect(inputsChanged(null, null), isFalse);
      expect(inputsChanged(('a', 1), ('a', 1)), isFalse);
      expect(inputsChanged(('a', 1), ('a', 2)), isTrue);
    });
  });

  test('S04-19 AC2: the texts of "Discard changes?"', () {
    expect(DiscardTexts.title, 'Discard changes?');
    expect(DiscardTexts.text, "What you changed here won't be saved.");
    expect(DiscardTexts.keepEditing, 'Keep editing');
    expect(DiscardTexts.discard, 'Discard');
  });
}
