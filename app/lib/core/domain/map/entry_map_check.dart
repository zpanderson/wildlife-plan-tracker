/// What an entry whose amount is its places says when the map has changed
/// under it (S13-1; O18; docs/design/map-work.md 4.2). It is advice: nothing
/// here changes the entry. Pure.
library;

import '../advice.dart';
import '../count_word.dart';
import '../entry_rules.dart';
import '../formatting.dart';
import 'counted_once.dart';
import 'picked_places.dart';
import 'plan_amount.dart';
import 'practice_places.dart';

/// An entry's amount against the map as it is now.
final class EntryMapCheck {
  const EntryMapCheck({this.deletedAdvice, this.measureAdvice, this.mapAmount});

  /// "1 place was deleted from the map."; null for none.
  final Advice? deletedAdvice;

  /// "The map now measures 2.5 acres.", and "That's close enough to count as
  /// your plan's 2.6 acres." where [mapAmount] is the plan's. Null when the
  /// entry says what the map or the plan does.
  final Advice? measureAdvice;

  /// What "Update amount" makes the entry's amount; set with
  /// [measureAdvice].
  final double? mapAmount;
}

/// [entry], whose amount is its places [picked], against the map. The places
/// are measured as they were on the entry's date, so only a corrected shape
/// differs: one moved, taken down or changed from a later date doesn't.
///
/// The plan's amount that stood for the places (S16-1) still agrees with them
/// while they measure close to it, whatever has been chosen for the practice
/// since; so does what the map measures, which an older entry says.
///
/// A deleted area or line keeps no shape for a date, so an entry with one
/// isn't measured again.
EntryMapCheck entryMapCheck(
  EntryInfo entry,
  PickedPlaces picked, {
  CountWord? countWord,
}) {
  final deleted = picked.places.where((place) => place.deleted).length;
  final picks = picked.picks?.inUnit(entry.unit);
  final measure = picks?.measure;
  final logged = entry.amount;
  final plan = picked.plan;
  final works =
      measure == null ||
          logged == null ||
          deleted == picked.places.length ||
          (deleted > 0 && measure != PlaceMeasure.count)
      ? const PlacesAmount()
      : workAmount(picks!, picked.places, entry.startDate, plan: plan);
  final now = works.amount;
  final measured = works.measured ?? now;
  final differs =
      now != null &&
      ![
        now,
        measured!,
        if (plan != null && isCloseToPlan(measured, plan.target)) plan.target,
      ].any((agrees) => (agrees * 100).round() == (logged! * 100).round());
  final verb = measure == PlaceMeasure.count ? 'counts' : 'measures';
  return EntryMapCheck(
    deletedAdvice: switch (deleted) {
      0 => null,
      1 => const Advice.note('1 place was deleted from the map.'),
      _ => Advice.note(
        '${formatNumber(deleted)} places were deleted from the map.',
      ),
    },
    measureAdvice: differs
        ? Advice.note(
            [
              'The map now $verb '
                  '${formatAmount(measured, entry.unit, countWord: countWord)}.',
              if (works.measured != null)
                "That's close enough to count as your plan's "
                    '${formatAmount(now, entry.unit, countWord: countWord)}.',
            ].join(' '),
          )
        : null,
    mapAmount: differs ? now : null,
  );
}
