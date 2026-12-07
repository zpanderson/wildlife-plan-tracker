/// Changing a place: the writes (S05-9; MAP-15 to MAP-18, D5, D11, D35,
/// D36, D38, D40, D45, M10; map history design 6.3, 6.6 and 6.10).
///
/// One set of writes for a feature's placements
/// (`MapFeatureRepository.places`) and a property's boundary rows
/// (`PropertyRepository.boundaryPlaces`): one function per change, each in
/// one transaction. Each works out the rows the change leaves with S05-13's
/// pure functions (`applyAnswer`, `applyDate`, `applyYearAdd`), so the rows
/// stored change on exactly the days `changedDates` names (S05-9 AC6), and
/// writes only what differs, through the write path (D5), then derives the
/// parent's copy (D7).
///
/// Before writing, in this order, each refuses with a [WriteRefused] and
/// writes nothing (D45, S05-21):
/// - [WriteRefusalReason.gone]: the feature or property is deleted or
///   missing, or the place asked about isn't a live row (S05-9 AC3; design
///   6.6: a change of place for a deleted feature is refused);
/// - [WriteRefusalReason.changed]: the place's dates as stored aren't the
///   ones the user was shown ([ShownDates], D40; S05-9 AC2);
/// - [WriteRefusalReason.invalid]: one of S05-13's validations fails (D11;
///   S05-9 AC4): the answer isn't offered for the place on the view (a
///   place with no shape this version can read has nothing to fix, and a
///   replaced row takes "Remove this change" only, S05-25), its date is
///   outside its limits, isn't a date or is in the future, a "not there"
///   row would hold from the beginning, the shape fails today's rules or
///   isn't the feature's kind, or the last place with a shape would be
///   removed.
///
/// Changes from another phone skip the validations and D40's check (D11,
/// design 6.6): they arrive through [storeFromAnotherPhone], which nothing
/// calls until sync.
library;

import 'package:drift/drift.dart' show Value;

import '../domain/map/geometry.dart';
import '../domain/map/map_shown.dart';
import '../domain/map/placement_changes.dart';
import '../domain/map/placement_checks.dart';
import '../domain/map/placements.dart';
import '../domain/write_refusal.dart';
import 'repositories/stamped_repository.dart';

/// The place a box was asked about, as the user was shown it (D40): its
/// row's [id], its first day [from] (null: from the beginning) and the
/// next place's first day [next] (null: it holds until today). A write is
/// refused as [WriteRefusalReason.changed] when the stored rows no longer
/// give these dates (S05-9 AC2).
///
/// Take it from the view each time a box opens, never from an earlier box
/// (design 6.10).
final class ShownDates {
  const ShownDates({required this.id, this.from, this.next});

  /// [place]'s id and dates.
  factory ShownDates.of(Place place) =>
      ShownDates(id: place.id, from: place.firstDay, next: place.nextDay);

  /// The dates [history] gives its live row [id], or null when no row that
  /// is read has it. A place that counts gives [ShownDates.of]; a replaced
  /// row ("Replaced: another place has the same date.", S05-6 AC6) gives
  /// its own date and the next place's after the row that replaces it.
  static ShownDates? inHistory(PlaceHistory history, String id) {
    if (history.placeWithId(id) case final place?) {
      return ShownDates.of(place);
    }
    for (final row in history.replaced) {
      if (row.id != id) continue;
      final key = dateKey(row);
      for (final place in history.places) {
        if (dateKey(place.placement) == key) {
          return ShownDates(id: id, from: place.firstDay, next: place.nextDay);
        }
      }
    }
    return null;
  }

  final String id;
  final DateTime? from;
  final DateTime? next;

  @override
  bool operator ==(Object other) =>
      other is ShownDates &&
      other.id == id &&
      other.from == from &&
      other.next == next;

  @override
  int get hashCode => Object.hash(id, from, next);

  @override
  String toString() => 'ShownDates($id, $from to $next)';
}

/// What a write needs to know of the feature or property whose rows change.
final class PlaceParent {
  const PlaceParent({required this.kind, this.addedOn});

