/// A place counts once a year for a practice (S13-1; D91;
/// docs/design/map-work.md 4.2 and 4.3). Pure.
///
/// Twelve boxes cleaned in January and in August are twelve boxes, and two
/// acres disked and then planted are two acres. The rule is here and
/// nowhere else: whoever works out a practice's year gives its entries to
/// [countedOnce] first (`counted_once_scan_test.dart` holds every caller to
/// it). An entry that doesn't say its amount is its places counts as it
/// always did.
library;

import 'dart:math' as math;

import '../dashboard.dart';
import '../entry_rules.dart';
import '../practice_unit.dart';
import 'feature_details.dart';
import 'picked_places.dart';
import 'practice_places.dart';

/// The places of an entry whose amount is its places
/// (`entry.amount_from`), and what its practice picks.
final class PickedPlaces {
  PickedPlaces(Iterable<NamedFeature> places, {this.picks})
    : places = List.unmodifiable(
        {for (final place in places) place.info.id: place}.values,
      );

  /// The features the entry names, deleted ones included, each once. Empty
  /// when it has been left with none.
  final List<NamedFeature> places;

  /// What the practice picks, in the entry's unit. Null when that isn't
  /// known, as for a practice from a newer version's catalog: the entry's
  /// places are then told apart but not measured.
  final PracticePlaces? picks;
}

/// [PickedPlaces] for each entry of [places] (the features of each entry
/// whose amount is its places, by entry id). [picksOf] is the catalog's: what
/// a practice with that catalog key picks when it is counted in that unit.
Map<String, PickedPlaces> pickedPlacesOf({
  required Iterable<EntryInfo> entries,
  required Map<String, List<NamedFeature>> places,
  required PropertyPlans plans,
  required PracticePlaces? Function(String? catalogKey, PracticeUnit? unit)
  picksOf,
}) => {
  if (places.isNotEmpty)
    for (final entry in entries)
      if (places[entry.id] case final own?)
        entry.id: PickedPlaces(
          own,
          picks: switch (entry.practiceKey) {
            final key? => switch (plans.latestPractice(key)) {
              final practice? => picksOf(practice.catalogKey, entry.unit),
              null => null,
            },
            null => null,
          },
        ),
};

/// Work at a place, for "worked Jan 3 · counts once this year".
typedef PlaceWork = ({String entryId, DateTime date});

/// A year's entries as they count toward it.
final class CountedYear {
  CountedYear._(
    Iterable<EntryInfo> entries, [
    Map<String, Map<String, List<PlaceWork>>> work = const {},
  ]) : entries = List.unmodifiable(entries),
       _work = work;

  /// The entries given, in their order. One whose amount is its places has
  /// what it adds to the year ([EntryInfo.counted]); the others are as they
  /// were given.
  final List<EntryInfo> entries;

  final Map<String, Map<String, List<PlaceWork>>> _work;

  /// The year's entries of practice [practiceKey] that count place
  /// [placeId], in date order: worked again under that practice, it adds
  /// nothing. Empty for a place only a typed number's entry names, which
  /// says where and isn't counted once.
  List<PlaceWork> workAt(String practiceKey, String placeId) =>
      _work[practiceKey]?[placeId] ?? const [];

  /// Whether [place], picked for practice [practiceKey]'s work on [date],
  /// would add nothing to the year: entries other than [entryId], the one
  /// it is picked for, already count it for as much. [picks] is what the
  /// practice picks, in its unit. False when that can't be known, and for a
  /// plot that has grown past what they count.
  bool countsAlready(
    String practiceKey,
    NamedFeature place, {
    required PracticePlaces picks,
    required DateTime date,
    String? entryId,
  }) {
    final measure = picks.measure;
    if (measure == null || !picks.types.contains(place.info.type)) return false;
    // A deleted place keeps only its last shape, as [_EntryPlaces] has it.
    if (place.deleted && measure != PlaceMeasure.count) return false;
    final adds = placeMeasureOn(measure, place, date);
    if (adds == null) return false;
    final inUnit = {
      for (final entry in entries)
        if (entry.unit == measure.unit && entry.id != entryId) entry.id,
    };
    return workAt(practiceKey, place.info.id).any(
      (work) =>
          inUnit.contains(work.entryId) &&
          (placeMeasureOn(measure, place, work.date) ?? 0) >= adds,
    );
  }
}

/// [entries] as they count toward [year], from the places of those whose
/// amount is their places ([picked], by entry id).
///
/// In date order, such an entry adds what its places measure that hasn't
/// counted yet for its practice. So the year's amount is each distinct
/// place once, and every other entry's amount as logged.
///
/// - **A place's measure** is the one it had on the day it was worked, and
///   of several such days the largest: a plot that grew after its last work
///   adds nothing nobody worked, and one that shrank takes nothing back. A
///   corrected shape counts as corrected.
/// - **A place that can't be measured** (deleted, or not readable by this
///   version) counts as what the entry logged beyond its other places. So
///   deleting a place never takes logged work away, and doesn't count it
///   twice either.
/// - **An entry left with no place** counts its amount as logged.
CountedYear countedOnce(
  Iterable<EntryInfo> entries,
  Map<String, PickedPlaces> picked, {
  required int year,
}) {
  if (picked.isEmpty) return CountedYear._(entries);
  final all = entries.toList();
  final tallies = <(String, PracticeUnit), _Tally>{};
  final counted = <String, CountedAmount>{};
  final work = <String, Map<String, List<PlaceWork>>>{};
  for (final entry in _fromPlaces(all, picked, year)) {
    final key = entry.practiceKey!;
    final own = _EntryPlaces.of(entry, picked[entry.id]!);
    counted[entry.id] = (tallies[(key, entry.unit!)] ??= _Tally()).add(own);
    for (final id in own.ids) {
      ((work[key] ??= {})[id] ??= []).add((
        entryId: entry.id,
        date: entry.startDate,
      ));
    }
  }
  return CountedYear._([
    for (final entry in all)
      switch (counted[entry.id]) {
        final amount? => entry.countedAs(amount),
        null => entry,
      },
  ], work);
}

