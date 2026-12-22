import 'package:material_ui/material_ui.dart';

import '../../core/domain/map/boundary_changes.dart';
import '../../core/domain/map/change_box.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placement_texts.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import '../../core/widgets/destructive.dart';
import 'place_change_box.dart';

/// What the boundary's delete box answered (S05-8 AC2, AC5): "No boundary
/// from" a date, "No boundary yet" until a date (a past year), or "Remove
/// it from every year".
final class BoundaryDeleteAnswer {
  /// "No boundary from" [date]: a "no boundary" row from that date.
  const BoundaryDeleteAnswer.noBoundaryFrom(DateTime this.date)
    : answer = PlaceAnswer.noLongerThere;

  /// "No boundary yet", on a past year: the outline shown begins on
  /// [date].
  const BoundaryDeleteAnswer.noBoundaryYet(DateTime this.date)
    : answer = PlaceAnswer.notThereYet;

  /// "Remove it from every year": a mistake, so every row goes.
  const BoundaryDeleteAnswer.fromEveryYear() : answer = null, date = null;

  /// The answer with a date; null for "Remove it from every year".
  final PlaceAnswer? answer;
  final DateTime? date;

  @override
  String toString() => 'BoundaryDeleteAnswer(${answer?.name}, $date)';
}

/// "Edit shape"'s Save for the boundary (S05-8 AC1, AC5; design 6.5,
/// 6.11), asked about the outline [question]'s view shows, outside today's
/// plain case:
/// - on today's map, "Save the new property boundary?": "The property
///   changed" ("From today. Earlier dates keep the old boundary.", with
///   "Change date") and "Fix the outline" ("It was always this shape."),
///   or "Fix the outline" alone with its dates and maps when nothing may
///   follow the outline shown;
/// - on a past year, "Change the 2023 map?": "It changed later" when the
///   outline shown runs past the year, with its two lines, the maps that
///   change and "Change date"; then "Fix the outline" with the sentence
///   that names its dates and the maps that change; when "It changed
///   later" isn't offered with a reason, one line says why, after them
///   (S05-8 AC11).
///
/// It closes with the [ChangeAnswer] ("The property changed" is
/// `ChangeAnswer.moved`), or null for "Cancel", which goes back to the
/// edit with its moves.
class BoundarySaveDialog extends StatelessWidget {
  const BoundarySaveDialog({super.key, required this.question});

  final PlaceQuestion question;

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('boundary-save-box'),
    scrollable: true,
    title: Text(changeBoxTitle(question, BoundaryBoxTexts.saveTitle)),
    content: _BoundaryAnswers(question: question, delete: false),
    actions: const [ChangeBoxCancel()],
  );
}

/// "Delete boundary"'s box (S05-8 AC2, AC5; design 6.5, 6.11), asked about
/// the outline [question]'s view shows:
/// - on today's map, today's "Delete the property boundary?": "No boundary
///   from" ("From today. Earlier dates keep the boundary.", with "Change
///   date") and "Remove it from every year" ("It was a mistake. It goes
///   from every year.");
/// - on a past year, "Change the 2023 map?": "No boundary yet" when the
///   outline shown is the first and runs past the year, "No boundary
///   from" when nothing follows it, each with its two lines, the maps that
///   change and "Change date"; then "Remove it from every year".
///
/// For each dated answer not offered with a reason, one line says why, in
/// its place above "Remove it from every year", each once (S05-8 AC11):
/// on today's map on the day the outline shown began, "The property has
/// had this boundary since today, so "No boundary from" can be chosen
/// from tomorrow." Under them, today's "Total acres stays as it is." It
/// closes with the [BoundaryDeleteAnswer], or null for "Cancel".
class BoundaryDeleteDialog extends StatelessWidget {
  const BoundaryDeleteDialog({super.key, required this.question});

  final PlaceQuestion question;

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('boundary-delete-box'),
    scrollable: true,
    title: Text(changeBoxTitle(question, BoundaryBoxTexts.deleteTitle)),
    content: _BoundaryAnswers(question: question, delete: true),
    actions: const [ChangeBoxCancel()],
  );
}