  /// The kind every shape must have (D15): the feature's, or an area for
  /// the boundary.
  final GeometryKind kind;

  /// The local calendar date the feature was added (D2), for the plain
  /// case (S05-13 AC4); null for the boundary.
  final DateTime? addedOn;
}

/// [date] as a stored work date `YYYY-MM-DD` (D2), or a [WriteRefused]
/// with [WriteRefusalReason.invalid] when it has a time of day by its own
/// fields, or fails S05-13's `workDateProblem` against [today]: a year the
/// pattern can't hold (before 0 or after 9999) or a day after [today]. A
/// local or a UTC value is read by its own fields, so a local midnight
/// today is today wherever the phone is (QA round 3, observation 18).
String checkedWorkDate(DateTime date, {required DateTime today}) {
  if (date.hour != 0 ||
      date.minute != 0 ||
      date.second != 0 ||
      date.millisecond != 0 ||
      date.microsecond != 0) {
    throw WriteRefused(
      WriteRefusalReason.invalid,
      'A date has no time of day: $date',
    );
  }
  final text = workDateText(calendarDate(date));
  refuseIfInvalid(workDateProblem(text, today: today), text);
  return text;
}

/// A [WriteRefused] with [WriteRefusalReason.invalid] and [problem] (and
/// [value]) as its detail, when [problem] isn't null.
void refuseIfInvalid(String? problem, [Object? value]) {
  if (problem == null) return;
  throw WriteRefused(
    WriteRefusalReason.invalid,
    value == null ? problem : '$problem: $value',
  );
}

/// The writes of S05-9 for one table of place rows. A subclass gives the
/// table: its parent, its live rows, how a row is written, and the
/// function that derives the parent's copy.
abstract class PlaceWrites {
  PlaceWrites(this.repository);

  /// The repository whose write path, stamp and today these writes use.
  final StampedRepository repository;

  /// The parent [parentId], or null when it is missing or deleted.
  Future<PlaceParent?> parent(String parentId);

  /// [parentId]'s live rows that say something, as stored, read tolerantly
  /// (D16), in date order.
  Future<List<Placement>> liveRows(String parentId);

  /// Inserts row [id] of [parentId] from [from] (a stored work date, or
  /// null) with the shape [shape] (stored text, or null: "not there").
  Future<void> insertRow(
    String parentId,
    String id,
    String? from,
    String? shape,
    Stamp s,
  );

  /// Updates row [id]'s date and shape where present. Each changed field
  /// is stamped and its earlier value kept in `changes` (M10).
  Future<void> updateRow(
    String id,
    Stamp s, {
    Value<String?> from = const Value.absent(),
    Value<String?> shape = const Value.absent(),
  });

  /// Soft-deletes row [id].
  Future<void> deleteRow(String id, Stamp s);

  /// Derives the parent's copy (`deriveGeometry`, `deriveBoundary`).
  Future<void> derive(String parentId);

  /// Run before the rows are read, inside the transaction, when [shown] is
  /// asked about: a feature with no live row makes its default placement
  /// a row (S05-2's `whenEmpty`). Nothing by default.
  Future<void> beforeChange(String parentId, ShownDates shown, Stamp s) async {}

  /// "Fix position" / "Fix the outline" (S05-9 AC1): the place [shown] gets
  /// [shape], every day of it. Returns the live rows after the change, as
  /// every write here does. Asked in any view, about a place with a shape
  /// this version can read (`offerFix`): a "not there" row or a shape it
  /// can't read (D16) is refused as invalid (S05-25 AC2).
  Future<List<Placement>> fix(
    String parentId,
    ShownDates shown,
    Geometry shape,
  ) => change(parentId, shown, (c) {
    c.checkShape(shape);
    // "Fix position" is offered alike in every view (S05-13 AC1).
    c.offered(PlaceAnswer.fix, MapShown.today);
    return c.apply(PlaceAnswer.fix, shape: shape);
  });