/// What the places of [entries] whose amount is their places measure in
/// [unit], each place once whatever the practice: a plot planted in the warm
/// season and again in the cool season is one plot (S13-2). Places count as
/// [countedOnce] says. Zero with none picked. An entry left with no place
/// adds nothing: which plot it was can't be known.
double distinctPlacesAmount(
  Iterable<EntryInfo> entries,
  Map<String, PickedPlaces> picked, {
  required int year,
  required PracticeUnit unit,
}) {
  final tally = _Tally();
  for (final entry in _fromPlaces(entries, picked, year)) {
    if (entry.unit != unit) continue;
    tally.add(_EntryPlaces.of(entry, picked[entry.id]!));
  }
  return tally.total;
}

/// Those of [entries] that count toward [year] by their places, in date
/// order.
List<EntryInfo> _fromPlaces(
  Iterable<EntryInfo> entries,
  Map<String, PickedPlaces> picked,
  int year,
) => [
  for (final entry in entries)
    if (!entry.isDeleted &&
        entry.year == year &&
        entry.practiceKey != null &&
        entry.amount != null &&
        entry.unit != null &&
        picked.containsKey(entry.id))
      entry,
]..sort(_byDate);

int _byDate(EntryInfo a, EntryInfo b) {
  final byDate = a.startDate.compareTo(b.startDate);
  if (byDate != 0) return byDate;
  final byLogged = switch ((a.createdAt, b.createdAt)) {
    (final a?, final b?) => a.compareTo(b),
    _ => 0,
  };
  return byLogged != 0 ? byLogged : a.id.compareTo(b.id);
}

/// An entry's amount, and which places it is.
final class _EntryPlaces {
  const _EntryPlaces(this.amount, this.measured, this.unmeasured);

  factory _EntryPlaces.of(EntryInfo entry, PickedPlaces picked) {
    final amount = entry.amount!;
    final picks = picked.picks?.inUnit(entry.unit);
    final measure = picks?.measure;
    final counts = [
      if (measure != null)
        for (final place in picked.places)
          if (picks!.types.contains(place.info.type)) place,
    ];
    // None that counts now (a place's type was changed, say): the entry's
    // places are still told apart.
    if (counts.isEmpty) {
      return _EntryPlaces(amount, const {}, [
        for (final place in picked.places) place.info.id,
      ]);
    }
    final measured = <String, double>{};
    final unmeasured = <String>[];
    for (final place in counts) {
      // A deleted place keeps only its last shape, not the one of the day.
      final value = place.deleted && measure != PlaceMeasure.count
          ? null
          : placeMeasureOn(measure!, place, entry.startDate);
      if (value == null) {
        unmeasured.add(place.info.id);
      } else {
        measured[place.info.id] = value;
      }
    }
    return _EntryPlaces(amount, measured, unmeasured);
  }

  final double amount;
  final Map<String, double> measured;
  final List<String> unmeasured;

  Iterable<String> get ids => measured.keys.followedBy(unmeasured);
}

/// What has counted so far, in one unit.
final class _Tally {
  final _counted = <String, double>{};
  var _sum = 0.0;

  /// [_sum] as an amount is stored, in hundredths.
  var _hundredths = 0;

  double get total => _hundredths / 100;

  CountedAmount add(_EntryPlaces entry) {
    if (entry.ids.isEmpty) return (adds: entry.amount, again: false);
    final again = entry.ids.any(_counted.containsKey);
    entry.measured.forEach(_raise);
    if (entry.unmeasured.isNotEmpty) _raiseUnmeasured(entry);
    final before = _hundredths;
    // The smallest amount stands for less than it, as `placesAmount` has it.
    if (_sum > 0) _hundredths = math.max((_sum * 100).round(), 1);
    return (adds: (_hundredths - before) / 100, again: again);
  }

  /// Place [id] counts for [value], unless it counts for more already.
  void _raise(String id, double value) {
    final before = _counted[id];
    if (before != null && before >= value) return;
    _counted[id] = value;
    _sum += value - (before ?? 0);
  }

  /// What the entry logged beyond its measured places is its unmeasured
  /// ones', less what of them has counted; new places share it.
  void _raiseUnmeasured(_EntryPlaces entry) {
    final measured = entry.measured.values.fold(0.0, (sum, v) => sum + v);
    final had = entry.unmeasured.fold(0.0, (sum, id) {
      return sum + (_counted[id] ?? 0);
    });
    final more = math.max(0.0, entry.amount - measured - had);
    final unseen = [
      for (final id in entry.unmeasured)
        if (!_counted.containsKey(id)) id,
    ];
    final sharing = unseen.isEmpty ? entry.unmeasured : unseen;
    for (final id in sharing) {
      _raise(id, (_counted[id] ?? 0) + more / sharing.length);
    }
  }
}