/// "Draw boundary"'s Save on a past year with no boundary (S05-8 AC5;
/// design 6.5): "Add to the 2023 map?" for [year], with the line that
/// names the [dates] the outline will hold and the maps
/// (`boundaryYearAddLine`), "Cancel" and "Add". True for "Add".
class BoundaryYearAddDialog extends StatelessWidget {
  const BoundaryYearAddDialog({
    super.key,
    required this.year,
    required this.dates,
  });

  final int year;
  final ChangedDates dates;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      minimumSize: const Size(64, changeBoxButtonHeight),
    );
    return AlertDialog(
      key: const ValueKey('boundary-year-add-box'),
      scrollable: true,
      title: Text(BoundaryBoxTexts.yearAddTitle(year)),
      content: Text(
        boundaryYearAddLine(dates),
        key: const ValueKey('boundary-year-add-line'),
      ),
      actions: [
        TextButton(
          style: style,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(BoundaryBoxTexts.cancel),
        ),
        TextButton(
          key: const ValueKey('boundary-year-add'),
          style: style,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(BoundaryBoxTexts.add),
        ),
      ],
    );
  }
}

/// The answers of [BoundarySaveDialog] (with [delete] false) and
/// [BoundaryDeleteDialog]. Each dated answer keeps its own date, its
/// default until "Change date" picks another inside its limits (S05-13).
class _BoundaryAnswers extends StatefulWidget {
  const _BoundaryAnswers({required this.question, required this.delete});

  final PlaceQuestion question;
  final bool delete;

  @override
  State<_BoundaryAnswers> createState() => _BoundaryAnswersState();
}

