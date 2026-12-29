/// The nest box rules (S17-3; D81 to D83; nest box design 5.4 to 5.6): who a
/// box is for, the species to offer, nesting attempts, and a season's
/// figures for the property and for each box. Worked out, never stored.
library;

import '../map/feature_details.dart' show isThereOn;
import '../map/map_feature.dart' show MapFeatureInfo, MapFeatureType;
import '../map/map_views.dart' show featureHistory;
import '../map/picked_places.dart' show comparePlaceNames;
import '../map/placements.dart' show calendarDate;
import 'nest_box_check.dart';
import 'species_list.dart';

// ---------------------------------------------------------------------------
// Boxes

/// A nest box or a bat house, and which species it is for.
final class NestBox {
  /// [storedTarget] is the box's `nest_box.target_species`, or null.
  NestBox({
    required this.id,
    required this.name,
    required MapFeatureType type,
    String? storedTarget,
  }) : targetKey = boxTargetSpecies(type, storedTarget);

  /// The map feature's id.
  final String id;
  final String name;

  /// The species it is for, or null when nobody said.
  final String? targetKey;
}

/// By name with numbers compared as numbers, then by id.
int compareBoxes(NestBox a, NestBox b) {
  final byName = comparePlaceNames(a.name, b.name);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}

/// The boxes among [live] that were on the map on [date], in order.
/// [targets] is each box's stored target by feature id.
List<NestBox> boxesOn(
  Iterable<MapFeatureInfo> live,
  DateTime date, {
  Map<String, String?> targets = const {},
}) => _boxes(live, targets, (place) => isThereOn(place, date));

/// The boxes among [live] on [year]'s map (D37), in order: one taken down
/// in June is on it.
List<NestBox> boxesInYear(
  Iterable<MapFeatureInfo> live,
  int year, {
  Map<String, String?> targets = const {},
}) => _boxes(live, targets, (place) {
  final history = featureHistory(place);
  return history.isEmpty || history.inYear(year) != null;
});

List<NestBox> _boxes(
  Iterable<MapFeatureInfo> live,
  Map<String, String?> targets,
  bool Function(MapFeatureInfo) isThere,
) => [
  for (final place in live)
    if (boxTypes.contains(place.type) && isThere(place))
      NestBox(
        id: place.id,
        name: place.name,
        type: place.type,
        storedTarget: targets[place.id],
      ),
]..sort(compareBoxes);

/// The boxes of one round (S17-5, S17-6).
final class RoundBoxes {
  /// [linked] are the boxes the round's entry names and [onMap] those on the
  /// map on its date, each in any order; [checked] are the ids of the boxes
  /// it has a finding for.
  factory RoundBoxes({
    required Iterable<NestBox> linked,
    required Iterable<NestBox> onMap,
    required Set<String> checked,
  }) {
    final own = [...linked]..sort(compareBoxes);
    final all = {
      for (final box in [...onMap, ...own]) box.id: box,
    }.values.toList()..sort(compareBoxes);
    // Checking a box names it, so an entry that names checked boxes alone
    // may have begun with none picked.
    final picked = own.any((box) => !checked.contains(box.id));
    return RoundBoxes._(own.isEmpty ? all : own, picked ? own : all);
  }

  RoundBoxes._(Iterable<NestBox> listed, Iterable<NestBox> toCheck)
    : listed = List.unmodifiable(listed),
      toCheck = List.unmodifiable(toCheck);

  /// The boxes the round's form and Entry screen list: those the entry
  /// names, else every box on the map that day.
  final List<NestBox> listed;

  /// The boxes "Check boxes" goes through: the picked ones while one of
  /// them isn't checked, else every box on the map that day too.
  final List<NestBox> toCheck;

  /// How many [toCheck] has beyond [listed].
  int get others => toCheck.length - listed.length;
}

// ---------------------------------------------------------------------------
// Findings