  /// "It moved" / "It changed" / "The property changed" (S05-9 AC1): a new
  /// row from [date] with [shape], on today's map (the current year chosen
  /// in "Filters" asks the same, S05-13). Refused as invalid when
  /// `offerMoved` doesn't offer it (something comes after the place, or
  /// the plain case) or [date] is outside its limits.
  Future<List<Placement>> moved(
    String parentId,
    ShownDates shown, {
    required DateTime date,
    required Geometry shape,
  }) => change(parentId, shown, (c) {
    c.checkShape(shape);
    c.checkAnswer(PlaceAnswer.moved, MapShown.today, date);
    return c.apply(PlaceAnswer.moved, date: date, shape: shape);
  });

  /// "It moved later" / "It changed later", and S05-6's "Add an earlier
  /// place" (S05-9 AC1): a new row with [shape] takes the place's date,
  /// and the place takes [date].
  ///
  /// With [view], it is that past year's "It moved later" (`offerMovedLater`
  /// on the place [view] shows, its limits). Without, it is "Add an earlier
  /// place", asked from "Where it's been" on any row: [date] is after the
  /// place's first day, up to its last day or today.
  Future<List<Placement>> movedLater(
    String parentId,
    ShownDates shown, {
    required DateTime date,
    required Geometry shape,
    MapShown? view,
  }) => change(parentId, shown, (c) {
    c.checkShape(shape);
    if (view != null) {
      c.checkAnswer(PlaceAnswer.movedLater, view, date);
    } else {
      final place = c.place;
      final first = place.firstDay;
      c.checkDate(
        PlaceAnswer.movedLater,
        Offered(
          limits: DateLimits(
            first == null ? null : addDays(first, 1),
            place.lastDay ?? c.today,
          ),
        ),
        date,
      );
    }
    return c.apply(PlaceAnswer.movedLater, date: date, shape: shape);
  });

  /// Sets the place's date (S05-9 AC1), with the rows it replaced
  /// (`applyDate`, QA observation 27).
  ///
  /// With [view], it is that past year's "It wasn't there yet" / "No
  /// boundary yet" (`offerNotThereYet` on the place [view] shows, its
  /// limits; a date is needed). Without, it is "On the property since"
  /// (S05-5) or "Change date" (S05-6): any day up to today, or null for
  /// "from the beginning", which a "not there" row can't take
  /// (`placementDateProblem`, D05-3).
  ///
  /// A replaced row takes no date: it is refused as invalid, also when it
  /// became replaced after its box opened (its dates shown still match,
  /// QA observation 31). It shows no dates of its own, so a date would put
  /// a place on days nobody was shown (D40); it takes "Remove this change"
  /// only (S05-6 AC6; design 6.1, "Where it's been"; S05-25 AC3).
  /// `applyDate` keeps its rule for one (it moves alone); only this write
  /// refuses the call.
  Future<List<Placement>> setDate(
    String parentId,
    ShownDates shown,
    DateTime? date, {
    MapShown? view,
  }) => change(parentId, shown, (c) {
    if (view != null) {
      c.checkAnswer(PlaceAnswer.notThereYet, view, date);
    } else {
      if (c.shownPlace == null) {
        throw WriteRefused(
          WriteRefusalReason.invalid,
          'A replaced row takes no date: ${shown.id}',
        );
      }
      refuseIfInvalid(
        placementDateProblem(c.row(shown.id), date, today: c.today),
        shown.id,
      );
      if (date != null) checkedWorkDate(date, today: c.today);
    }
    return applyDate(c.before, id: shown.id, date: date);
  });

  /// "No longer there" / "No boundary from" (S05-9 AC1): a "not there" row
  /// from [date], asked on [view] (`offerNoLongerThere` on the place [view]
  /// shows, its limits).
  Future<List<Placement>> notThereFrom(
    String parentId,
    ShownDates shown, {
    required DateTime date,
    required MapShown view,
  }) => change(parentId, shown, (c) {
    c.checkAnswer(PlaceAnswer.noLongerThere, view, date);
    return c.apply(PlaceAnswer.noLongerThere, date: date);
  });