class _BoundaryAnswersState extends State<_BoundaryAnswers>
    with SheetAsking<_BoundaryAnswers> {
  PlaceQuestion get _q => widget.question;

  /// The dates chosen, by answer.
  final _dates = <PlaceAnswer, DateTime>{};

  /// [answer]'s date: its default until "Change date" picks another.
  DateTime _date(PlaceAnswer answer) =>
      _dates[answer] ??
      switch (offerFor(answer, _q)) {
        Offered(:final defaultDate?) => defaultDate,
        _ => _q.today,
      };

  /// "Change date" for [answer], inside its limits. The answer is used
  /// only while this box is the route on top (D44): a box closed meanwhile
  /// (another property, a reminder) takes no date.
  Future<void> _changeDate(PlaceAnswer answer) async {
    final offer = offerFor(answer, _q);
    if (offer is! Offered) return;
    final asked = ask();
    final picked = await pickChangeDate(
      context,
      limits: offer.limits!,
      initial: _date(answer),
    );
    if (!asked.still || picked == null) return;
    setState(() => _dates[answer] = picked);
  }

  void _close(Object answer) => Navigator.of(context).pop(answer);

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: widget.delete ? _deleteAnswers() : _saveAnswers(),
  );

  // -------------------------------------------------------------------------
  // Save

  List<Widget> _saveAnswers() {
    final whyNot = _whyNotLines([offerMoved(_q), offerMovedLater(_q)]);
    return [
      ...switch (changeBoxFor(_q)) {
        ChangeBox.movedOrFix => _changedOrFix(),
        ChangeBox.pastYear => _pastYearSave(),
        ChangeBox.fixOnly || ChangeBox.plain => [
          ..._fixLines(),
          const SizedBox(height: 16),
          _primary('boundary-fix', BoundaryBoxTexts.fixOutline, _fix),
        ],
      },
      if (whyNot.isNotEmpty) ...[const SizedBox(height: 16), ...whyNot],
    ];
  }

  void _fix() => _close(const ChangeAnswer.fix());

  /// Today's two answers (AC1): "The property changed" with its line and
  /// "Change date", then "Fix the outline" with "It was always this
  /// shape."
  List<Widget> _changedOrFix() {
    final date = _date(PlaceAnswer.moved);
    return [
      _primary(
        'boundary-changed',
        BoundaryBoxTexts.propertyChanged,
        () => _close(ChangeAnswer.moved(date)),
      ),
      const SizedBox(height: 4),
      Text(
        BoundaryBoxTexts.propertyChangedLine(date, today: _q.today),
        key: const ValueKey('boundary-changed-line'),
      ),
      _changeDateButton(PlaceAnswer.moved),
      const SizedBox(height: 24),
      _secondary('boundary-fix', BoundaryBoxTexts.fixOutline, _fix),
      const SizedBox(height: 4),
      const Text(BoundaryBoxTexts.fixLine, key: ValueKey('boundary-fix-line')),
    ];
  }

  /// A past year's Save (AC5): "It changed later" when offered, then "Fix
  /// the outline", each with the dates it changes and the maps.
  List<Widget> _pastYearSave() {
    final later = offerMovedLater(_q).isOffered;
    final date = _date(PlaceAnswer.movedLater);
    final laterDates = later
        ? changedDates(_q, PlaceAnswer.movedLater, date: date)
        : null;
    return [
      if (laterDates != null) ...[
        _primary(
          'boundary-changed-later',
          BoundaryBoxTexts.changedLater,
          () => _close(ChangeAnswer.movedLater(date)),
        ),
        const SizedBox(height: 4),
        Text(
          BoundaryBoxTexts.changedLaterLine(date),
          key: const ValueKey('boundary-changed-later-line'),
        ),
        const SizedBox(height: 4),
        Text(
          laterUnchangedSentence(_subject, laterDates, from: date),
          key: const ValueKey('boundary-changed-later-sentence'),
        ),
        const SizedBox(height: 4),
        Text(
          mapsThatChangeLine(laterDates.maps),
          key: const ValueKey('boundary-changed-later-maps'),
        ),
        _changeDateButton(PlaceAnswer.movedLater),
        const SizedBox(height: 24),
        _secondary('boundary-fix', BoundaryBoxTexts.fixOutline, _fix),
      ] else
        _primary('boundary-fix', BoundaryBoxTexts.fixOutline, _fix),
      const SizedBox(height: 4),
      ..._fixLines(),
    ];
  }

  /// "This changes the property boundary from Jun 14, 2022 to Mar 2,
  /// 2024." and the maps that change, for "Fix the outline".
  List<Widget> _fixLines() {
    final dates = changedDates(_q, PlaceAnswer.fix);
    return [
      Text(
        changesSentence(_subject, dates),
        key: const ValueKey('boundary-fix-sentence'),
      ),
      const SizedBox(height: 4),
      Text(
        mapsThatChangeLine(dates.maps),
        key: const ValueKey('boundary-fix-maps'),
      ),
    ];
  }

  // -------------------------------------------------------------------------
  // Delete

  List<Widget> _deleteAnswers() {
    final pastYear = _q.pastYear;
    final notYet = pastYear != null && offerNotThereYet(_q).isOffered;
    final from = offerNoLongerThere(_q).isOffered;
    final whyNot = _whyNotLines([offerNotThereYet(_q), offerNoLongerThere(_q)]);
    return [
      if (notYet) ..._noBoundaryYet(pastYear),
      if (from)
        ...pastYear == null ? _noBoundaryFromToday() : _noBoundaryFromPast(),
      // In place of the answers not offered, above "Remove it from every
      // year" (S05-8 AC11).
      if (whyNot.isNotEmpty) ...[...whyNot, const SizedBox(height: 24)],
      _secondary(
        'boundary-remove-every-year',
        BoundaryBoxTexts.removeFromEveryYear,
        () => _close(const BoundaryDeleteAnswer.fromEveryYear()),
        destructive: true,
      ),
      const SizedBox(height: 4),
      const Text(
        BoundaryBoxTexts.removeFromEveryYearLine,
        key: ValueKey('boundary-remove-every-year-line'),
      ),
      const SizedBox(height: 16),
      const Text(
        BoundaryBoxTexts.totalAcresStays,
        key: ValueKey('boundary-total-acres-stays'),
      ),
    ];
  }

  /// Today's "No boundary from" (AC2): its line and "Change date".
  List<Widget> _noBoundaryFromToday() {
    final date = _date(PlaceAnswer.noLongerThere);
    return [
      _primary(
        'boundary-no-boundary-from',
        BoundaryBoxTexts.noBoundaryFrom,
        () => _close(BoundaryDeleteAnswer.noBoundaryFrom(date)),
      ),
      const SizedBox(height: 4),
      Text(
        BoundaryBoxTexts.noBoundaryFromLine(date, today: _q.today),
        key: const ValueKey('boundary-no-boundary-from-line'),
      ),
      _changeDateButton(PlaceAnswer.noLongerThere),
      const SizedBox(height: 24),
    ];
  }

  /// A past year's "No boundary from" (AC5; S05-14 AC8's second line).
  List<Widget> _noBoundaryFromPast() {
    final date = _date(PlaceAnswer.noLongerThere);
    final dates = changedDates(_q, PlaceAnswer.noLongerThere, date: date);
    return [
      _primary(
        'boundary-no-boundary-from',
        BoundaryBoxTexts.noBoundaryFrom,
        () => _close(BoundaryDeleteAnswer.noBoundaryFrom(date)),
      ),
      const SizedBox(height: 4),
      Text(
        BoundaryBoxTexts.noBoundaryFromPastLine(date),
        key: const ValueKey('boundary-no-boundary-from-line'),
      ),
      const SizedBox(height: 4),
      Text(
        noLongerThereSecondLine(dates.maps),
        key: const ValueKey('boundary-no-boundary-from-sentence'),
      ),
      const SizedBox(height: 4),
      Text(
        mapsThatChangeLine(dates.maps),
        key: const ValueKey('boundary-no-boundary-from-maps'),
      ),
      _changeDateButton(PlaceAnswer.noLongerThere),
      const SizedBox(height: 24),
    ];
  }

  /// A past year's "No boundary yet" (AC5): its two lines, the maps and
  /// "Change date". Its second line names the last year whose map loses
  /// the outline, read from the dates (the year shown for Jan 1 after it).
  List<Widget> _noBoundaryYet(int year) {
    final date = _date(PlaceAnswer.notThereYet);
    final dates = changedDates(_q, PlaceAnswer.notThereYet, date: date);
    return [
      _primary(
        'boundary-no-boundary-yet',
        BoundaryBoxTexts.noBoundaryYet,
        () => _close(BoundaryDeleteAnswer.noBoundaryYet(date)),
      ),
      const SizedBox(height: 4),
      Text(
        BoundaryBoxTexts.noBoundaryYetLine(date),
        key: const ValueKey('boundary-no-boundary-yet-line'),
      ),
      const SizedBox(height: 4),
      Text(
        BoundaryBoxTexts.noBoundaryYetSecondLine(dates.maps.last ?? year, date),
        key: const ValueKey('boundary-no-boundary-yet-sentence'),
      ),
      const SizedBox(height: 4),
      Text(
        mapsThatChangeLine(dates.maps),
        key: const ValueKey('boundary-no-boundary-yet-maps'),
      ),
      _changeDateButton(PlaceAnswer.notThereYet),
      const SizedBox(height: 24),
    ];
  }

  // -------------------------------------------------------------------------
  // Why an answer isn't offered

  /// One line for each answer of [offers] not offered with a reason, in
  /// the boundary's words, each once, with no "Where it's been" line after
  /// them (S05-8 AC11, `boundaryWhyNotOfferedLines`).
  List<Widget> _whyNotLines(List<AnswerOffer> offers) => [
    for (final (i, line) in boundaryWhyNotOfferedLines(offers).indexed)
      Text(line, key: ValueKey('boundary-why-not-$i')),
  ];

  // -------------------------------------------------------------------------
  // Buttons

  static const _tall = Size.fromHeight(changeBoxButtonHeight);

  static const _subject = BoundarySubject();

  Widget _primary(String key, String label, VoidCallback onPressed) =>
      FilledButton(
        key: ValueKey(key),
        style: FilledButton.styleFrom(minimumSize: _tall),
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _secondary(
    String key,
    String label,
    VoidCallback onPressed, {
    bool destructive = false,
  }) => OutlinedButton(
    key: ValueKey(key),
    style: destructive
        ? destructiveOutlinedStyle(context)
              .merge(OutlinedButton.styleFrom(minimumSize: _tall))
        : OutlinedButton.styleFrom(minimumSize: _tall),
    onPressed: onPressed,
    child: Text(label),
  );

  Widget _changeDateButton(PlaceAnswer answer) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: ValueKey('boundary-date-${answer.name}'),
      style: TextButton.styleFrom(
        minimumSize: const Size(64, changeBoxButtonHeight),
      ),
      onPressed: () => _changeDate(answer),
      child: const Text(ChangeBoxTexts.changeDate),
    ),
  );
}
