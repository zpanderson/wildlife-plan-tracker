import 'package:material_ui/material_ui.dart';

import '../../core/domain/map/change_box.dart'
    show ChangeBoxTexts, changeBoxTitle;
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placement_checks.dart';
import '../../core/domain/map/placement_texts.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import 'place_change_box.dart' show ChangeBoxCancel, changeBoxButtonHeight;
import '../../core/widgets/destructive.dart';

/// What "Remove Feeder 4?" (or a past year's "Change the 2023 map?")
/// answered (S05-5 AC1, S05-14 AC1): "No longer there" from a date, "It
/// wasn't there yet" until a date (a past year), or "Delete", which then
/// asks today's "Delete Feeder 4?".
sealed class RemoveAnswer {
  const RemoveAnswer();
}

/// "No longer there": a "not there" place from [date] (S05-9's
/// `notThereFrom`).
final class RemoveNoLongerThere extends RemoveAnswer {
  const RemoveNoLongerThere(this.date);

  final DateTime date;

  @override
  String toString() => 'RemoveNoLongerThere($date)';
}

/// "It wasn't there yet", on a past year (S05-14 AC1, AC2; Q202): the place
/// shown, the feature's first, begins on [date] (S05-9's `setDate` with the
/// view).
final class RemoveNotThereYet extends RemoveAnswer {
  const RemoveNotThereYet(this.date);

  final DateTime date;

  @override
  String toString() => 'RemoveNotThereYet($date)';
}

/// "Delete": the box closes and today's dialog asks (design 6.1, "Delete"
/// still asks twice).
final class RemoveDelete extends RemoveAnswer {
  const RemoveDelete();

  @override
  String toString() => 'RemoveDelete()';
}

/// "Remove"'s box (S05-5 AC1, AC2, AC10; S05-14 AC1, AC4, AC8; design 6.1,
/// 6.11; O49 question 5, D38, Q202), asked about the place the view shows:
/// - on today's map (or the current year chosen in "Filters"), "Remove
///   Feeder 4?": "No longer there", with "From today. It stays on earlier
///   years' maps with its entries and photos.", "Change date" (after the
///   place shown began, up to today) and the advice when entries name the
///   feature on or after the date;
/// - on a date, the same box, with the maps that change under "No longer
///   there" (design 6.11, "The maps that change");
/// - on a past year, "Change the 2023 map?": "It wasn't there yet" ("It was
///   put in on Jan 1, 2024.", "It comes off the 2023 map and earlier ones.
///   From Jan 1, 2024 nothing changes.") when the place shown is the
///   feature's first and runs past the year, and "No longer there" ("It
///   was taken down on Jan 1, 2023." and `noLongerThereSecondLine`) when
///   nothing comes after it, each with the maps that change, "Change date"
///   inside its limits and its advice;
///
/// then, in every view, "Delete", with "It was a mistake. It goes from
/// every year.", and "Cancel". Each button is at least 48 dp (S05-5 AC7,
/// S05-14 AC7).
///
/// [question] is about the place the view shows, taken when the box opens
/// (D40, design 6.10); null when the view hasn't the feature, and then only
/// "Delete" is offered. For each dated answer not offered with a reason
/// (the feature is already marked removed, the place shown began today,
/// it moved later, …), the line that says so shows in its place, each
/// once, then "To change that, use "Where it's been"." once (S05-13 AC3).
/// [entryDates] are the start dates of the entries that name the feature.
/// It closes with a [RemoveAnswer], or null for "Cancel".
class RemoveFeatureDialog extends StatefulWidget {
  const RemoveFeatureDialog({
    super.key,
    required this.name,
    required this.question,
    required this.entryDates,
  });

  final String name;
  final PlaceQuestion? question;
  final List<DateTime> entryDates;

  @override
  State<RemoveFeatureDialog> createState() => _RemoveFeatureDialogState();
}