  /// "It's back" (S05-9 AC1): a new row from [date] with the shape the
  /// place shown had, as stored (`offerBack`: the place is followed by
  /// "not there" and nothing else; its limits). Asked in any view.
  Future<List<Placement>> back(
    String parentId,
    ShownDates shown, {
    required DateTime date,
  }) => change(parentId, shown, (c) {
    c.checkAnswer(PlaceAnswer.back, MapShown.today, date);
    return c.apply(PlaceAnswer.back, date: date);
  });

  /// "Remove this change" (S05-9 AC1): the row [shown] is soft-deleted,
  /// alone. Refused as invalid when no place with a shape would count
  /// without it (`removePlacementProblem`): the feature is deleted
  /// instead. A replaced row may be removed.
  Future<List<Placement>> remove(String parentId, ShownDates shown) =>
      change(parentId, shown, (c) {
        refuseIfInvalid(removePlacementProblem(c.before, shown.id), shown.id);
        return [
          for (final row in c.before)
            if (row.id != shown.id) row,
        ];
      });

  /// Changes from another phone (D11, design 6.6): [parentId]'s live rows
  /// as a merge leaves them, stored as they are, with no validation, no
  /// check of the dates shown and no check that the parent is live (a row
  /// moved on one phone while the feature was deleted on another stays
  /// live under it). Rows of [rows] not stored are inserted, stored rows
  /// that differ are updated, and live rows not in [rows] are
  /// soft-deleted; then the copy is derived. Stamped with this phone's
  /// stamp: how a merge keeps the other phone's stamps is the sync design
  /// pass's. Nothing calls it until sync.
  Future<List<Placement>> storeFromAnotherPhone(
    String parentId,
    Iterable<Placement> rows,
  ) async {
    final s = await repository.stamp();
    return repository.db.transaction(() async {
      final before = await liveRows(parentId);
      await _store(parentId, before, rows.toList(), s);
      return liveRows(parentId);
    });
  }

  /// Runs one change in one transaction: the refusals of the library's
  /// doc, then [rowsAfter] gives the rows after it (running the change's
  /// validations), and only what differs is written; then the copy is
  /// derived. [shown] is null for a change that asks about no place (the
  /// boundary's "Add to the 2023 map?"). For the writes here and a
  /// subclass's own.
  Future<List<Placement>> change(
    String parentId,
    ShownDates? shown,
    List<Placement> Function(PlaceChange c) rowsAfter,
  ) async {
    final s = await repository.stamp();
    final today = repository.today();
    return repository.db.transaction(() async {
      final parent = await this.parent(parentId);
      if (parent == null) {
        throw WriteRefused(WriteRefusalReason.gone, 'No parent $parentId');
      }
      if (shown != null) await beforeChange(parentId, shown, s);
      final before = await liveRows(parentId);
      final history = PlaceHistory(before);
      if (shown != null) {
        final stored = ShownDates.inHistory(history, shown.id);
        if (stored == null) {
          throw WriteRefused(WriteRefusalReason.gone, 'No place ${shown.id}');
        }
        if (stored != shown) {
          throw WriteRefused(
            WriteRefusalReason.changed,
            'Shown $shown, stored $stored',
          );
        }
      }
      final after = rowsAfter(
        PlaceChange._(
          parent: parent,
          before: before,
          history: history,
          shownPlace: shown == null ? null : history.placeWithId(shown.id),
          today: today,
          now: s.at,
        ),
      );
      await _store(parentId, before, after, s);
      return liveRows(parentId);
    });
  }

