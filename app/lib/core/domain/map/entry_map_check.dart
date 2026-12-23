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
import 'practice_places.dart';

/// An entry's amount against the map as it is now.
final class EntryMapCheck {
  const EntryMapCheck({this.deletedAdvice, this.measureAdvice, this.mapAmount});

  /// "1 place was deleted from the map."; null for none.
  final Advice? deletedAdvice;

  /// "The map now measures 2 acres."; null when that is what the entry says.
  final Advice? measureAdvice;

  /// What "Update amount" makes the entry's amount; set with
  /// [measureAdvice].
  final double? mapAmount;
}

/// [entry], whose amount is its places [picked], against the map. The places
/// are measured as they were on the entry's date, so only a corrected shape
/// differs: one moved, taken down or changed from a later date doesn't.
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
  final double? now =
      measure == null ||
          logged == null ||
          deleted == picked.places.length ||
          (deleted > 0 && measure != PlaceMeasure.count)
      ? null
      : placesAmount(picks!, picked.places, entry.startDate).amount;
  final differs = now != null && (now * 100).round() != (logged! * 100).round();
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
            'The map now $verb '
            '${formatAmount(now, entry.unit, countWord: countWord)}.',
          )
        : null,
    mapAmount: differs ? now : null,
  );
}
