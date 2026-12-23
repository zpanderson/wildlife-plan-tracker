// S12-2 AC (design A2): the map's amount and a typed one
// (core/domain/map/amount_source.dart; docs/design/map-work.md 4.1, 4.2).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/map/amount_source.dart';
import 'package:wildlife_plan_tracker/core/domain/map/picked_places.dart';

const _none = PlacesAmount();
const _two = PlacesAmount(amount: 2);
const _three = PlacesAmount(amount: 3);
const _broken = PlacesAmount(unmeasured: ['North plot']);

void main() {
  AmountSource saved(
    String text, {
    bool marked = false,
    bool hasPlaces = false,
  }) => AmountSource(
    measured: true,
    isNew: false,
    text: text,
    marked: marked,
    hasPlaces: hasPlaces,
  );

  test('S12-2: new work follows the places, down to none', () {
    final source = AmountSource(measured: true, isNew: true);
    expect(source.follows, isTrue);
    expect(source.isFromPlaces(''), isFalse);
    expect(source.placesChanged('', _two), '2');
    expect(source.isFromPlaces('2'), isTrue);
    expect(source.placesChanged('2', _three), '3');
    expect(source.placesChanged('3', _none), '');
    expect(source.follows, isTrue);
  });

  test("S12-2: a practice whose places don't measure is always typed", () {
    final source = AmountSource(measured: false, isNew: true);
    expect(source.follows, isFalse);
    expect(source.placesChanged('4', _none), '4');
    expect(source.isFromPlaces('4'), isFalse);
  });

  test('S12-2: an entry opens as it was saved', () {
    expect(saved('12').follows, isFalse, reason: 'typed, no places');
    expect(saved('12', hasPlaces: true).follows, isFalse, reason: 'no mark');
    expect(saved('12', marked: true, hasPlaces: true).follows, isTrue);
    expect(
      saved('12', marked: true).follows,
      isFalse,
      reason: 'its places are gone: the number stands',
    );
    expect(saved('').follows, isTrue, reason: 'nothing to keep');
    expect(
      saved('', hasPlaces: true).follows,
      isFalse,
      reason: 'it was saved with no amount',
    );
  });

  test("S12-2: a saved number gives way to the map's once the places change, "
      'and comes back', () {
    final source = saved('5', hasPlaces: true);
    expect(source.placesChanged('5', _three), '3');
    expect(source.follows, isTrue);
    expect(source.typeInstead('3'), '5');
    expect(source.follows, isFalse);

    // Unticking everything brings it back too.
    final unticked = saved('5', hasPlaces: true);
    expect(unticked.placesChanged('5', _three), '3');
    expect(unticked.placesChanged('3', _none), '5');
    expect(unticked.follows, isFalse);
  });

  test('S12-2: a number typed in this form stays when the places change', () {
    final source = AmountSource(measured: true, isNew: true);
    expect(source.typeInstead(source.placesChanged('', _two)), '2');
    source.typed();
    expect(source.placesChanged('1.5', _three), '1.5');
    expect(source.follows, isFalse);
    expect(source.useTheMap('1.5', 3), '3');
    expect(source.follows, isTrue);
    expect(source.typeInstead('3'), '1.5');
    // An empty field has nothing to keep.
    expect(source.placesChanged('', _three), '3');
  });

  test('S13-2: whether the amount would be the places\' once one is ticked: '
      'yes, but for a number typed in this form', () {
    expect(AmountSource(measured: true, isNew: true).wouldFollow(''), isTrue);
    expect(AmountSource(measured: false, isNew: true).wouldFollow(''), isFalse);
    expect(saved('5', hasPlaces: true).wouldFollow('5'), isTrue);
    final typed = AmountSource(measured: true, isNew: true)..typed();
    expect(typed.wouldFollow('5'), isFalse);
    expect(typed.wouldFollow(' '), isTrue);
  });

  test("S12-2: a place that can't be measured leaves the last number to "
      'change by hand', () {
    final source = saved('2', marked: true, hasPlaces: true);
    expect(source.placesChanged('2', _broken), '2');
    expect(source.follows, isFalse);
    expect(source.isFromPlaces('2'), isFalse);
    expect(source.placesChanged('2', _three), '3');
  });

  test('S12-2: a new date changes the amount only when the places measured '
      'something else that day', () {
    final source = saved('2', marked: true, hasPlaces: true);
    // The map was corrected since: 3 on both days, and 2 stays.
    expect(source.dateChanged('2', _three, _three), '2');
    expect(source.dateChanged('2', _three, _two), '2');
    expect(source.dateChanged('2', _two, _three), '3');
    expect(source.dateChanged('2', _two, _none), '2');
    expect(saved('5').dateChanged('5', _two, _three), '5');
  });

  test(
    'S12-2: with no place to follow the field shows at once: a number '
    'typed there stays when a place is added, and an empty one follows it',
    () {
      final typed = AmountSource(measured: true, isNew: true)..typed();
      expect(typed.follows, isFalse);
      expect(typed.isFromPlaces('12'), isFalse);
      expect(typed.placesChanged('12', _two), '12');
      final cleared = AmountSource(measured: true, isNew: true)..typed();
      expect(cleared.placesChanged('', _two), '2');
      expect(cleared.follows, isTrue);
    },
  );
}