  /// Writes the differences between [before] (the live rows as stored)
  /// and [after]: new rows inserted, a changed date or shape updated, rows
  /// gone soft-deleted; then derives the parent's copy.
  Future<void> _store(
    String parentId,
    List<Placement> before,
    List<Placement> after,
    Stamp s,
  ) async {
    final stored = {for (final row in before) row.id: row};
    for (final row in after) {
      final was = stored.remove(row.id);
      if (was == null) {
        await insertRow(parentId, row.id, dateKey(row), row.shapeText, s);
        continue;
      }
      final from = dateKey(row);
      final dateChanged = from != dateKey(was);
      final shapeChanged = row.shapeText != was.shapeText;
      if (dateChanged || shapeChanged) {
        await updateRow(
          row.id,
          s,
          from: dateChanged ? Value(from) : const Value.absent(),
          shape: shapeChanged ? Value(row.shapeText) : const Value.absent(),
        );
      }
    }
    for (final gone in stored.values) {
      await deleteRow(gone.id, s);
    }
    await derive(parentId);
  }
}

/// One change being worked out: the rows as stored, the place asked about,
/// and the checks a write runs (S05-13's validations, D11).
final class PlaceChange {
  PlaceChange._({
    required this.parent,
    required this.before,
    required this.history,
    required this.shownPlace,
    required this.today,
    required this.now,
  });

  final PlaceParent parent;

  /// The live rows as stored.
  final List<Placement> before;

  final PlaceHistory history;

  /// Today's local calendar date (D2).
  final DateTime today;

  /// The write's stamp time: a new row's created time.
  final DateTime now;

  /// The place asked about, or null when the row asked about is replaced
  /// or no place is asked about.
  final Place? shownPlace;

  /// The place asked about. A replaced row isn't a place: only "Remove
  /// this change" takes one (S05-6 AC6, S05-25 AC3), so any answer asked
  /// about it is refused as invalid.
  Place get place =>
      shownPlace ??
      (throw const WriteRefused(
        WriteRefusalReason.invalid,
        'A replaced row takes no answer',
      ));

  /// The live row [id] as stored: the place asked about, or a replaced row.
  Placement row(String id) => before.firstWhere((row) => row.id == id);

  /// Refuses [shape] when it isn't of the parent's kind or fails today's
  /// rules (`placementShapeProblem`).
  void checkShape(Geometry shape) =>
      refuseIfInvalid(placementShapeProblem(shape, parent.kind));

  /// Refuses [answer] with [date] on [view] unless it is offered for the
  /// place asked about, which must be the place [view] shows, and [date]
  /// is inside its limits (`offerFor`, `answerDateProblem`). On today's
  /// map too, so "It moved" and "No longer there" aren't asked about a
  /// "not there" last row, which today's map doesn't show (QA observation
  /// 33). "It's back" is the exception: it is asked in any view about a
  /// place that isn't on today's map, and `offerBack` checks its place.
  void checkAnswer(PlaceAnswer answer, MapShown view, DateTime? date) {
    final place = this.place;
    if (answer != PlaceAnswer.back && history.shownIn(view)?.id != place.id) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        '${place.id} isn\'t the place $view shows',
      );
    }
    checkDate(answer, offered(answer, view), date);
  }

  /// [answer]'s offer on [view] for the place asked about (`offerFor`), or
  /// a refusal as invalid when it isn't offered.
  Offered offered(PlaceAnswer answer, MapShown view) {
    final offer = offerFor(
      answer,
      PlaceQuestion(
        shown: place,
        view: view,
        today: today,
        addedOn: parent.addedOn,
      ),
    );
    if (offer is! Offered) {
      throw WriteRefused(
        WriteRefusalReason.invalid,
        '${answer.name} isn\'t offered on $view: $offer',
      );
    }
    return offer;
  }

  /// Refuses [date] when it isn't a work date, is in the future or is
  /// outside [offer]'s limits (`answerDateProblem`).
  void checkDate(PlaceAnswer answer, Offered offer, DateTime? date) {
    if (date != null) checkedWorkDate(date, today: today);
    refuseIfInvalid(answerDateProblem(answer, offer, date, today: today), date);
  }

  /// The rows after [answer] on the place asked about (`applyAnswer`), a
  /// new row with a UUID v4 created [now].
  List<Placement> apply(
    PlaceAnswer answer, {
    DateTime? date,
    Geometry? shape,
  }) => applyAnswer(
    before,
    answer: answer,
    shown: place,
    date: date,
    shape: shape,
    newId: newId(),
    now: now,
  );
}