class _RemoveFeatureDialogState extends State<RemoveFeatureDialog>
    with SheetAsking<RemoveFeatureDialog> {
  /// [answer]'s offer for the place shown: "It wasn't there yet" only on a
  /// past year; nothing when the view hasn't the feature.
  AnswerOffer _offer(PlaceAnswer answer) {
    final question = widget.question;
    if (question == null) return const NotOffered();
    if (answer == PlaceAnswer.notThereYet && question.pastYear == null) {
      return const NotOffered();
    }
    return offerFor(answer, question);
  }

  /// The dates chosen, by answer.
  final _dates = <PlaceAnswer, DateTime>{};

  /// [answer]'s date: its default (today for "No longer there" on today's
  /// map and on a date, Jan 1 of the year shown on a past year, Jan 1 after
  /// it for "It wasn't there yet"; S05-13) until "Change date" picks
  /// another. An answer not offered never shows or uses it.
  DateTime _date(PlaceAnswer answer) =>
      _dates[answer] ??
      switch (_offer(answer)) {
        Offered(:final defaultDate?) => defaultDate,
        _ => widget.question?.today ?? DateTime.utc(1),
      };

  /// "Change date" for [answer], inside its limits; the day picked is used
  /// only while this box is the route on top (D44).
  Future<void> _changeDate(PlaceAnswer answer) async {
    final offer = _offer(answer);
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

  void _close(RemoveAnswer answer) => Navigator.of(context).pop(answer);

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final pastYear = question?.pastYear;
    final notYet = _offer(PlaceAnswer.notThereYet);
    final noLonger = _offer(PlaceAnswer.noLongerThere);
    final whyNot = whyNotOfferedLines(
      [notYet, noLonger],
      name: widget.name,
      kind: question?.shown.shape?.kind ?? GeometryKind.point,
    );
    final title = RemoveTexts.title(widget.name);
    return AlertDialog(
      scrollable: true,
      title: Text(question == null ? title : changeBoxTitle(question, title)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (question != null && pastYear != null) ...[
            if (notYet.isOffered) ..._notThereYet(question),
            if (noLonger.isOffered) ..._noLongerTherePast(question),
          ] else if (question != null && noLonger.isOffered)
            ..._noLongerThere(question),
          // In place of the answers not offered, above "Delete" (S05-5
          // AC10, S05-14 AC1).
          if (whyNot.isNotEmpty) ...[
            for (final (i, line) in whyNot.indexed)
              Text(line, key: ValueKey('remove-why-not-$i')),
            const SizedBox(height: 24),
          ],
          OutlinedButton(
            key: const ValueKey('remove-delete'),
            style: destructiveOutlinedStyle(context)
                .merge(OutlinedButton.styleFrom(minimumSize: _tall)),
            onPressed: () => _close(const RemoveDelete()),
            child: const Text(RemoveTexts.delete),
          ),
          const SizedBox(height: 4),
          const Text(
            RemoveTexts.deleteLine,
            key: ValueKey('remove-delete-line'),
          ),
        ],
      ),
      actions: const [ChangeBoxCancel()],
    );
  }

  /// "No longer there" on today's map and on a date (S05-5 AC1, S05-14
  /// AC4): its line, on a date the maps that change, "Change date" and the
  /// advice.
  List<Widget> _noLongerThere(PlaceQuestion question) {
    const answer = PlaceAnswer.noLongerThere;
    final date = _date(answer);
    return [
      _primary(
        'remove-no-longer-there',
        RemoveTexts.noLongerThere,
        () => _close(RemoveNoLongerThere(date)),
      ),
      const SizedBox(height: 4),
      Text(
        RemoveTexts.noLongerThereLine(date, today: question.today),
        key: const ValueKey('remove-no-longer-there-line'),
      ),
      // Today's box has no maps line (S05-5's reading 2; design 6.11).
      if (!question.isTodays) ...[
        const SizedBox(height: 4),
        _maps('remove-no-longer-there-maps', question, answer, date),
      ],
      _changeDateButton('remove-change-date', answer),
      ..._advice('remove-no-longer-there-advice', answer, date),
      // Space between the answers, for a gloved finger (as S05-4 AC10's).
      const SizedBox(height: 24),
    ];
  }

  /// A past year's "It wasn't there yet" (S05-14 AC1, AC2): its two lines,
  /// the maps that change, "Change date" and the advice when entries name
  /// the feature before the date. Its second line names the last year whose
  /// map loses the feature, read from the dates (the year shown for Jan 1
  /// after it).
  List<Widget> _notThereYet(PlaceQuestion question) {
    const answer = PlaceAnswer.notThereYet;
    final date = _date(answer);
    final maps = changedDates(question, answer, date: date).maps;
    return [
      _primary(
        'remove-not-there-yet',
        RemoveTexts.notThereYet,
        () => _close(RemoveNotThereYet(date)),
      ),
      const SizedBox(height: 4),
      Text(
        RemoveTexts.notThereYetLine(date),
        key: const ValueKey('remove-not-there-yet-line'),
      ),
      const SizedBox(height: 4),
      Text(
        notThereYetSecondLine(maps.last ?? question.pastYear!, date),
        key: const ValueKey('remove-not-there-yet-sentence'),
      ),
      const SizedBox(height: 4),
      _maps('remove-not-there-yet-maps', question, answer, date),
      _changeDateButton('remove-not-there-yet-change-date', answer),
      ..._advice('remove-not-there-yet-advice', answer, date),
      const SizedBox(height: 24),
    ];
  }

  /// A past year's "No longer there" (S05-14 AC1, AC3, AC8): "It was taken
  /// down on Jan 1, 2023.", the second line that names the first year whose
  /// map changes (`noLongerThereSecondLine`), the maps that change, "Change
  /// date" and the advice.
  List<Widget> _noLongerTherePast(PlaceQuestion question) {
    const answer = PlaceAnswer.noLongerThere;
    final date = _date(answer);
    final maps = changedDates(question, answer, date: date).maps;
    return [
      _primary(
        'remove-no-longer-there',
        RemoveTexts.noLongerThere,
        () => _close(RemoveNoLongerThere(date)),
      ),
      const SizedBox(height: 4),
      Text(
        RemoveTexts.takenDownLine(date),
        key: const ValueKey('remove-no-longer-there-line'),
      ),
      const SizedBox(height: 4),
      Text(
        noLongerThereSecondLine(maps),
        key: const ValueKey('remove-no-longer-there-sentence'),
      ),
      const SizedBox(height: 4),
      _maps('remove-no-longer-there-maps', question, answer, date),
      _changeDateButton('remove-change-date', answer),
      ..._advice('remove-no-longer-there-advice', answer, date),
      const SizedBox(height: 24),
    ];
  }

  /// The maps that change for [answer] from [date] (S05-13 AC5, AC8).
  Widget _maps(
    String key,
    PlaceQuestion question,
    PlaceAnswer answer,
    DateTime date,
  ) => Text(
    mapsThatChangeLine(changedDates(question, answer, date: date).maps),
    key: ValueKey(key),
  );

  /// The advice when entries name the feature on the side of [date] that
  /// [answer] takes it off (S05-13 AC7); nothing with none.
  List<Widget> _advice(String key, PlaceAnswer answer, DateTime date) {
    final advice = entriesOtherSideAdvice(
      answer: answer,
      date: date,
      featureName: widget.name,
      entryDates: widget.entryDates,
    );
    return [if (advice != null) AdviceView(advice, textKey: ValueKey(key))];
  }

  Widget _primary(String key, String label, VoidCallback onPressed) =>
      FilledButton(
        key: ValueKey(key),
        style: FilledButton.styleFrom(minimumSize: _tall),
        onPressed: onPressed,
        child: Text(label),
      );

  Widget _changeDateButton(String key, PlaceAnswer answer) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: ValueKey(key),
      style: TextButton.styleFrom(
        minimumSize: const Size(64, changeBoxButtonHeight),
      ),
      onPressed: () => _changeDate(answer),
      child: const Text(ChangeBoxTexts.changeDate),
    ),
  );

  static const _tall = Size.fromHeight(changeBoxButtonHeight);
}