/// The species found in the box, or null when it is empty or nobody knew.
/// An empty box's species isn't read: a merge may have left one.
String? speciesFound(BoxFinding finding) =>
    finding.isEmpty ? null : finding.speciesKey;

/// [stored] with [action] added or taken out. A word this build doesn't
/// know stays (D16).
List<String> withAction(
  Iterable<String> stored,
  String action, {
  required bool done,
}) => ({
  ...stored,
  if (done) action,
}..removeWhere((a) => !done && a == action)).toList()..sort();

/// Who is in a box, against the species it is for.
enum BoxOccupant {
  /// The species the box is for.
  target,

  /// Another species, or any when the box is for none in particular.
  native,

  /// House sparrow or European starling: no law protects them.
  unprotected,

  /// No species recorded, or one this build can't name.
  unknown,
}

/// Whether [speciesKey] is a bird that no law protects (TPWD's list).
bool isUnprotectedBird(String? speciesKey, PropertySpeciesList species) =>
    speciesKey != null &&
    (species.catalog.speciesByKey(speciesKey)?.unprotectedBird ?? false);

/// What [speciesKey] is in a box for [targetKey]. A key neither the file nor
/// the property names matches no box, and isn't called native.
BoxOccupant boxOccupant(
  String? speciesKey, {
  required String? targetKey,
  required PropertySpeciesList species,
}) {
  if (speciesKey == null || !species.info(speciesKey).known) {
    return BoxOccupant.unknown;
  }
  if (speciesKey == targetKey) return BoxOccupant.target;
  return isUnprotectedBird(speciesKey, species)
      ? BoxOccupant.unprotected
      : BoxOccupant.native;
}

// ---------------------------------------------------------------------------
// Checking a box

