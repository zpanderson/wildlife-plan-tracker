// S07-9: the tally's pure rules (core/domain/census/tally.dart): the
// banner's line (AC11), the top line (AC7), the undo bar (AC4; S07-26 AC1,
// the number after a chip's tap), "Set the
// count"'s rule (AC5, AC6), the buttons' classes (AC3, Q255), and the
// ledger that shows a tap before its line is read back (AC3, AC4; design
// risk 2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_lines.dart';
import 'package:wildlife_plan_tracker/core/domain/census/tally.dart';

const _deer = 'white_tailed_deer';
const _doe = 'adultFemale';
const _buck = 'adultMale';

CountLine _line(String id, {String classKey = _doe, bool deleted = false}) =>
    CountLine(
      id: id,
      speciesKey: _deer,
      classKey: classKey,
      count: 1,
      deleted: deleted,
    );

void main() {
  group('S07-9 AC11: the banner\'s line', () {
    final today = DateTime.utc(2026, 8, 12);

    test('S07-9 AC11: "Count in progress · North Loop · started 9:42 PM"', () {
      expect(
        countBannerText(
          routeName: 'North Loop',
          date: today,
          today: today,
          startMinute: 21 * 60 + 42,
        ),
        'Count in progress · North Loop · started 9:42 PM',
      );
    });

    test('S07-9 AC11: with no route, the route is left out', () {
      expect(
        countBannerText(date: today, today: today, startMinute: 21 * 60 + 42),
        'Count in progress · started 9:42 PM',
      );
      expect(
        countBannerText(
          routeName: '  ',
          date: today,
          today: today,
          startMinute: 21 * 60 + 42,
        ),
        'Count in progress · started 9:42 PM',
      );
    });

    test('S07-9 AC11: on another property, its name first', () {
      expect(
        countBannerText(
          propertyName: 'Home Ranch',
          routeName: 'North Loop',
          date: today,
          today: today,
          startMinute: 21 * 60 + 42,
        ),
        'Count in progress · Home Ranch · North Loop · started 9:42 PM',
      );
    });

    test('S07-9 AC11: started on an earlier day than today, "started Aug 12, '
        '9:42 PM" (a count past midnight, O78)', () {
      expect(
        countBannerText(
          routeName: 'North Loop',
          date: today,
          today: DateTime.utc(2026, 8, 13),
          startMinute: 21 * 60 + 42,
        ),
        'Count in progress · North Loop · started Aug 12, 9:42 PM',
      );
    });

    test('S07-9 AC11: a count with no start time says no "started"', () {
      expect(
        countBannerText(routeName: 'North Loop', date: today, today: today),
        'Count in progress · North Loop',
      );
    });
  });

  group('S07-9 AC7: the top line', () {
    test('S07-9 AC7: "North Loop · 1 h 12 min · 47 white-tailed deer"', () {
      expect(
        tallyTopLine(
          routeName: 'North Loop',
          elapsedMinutes: 72,
          counted: '47 white-tailed deer',
        ),
        'North Loop · 1 h 12 min · 47 white-tailed deer',
      );
    });

    test('S07-9 AC7: with no route, "1 h 12 min · 47 white-tailed deer"; '
        'with no start time, the time is left out; a time below 0 reads 0', () {
      expect(
        tallyTopLine(elapsedMinutes: 72, counted: '47 white-tailed deer'),
        '1 h 12 min · 47 white-tailed deer',
      );
      expect(
        tallyTopLine(routeName: 'North Loop', counted: '0 white-tailed deer'),
        'North Loop · 0 white-tailed deer',
      );
      expect(
        tallyTopLine(elapsedMinutes: -5, counted: '1 white-tailed deer'),
        '0 min · 1 white-tailed deer',
      );
    });
  });

  test('S07-9 AC4: the undo bar names the class and the count after the '
      'tap: "Doe · 12"', () {
    expect(undoBarText('Doe', 12), 'Doe · 12');
    expect(undoBarText('Feral hog', 3), 'Feral hog · 3');
  });

  test("S07-26 AC1: a chip's tap names the chip's number after the tap, the "
      "species' total (\"Feral hog · 6\"); a button's tap its class's count "
      '("Doe · 12")', () {
    // 3 boars and 2 unidentified feral hogs (the chip "Feral hog 5"), and
    // 11 does, each with the tap counted by the ledger.
    CountLine hog(String id, String classKey) => CountLine(
      id: id,
      speciesKey: 'feral_hog',
      classKey: classKey,
      count: 1,
    );
    final lines = [
      for (var i = 0; i < 3; i++) hog('boar$i', _buck),
      for (var i = 0; i < 2; i++) hog('hog$i', tallyChipClass),
      for (var i = 0; i < 11; i++) _line('doe$i'),
    ];
    final ledger = TallyLedger();
    ledger.tap('feral_hog', tallyChipClass, 'tap-hog');
    final shown = ledger.shown(lines);
    final hogs = undoBarCount(shown, 'feral_hog', tallyChipClass, chip: true);
    expect(hogs, 6);
    expect(undoBarText('Feral hog', hogs), 'Feral hog · 6');
    // Not the class's count (3), which a button's tap of the same pair
    // would name.
    expect(undoBarCount(shown, 'feral_hog', tallyChipClass, chip: false), 3);

    ledger.tap(_deer, _doe, 'tap-doe');
    final doe = undoBarCount(ledger.shown(lines), _deer, _doe, chip: false);
    expect(undoBarText('Doe', doe), 'Doe · 12');
  });

  group('S07-9 AC5, AC6: "Set the count"', () {
    test('S07-9 AC5: a whole number from 0 to 9,999; empty is 0', () {
      expect(setCountError('0'), isNull);
      expect(setCountError('9,999'), isNull);
      expect(setCountError(''), isNull);
      expect(readSetCount(''), 0);
      expect(readSetCount('1,250'), 1250);
      for (final text in ['10000', '-1', '12.0', 'ten']) {
        expect(
          setCountError(text),
          'Enter a whole number from 0 to 9,999',
          reason: text,
        );
      }
      expect(readSetCount('12.0'), isNull);
    });

    test('S07-9 AC6 (Q255): a chip\'s total can\'t go below what its other '
        'classes hold: "Enter a whole number from 3 to 9,999"', () {
      expect(setCountError('3', min: 3), isNull);
      expect(
        setCountError('2', min: 3),
        'Enter a whole number from 3 to 9,999',
      );
      expect(setCountError('', min: 3), 'Enter a whole number from 3 to 9,999');
      expect(setCountError('9999', min: 3), isNull);
    });
  });

  test('S07-9 AC3 (Q255): the four buttons are adultMale, adultFemale, young '
      'and unidentified, in that order; a chip counts unidentified', () {
    expect(tallyButtonClasses, [
      'adultMale',
      'adultFemale',
      'young',
      'unidentified',
    ]);
    expect(tallyChipClass, 'unidentified');
  });

  group('S07-9 AC3, AC4: the ledger (design risk 2)', () {
    test('S07-9 AC3: a tap shows at once, before its write commits, and once '
        'its line is read back it counts once', () {
      final ledger = TallyLedger();
      final tap = ledger.tap(_deer, _doe, 'a');
      expect(ledger.shown(const []).count(_deer, _doe), 1);
      expect(ledger.settled, isFalse);
      ledger.committed(tap);
      // Committed, not yet read back.
      expect(ledger.shown(const []).count(_deer, _doe), 1);
      final lines = [_line('a')];
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 1);
      expect(ledger.settled, isTrue);
    });

    test("S07-9 AC3: the line read back before the write's answer: the tap "
        'never counts twice', () {
      final ledger = TallyLedger();
      final tap = ledger.tap(_deer, _doe, 'a');
      final lines = [_line('a')];
      // Shown with the lines, before they are observed.
      expect(ledger.shown(lines).count(_deer, _doe), 1);
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 1);
      ledger.committed(tap);
      expect(ledger.shown(lines).count(_deer, _doe), 1);
      expect(ledger.settled, isTrue);
    });

    test('S07-9 AC3: ten taps in quick succession show 10, and 10 once read '
        'back', () {
      final ledger = TallyLedger();
      final taps = [
        for (var i = 0; i < 10; i++) ledger.tap(_deer, _doe, 'l$i'),
      ];
      expect(ledger.shown(const []).count(_deer, _doe), 10);
      final some = [for (var i = 0; i < 4; i++) _line('l$i')];
      ledger.observe(some);
      expect(ledger.shown(some).count(_deer, _doe), 10);
      taps.forEach(ledger.committed);
      final lines = [for (var i = 0; i < 10; i++) _line('l$i')];
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 10);
      expect(ledger.settled, isTrue);
    });

    test('S07-9 AC3: a write that fails steps the number back', () {
      final ledger = TallyLedger();
      ledger.tap(_deer, _doe, 'a');
      final failed = ledger.tap(_deer, _doe, 'b');
      expect(ledger.shown(const []).count(_deer, _doe), 2);
      ledger.failed(failed);
      expect(ledger.shown(const []).count(_deer, _doe), 1);
    });

    test('S07-9 AC4: "Undo" of a committed tap shows it gone at once, until '
        "its line's delete is written and read back; a failed undo shows it "
        'again', () {
      final ledger = TallyLedger();
      final tap = ledger.tap(_deer, _doe, 'a');
      ledger.committed(tap);
      var lines = [_line('a'), _line('b', classKey: _buck)];
      ledger.observe(lines);
      expect(ledger.undo(tap), 'a');
      expect(ledger.shown(lines).count(_deer, _doe), 0);
      expect(ledger.shown(lines).count(_deer, _buck), 1);
      ledger.undoFailed('a');
      expect(ledger.shown(lines).count(_deer, _doe), 1);
      expect(ledger.undo(tap), 'a');
      ledger.undoDone('a');
      // Lines read before the delete, handed out after it.
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 0);
      lines = [_line('a', deleted: true), _line('b', classKey: _buck)];
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 0);
      expect(ledger.settled, isTrue);
    });

    test(
      'S07-9 AC4: "Undo" of a tap still being written shows it gone at '
      'once, read back or not; once committed, its line is to be removed',
      () {
        final ledger = TallyLedger();
        final tap = ledger.tap(_deer, _doe, 'a');
        expect(ledger.undo(tap), isNull);
        expect(tap.undone, isTrue);
        expect(ledger.shown(const []).count(_deer, _doe), 0);
        final lines = [_line('a')];
        ledger.observe(lines);
        expect(ledger.shown(lines).count(_deer, _doe), 0);
        ledger.committed(tap);
        expect(tap.committed, isTrue);
        ledger.undoDone('a');
        ledger.observe(const []);
        expect(ledger.shown(const []).count(_deer, _doe), 0);
        expect(ledger.settled, isTrue);
      },
    );

    test('S07-9 AC4: an undone tap whose write then fails leaves nothing on '
        'its way', () {
      final ledger = TallyLedger();
      final tap = ledger.tap(_deer, _doe, 'a');
      ledger.undo(tap);
      ledger.failed(tap);
      expect(ledger.shown(const []).count(_deer, _doe), 0);
      expect(ledger.settled, isTrue);
    });

    test('S07-9 AC3: lines another phone adds show as they are read', () {
      final ledger = TallyLedger();
      ledger.tap(_deer, _doe, 'a');
      final lines = [_line('x'), _line('y')];
      ledger.observe(lines);
      expect(ledger.shown(lines).count(_deer, _doe), 3);
    });
  });
}