/// "Put Feeder 4 back on the map?" (S05-5 AC5; design 6.1, "It's back" is
/// its own box in every view, and 6.11): "From today. Earlier dates don't
/// change.", "Change date" (after the "not there" date, up to today), the
/// maps that change, "Cancel" and "Put it back", each at least 48 dp
/// (AC7). [question] is about the place the view shows, followed by "not
/// there" and nothing else (`offerBack`). It closes with the date, or null
/// for "Cancel".
class BackDialog extends StatefulWidget {
  const BackDialog({super.key, required this.name, required this.question});

  final String name;
  final PlaceQuestion question;

  @override
  State<BackDialog> createState() => _BackDialogState();
}

class _BackDialogState extends State<BackDialog> with SheetAsking<BackDialog> {
  AnswerOffer get _offer => offerBack(widget.question);

  /// The date it is back from: today by default, until "Change date".
  late DateTime _date = switch (_offer) {
    Offered(:final defaultDate?) => defaultDate,
    _ => widget.question.today,
  };

  /// "Change date", inside the answer's limits; the day picked is used
  /// only while this box is the route on top (D44).
  Future<void> _changeDate() async {
    final offer = _offer;
    if (offer is! Offered) return;
    final asked = ask();
    final picked = await pickChangeDate(
      context,
      limits: offer.limits!,
      initial: _date,
    );
    if (!asked.still || picked == null) return;
    setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    final offered = _offer.isOffered;
    return AlertDialog(
      scrollable: true,
      title: Text(RemoveTexts.backTitle(widget.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            RemoveTexts.backLine(_date, today: question.today),
            key: const ValueKey('back-line'),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('back-change-date'),
              style: TextButton.styleFrom(
                minimumSize: const Size(64, changeBoxButtonHeight),
              ),
              onPressed: offered ? _changeDate : null,
              child: const Text(ChangeBoxTexts.changeDate),
            ),
          ),
          if (offered)
            Text(
              mapsThatChangeLine(
                changedDates(question, PlaceAnswer.back, date: _date).maps,
              ),
              key: const ValueKey('back-maps'),
            ),
        ],
      ),
      actions: [
        const ChangeBoxCancel(),
        FilledButton(
          key: const ValueKey('back-put'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, changeBoxButtonHeight),
          ),
          onPressed: offered ? () => Navigator.of(context).pop(_date) : null,
          child: const Text(RemoveTexts.putItBack),
        ),
      ],
    );
  }
}
