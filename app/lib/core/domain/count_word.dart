import 'census/census_amount.dart';
import 'census/census_kinds.dart';
import 'practice_unit.dart';

/// What a practice with the unit `each` counts, in the singular and the
/// plural ("box", "boxes"), so its amounts read "12 of 12 boxes" (S08-9;
/// ux-review.md U1, Q283, O87). It comes from the practice catalog's
/// optional `countWord` (`assets/catalog/practices.json`); it is never
/// stored, so the stored unit stays `each` (D6).
final class CountWord {
  const CountWord({required this.one, required this.other});

  /// The word after 1: "box".
  final String one;

  /// The word after any other amount: "boxes", "0 boxes", "2.5 boxes".
  final String other;

  /// [one] for an amount of 1, else [other].
  String forAmount(num amount) => amount == 1 ? one : other;

  @override
  bool operator ==(Object other) =>
      other is CountWord && other.one == one && other.other == this.other;

  @override
  int get hashCode => Object.hash(one, other);

  @override
  String toString() => 'CountWord($one, $other)';
}

/// The word after an `each` amount when nothing says what is counted
/// (Q283): "2 of 3 done".
const doneWord = 'done';

/// The word after an [amount] of [unit] (S08-9): for `each`, the census
/// record's word (S07-31's [censusEachWord], "1 count") when [census] is
/// set, else [word]'s form for [amount], else [doneWord]; any other unit
/// its own word ("acres"). Never "each".
String amountWord(
  PracticeUnit unit,
  num amount, {
  CountWord? word,
  CensusKind? census,
}) {
  if (unit != PracticeUnit.each) return unit.label;
  if (census != null) return censusEachWord(census, amount);
  return word?.forAmount(amount) ?? doneWord;
}