/// By date, then by when the box was checked, then by id.
int compareChecks(BoxCheck a, BoxCheck b) {
  final byDate = calendarDate(a.date).compareTo(calendarDate(b.date));
  if (byDate != 0) return byDate;
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

/// The round to go on with on [date]: the entry of the latest check of that
/// day, or null when there is none (D83).
String? roundOn(Iterable<BoxCheck> checks, DateTime date) {
  final day = calendarDate(date);
  final today = [
    for (final check in checks)
      if (calendarDate(check.date) == day) check,
  ]..sort(compareChecks);
  return today.lastOrNull?.entryId;
}

/// Box [boxId]'s last check up to [date], leaving out the round being
/// filled in ([exceptEntryId]).
BoxCheck? lastBoxCheck(
  String boxId,
  Iterable<BoxCheck> checks, {
  required DateTime date,
  String? exceptEntryId,
}) {
  final day = calendarDate(date);
  final before = [
    for (final check in checks)
      if (check.featureId == boxId &&
          check.entryId != exceptEntryId &&
          !calendarDate(check.date).isAfter(day))
        check,
  ]..sort(compareChecks);
  return before.lastOrNull;
}

/// How long a box's last species is proposed for.
const proposedSpeciesDays = 60;

const _endsNest = {BoxStatuses.empty, BoxStatuses.fledged, BoxStatuses.failed};

/// The species to propose for box [boxId] on [date]: its last check's, when
/// that was within [proposedSpeciesDays] and didn't end the nest.
String? proposedSpecies(
  String boxId,
  Iterable<BoxCheck> checks, {
  required DateTime date,
  String? exceptEntryId,
}) {
  final last = lastBoxCheck(
    boxId,
    checks,
    date: date,
    exceptEntryId: exceptEntryId,
  );
  if (last == null || _endsNest.contains(last.finding.status)) return null;
  final days = calendarDate(date).difference(calendarDate(last.date)).inDays;
  return days <= proposedSpeciesDays ? last.finding.speciesKey : null;
}

/// The most species chips a box offers, before "Not sure" and "Other".
const maxSpeciesChips = 6;

/// The species to offer for [box] on [date], each once, [maxSpeciesChips] at
/// most: the one it is for, the one proposed, its last check's this year,
/// those found in any box this year (in most boxes first), then the birds no
/// law protects. [checks] are the property's. A key nobody can name is left
/// out.
List<String> speciesChips(
  NestBox box,
  Iterable<BoxCheck> checks, {
  required DateTime date,
  required PropertySpeciesList species,
  String? exceptEntryId,
}) {
  final thisYear = [
    for (final check in checks)
      if (check.date.year == date.year) check,
  ];
  final last = lastBoxCheck(
    box.id,
    thisYear,
    date: date,
    exceptEntryId: exceptEntryId,
  );
  final offered = <String>{
    ?box.targetKey,
    ?proposedSpecies(box.id, checks, date: date, exceptEntryId: exceptEntryId),
    if (last != null) ?speciesFound(last.finding),
    ...speciesInMostBoxes(thisYear, species),
    for (final s in species.catalog.species)
      if (s.unprotectedBird) s.key,
  };
  return [
    for (final key in offered)
      if (species.info(key).known) key,
  ].take(maxSpeciesChips).toList();
}

/// The species found at [checks], each once, in most boxes first, then by
/// name.
List<String> speciesInMostBoxes(
  Iterable<BoxCheck> checks,
  PropertySpeciesList species,
) => _mostBoxesFirst(_boxesBySpecies(checks), species).nonNulls.toList();

/// The boxes each species was found in; null for boxes in use by nobody
/// knows what.
Map<String?, Set<String>> _boxesBySpecies(Iterable<BoxCheck> checks) {
  final boxes = <String?, Set<String>>{};
  for (final check in checks) {
    if (check.finding.isEmpty) continue;
    (boxes[check.finding.speciesKey] ??= {}).add(check.featureId);
  }
  return boxes;
}

/// The keys of [boxes], in most boxes first, then by name, then by key; not
/// known last.
List<String?> _mostBoxesFirst(
  Map<String?, Set<String>> boxes,
  PropertySpeciesList species,
) => [...boxes.keys]
  ..sort((a, b) {
    if (a == null || b == null) return a == b ? 0 : (a == null ? 1 : -1);
    final byBoxes = boxes[b]!.length.compareTo(boxes[a]!.length);
    if (byBoxes != 0) return byBoxes;
    final byName = species.info(a).name.compareTo(species.info(b).name);
    return byName != 0 ? byName : a.compareTo(b);
  });

// ---------------------------------------------------------------------------
// Nesting attempts

/// How a nesting attempt ended.
enum AttemptOutcome {
  /// Not over at its last check.
  open,
  fledged,
  failed,

  /// Over, but nobody saw how: the box was empty, or another nest was in it.
  notKnown,
}

/// One nest, from the first check that saw it to its end.
final class NestingAttempt {
  NestingAttempt._(BoxCheck first) : _speciesKey = first.finding.speciesKey {
    _checks.add(first);
  }

  final List<BoxCheck> _checks = [];
  String? _speciesKey;
  AttemptOutcome _outcome = AttemptOutcome.open;

  /// The checks that saw it, in order.
  List<BoxCheck> get checks => List.unmodifiable(_checks);

  /// Null when no check knew.
  String? get speciesKey => _speciesKey;

  AttemptOutcome get outcome => _outcome;

  /// The most eggs seen at one check, since eggs seen on three visits are
  /// the same eggs; null when never counted.
  int? get eggs => _most((finding) => finding.eggs);

  /// The most young seen at one check; null when never counted.
  int? get young => _most((finding) => finding.young);

  /// An estimate: the young last counted at a `young` check, when it ended
  /// `fledged`; null otherwise.
  int? get fledgedYoung => outcome != AttemptOutcome.fledged
      ? null
      : [
          for (final check in _checks)
            if (check.finding.status == BoxStatuses.young) ?check.finding.young,
        ].lastOrNull;

  int? _most(int? Function(BoxFinding) read) {
    int? most;
    for (final check in _checks) {
      final n = read(check.finding);
      if (n != null && (most == null || n > most)) most = n;
    }
    return most;
  }

  bool _agrees(BoxFinding finding) =>
      _speciesKey == null ||
      finding.speciesKey == null ||
      _speciesKey == finding.speciesKey;

  void _add(BoxCheck check) {
    _checks.add(check);
    _speciesKey ??= check.finding.speciesKey;
  }
}

/// The stages a nest goes through, in order.
const _stages = [BoxStatuses.nest, BoxStatuses.eggs, BoxStatuses.young];

/// One box's [checks], in any order, as nesting attempts (design 5.4):
///
/// - a stage joins the open attempt when the species agrees, or either isn't
///   known, and it hasn't gone backward; else a new attempt starts;
/// - `fledged` and `failed` end the open attempt; with none open, or another
///   species in it, they are an attempt of one check;
/// - `empty` ends it with nobody knowing how;
/// - `roost` and a status this build doesn't know change nothing.
List<NestingAttempt> nestingAttempts(Iterable<BoxCheck> checks) {
  final attempts = <NestingAttempt>[];
  NestingAttempt? open;
  void close(AttemptOutcome outcome) {
    open?._outcome = outcome;
    open = null;
  }

  // The open attempt when it can go on with [check], else a new one.
  void see(BoxCheck check, {required bool goesOn}) {
    if (open case final attempt?
        when goesOn && attempt._agrees(check.finding)) {
      attempt._add(check);
    } else {
      close(AttemptOutcome.notKnown);
      attempts.add(open = NestingAttempt._(check));
    }
  }

  for (final check in [...checks]..sort(compareChecks)) {
    switch (check.finding.status) {
      case BoxStatuses.empty:
        close(AttemptOutcome.notKnown);
      case BoxStatuses.fledged:
        see(check, goesOn: true);
        close(AttemptOutcome.fledged);
      case BoxStatuses.failed:
        see(check, goesOn: true);
        close(AttemptOutcome.failed);
      case final status when _stages.contains(status):
        // An open attempt's last check is always a stage.
        final before = _stages.indexOf(
          open?._checks.last.finding.status ?? status,
        );
        see(check, goesOn: _stages.indexOf(status) >= before);
    }
  }
  return attempts;
}

/// What a set of nesting attempts adds up to. A number is null when nobody
/// counted it, never zero.
final class NestingFigures {
  NestingFigures(Iterable<NestingAttempt> attempts)
    : attempts = List.unmodifiable(attempts);

  final List<NestingAttempt> attempts;

  late final int? eggs = _sum((attempt) => attempt.eggs);
  late final int? young = _sum((attempt) => attempt.young);

  /// An estimate, and shown as one.
  late final int? fledgedYoung = _sum((attempt) => attempt.fledgedYoung);

  /// Attempts whose young left the nest, counted or not.
  late final int fledged = _ended(AttemptOutcome.fledged);
  late final int failed = _ended(AttemptOutcome.failed);

  int _ended(AttemptOutcome outcome) =>
      attempts.where((attempt) => attempt.outcome == outcome).length;

  int? _sum(int? Function(NestingAttempt) read) {
    final counted = [for (final attempt in attempts) ?read(attempt)];
    return counted.isEmpty ? null : counted.reduce((a, b) => a + b);
  }
}

// ---------------------------------------------------------------------------
// The season

/// One box's year.
final class BoxSeason {
  BoxSeason._(this.box, Iterable<BoxCheck> checks, PropertySpeciesList species)
    : checks = List.unmodifiable(<BoxCheck>[...checks]..sort(compareChecks)) {
    speciesKeys = List.unmodifiable({
      for (final check in this.checks) ?speciesFound(check.finding),
    });
    nesting = NestingFigures(nestingAttempts(this.checks));
    hasUnprotectedBird = speciesKeys.any(
      (key) => isUnprotectedBird(key, species),
    );
    usedByTarget = speciesKeys.any(
      (key) =>
          boxOccupant(key, targetKey: box.targetKey, species: species) ==
          BoxOccupant.target,
    );
  }

  final NestBox box;

  /// The year's checks of it, in order.
  final List<BoxCheck> checks;

  /// The species found in it, each once, in the order found.
  late final List<String> speciesKeys;
  late final NestingFigures nesting;
  late final bool hasUnprotectedBird;

  /// Whether the species it is for was found in it.
  late final bool usedByTarget;

  bool get isChecked => checks.isNotEmpty;

  /// Whether anything but `empty` was found, a status this build doesn't
  /// know included.
  bool get isUsed => checks.any((check) => !check.finding.isEmpty);

  BoxCheck? get lastCheck => checks.lastOrNull;
}

/// One species' year in the property's boxes.
final class SpeciesSeason {
  const SpeciesSeason._(this.speciesKey, this.boxes, this.nesting);

  /// Null for what was found with no species recorded.
  final String? speciesKey;

  /// How many boxes it was found in.
  final int boxes;
  final NestingFigures nesting;
}

/// A year's figures for the property's boxes.
final class NestBoxSeason {
  NestBoxSeason._(this.year, this.boxes, this.bySpecies)
    : nesting = NestingFigures([
        for (final box in boxes) ...box.nesting.attempts,
      ]);

  final int year;

  /// Every box on the year's map, in order, those not checked too.
  final List<BoxSeason> boxes;

  /// In most boxes first, then by name; no species recorded comes last.
  final List<SpeciesSeason> bySpecies;
  final NestingFigures nesting;

  Iterable<BoxCheck> get _checks => boxes.expand((box) => box.checks);

  int get checks => _checks.length;
  int get rounds => {for (final check in _checks) check.entryId}.length;
  int get boxesChecked => _count((box) => box.isChecked);
  int get boxesUsed => _count((box) => box.isUsed);
  int get boxesWithUnprotectedBird => _count((box) => box.hasUnprotectedBird);

  /// Boxes that say which species they are for, and those it was found in.
  int get boxesWithTarget => _count((box) => box.box.targetKey != null);
  int get boxesUsedByTarget => _count((box) => box.usedByTarget);

  /// Checks at which a nest was removed.
  int get nestsRemoved => _checks
      .where((check) => check.finding.actions.contains(BoxActions.removedNest))
      .length;

  int _count(bool Function(BoxSeason) test) => boxes.where(test).length;

  /// Box [id]'s year, or null when it isn't on the year's map.
  BoxSeason? box(String id) =>
      boxes.where((season) => season.box.id == id).firstOrNull;
}

/// [year]'s figures (a calendar year, O77) for [boxes], those on the year's
/// map ([boxesInYear]). [checks] are the property's; one of another year, or
/// of a place not in [boxes], is in no figure.
NestBoxSeason nestBoxSeason({
  required int year,
  required Iterable<NestBox> boxes,
  required Iterable<BoxCheck> checks,
  required PropertySpeciesList species,
}) {
  final byBox = <String, List<BoxCheck>>{};
  for (final check in checks) {
    if (check.date.year == year) (byBox[check.featureId] ??= []).add(check);
  }
  final seasons = [
    for (final box in [...boxes]..sort(compareBoxes))
      BoxSeason._(box, byBox[box.id] ?? const [], species),
  ];
  final found = _boxesBySpecies(seasons.expand((season) => season.checks));
  final attempts = [for (final s in seasons) ...s.nesting.attempts];
  return NestBoxSeason._(
    year,
    List.unmodifiable(seasons),
    List.unmodifiable([
      for (final key in _mostBoxesFirst(found, species))
        SpeciesSeason._(
          key,
          found[key]!.length,
          NestingFigures(attempts.where((a) => a.speciesKey == key)),
        ),
    ]),
  );
}
