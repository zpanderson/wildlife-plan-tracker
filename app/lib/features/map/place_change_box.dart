import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/advice.dart';
import '../../core/domain/map/change_box.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placement_checks.dart';
import '../../core/domain/map/placement_texts.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import 'feature_sheet.dart' show featureEntriesProvider;

/// What a "Move" or "Edit shape" box answered (S05-4, S05-10): "Fix
/// position" / "Fix the outline" (also the plain case's "Move"), "It moved"
/// / "It changed" from [date] (today's map), or "It moved later" / "It
/// changed later" on [date] (a past year).
final class ChangeAnswer {
  /// "Fix position" or "Fix the outline": the place shown gets the shape.
  const ChangeAnswer.fix() : answer = PlaceAnswer.fix, date = null;

  /// "It moved" or "It changed": a new place from [date].
  const ChangeAnswer.moved(DateTime this.date) : answer = PlaceAnswer.moved;

  /// "It moved later" or "It changed later" (S05-10 AC2): the place shown
  /// has the shape up to the day before [date] and keeps its own from
  /// [date].
  const ChangeAnswer.movedLater(DateTime this.date)
    : answer = PlaceAnswer.movedLater;

  final PlaceAnswer answer;

  /// The day of the move; null for a fix.
  final DateTime? date;

  @override
  String toString() => 'ChangeAnswer(${answer.name}, $date)';
}

/// The least height of the boxes' buttons (S05-4 AC1, AC9; S05-10 AC9):
/// 48 dp.
const changeBoxButtonHeight = 48.0;

/// The answers of a "Move" or "Edit shape" box (S05-4 AC1 to AC3, AC8;
/// S05-10 AC1, AC2, AC6, AC8, AC12; design 6.1, 6.11), for [question]
/// about feature [featureId] named [name], in the box `changeBoxFor` gives
/// ([fixOnly] for a tool started for a fix):
/// - [ChangeBox.movedOrFix]: "It moved" with "From today. Earlier dates
///   keep the old place." and "Change date", then "Fix position" with "It
///   was always here.";
/// - [ChangeBox.fixOnly]: "Fix position" alone, with the sentence that
///   names the dates of the place shown and the maps that change;
/// - [ChangeBox.pastYear]: "It moved later" when offered, with "It was
///   here until it moved on Jan 1, 2024.", the sentence that names the
///   dates it changes and says later dates don't, the maps that change and
///   "Change date"; then "Fix position" with its sentence and maps; and,
///   when "It moved later" isn't offered, the line that says why, then "To
///   change that, use "Where it's been"." once.
/// - for "Add an earlier place" ([earlierOn], S05-6 AC2), in every view,
///   "It moved later" alone, on the day chosen in "Where it's been", with
///   its line, the sentence that names the dates the new place holds and
///   says later dates don't, and the maps that change: the same write as
///   "It moved later", about the place that was earliest.
///
/// Under each answer, the advice of how many entries from its dates will
/// show the feature at the new place (S05-13 AC7). An answer closes the
/// box's route with its [ChangeAnswer].
class ChangeAnswers extends ConsumerStatefulWidget {
  const ChangeAnswers({
    super.key,
    required this.question,
    required this.featureId,
    required this.name,
    required this.kind,
    this.fixOnly = false,
    this.earlierOn,
  });

  final PlaceQuestion question;
  final String featureId;
  final String name;
  final GeometryKind kind;

  /// The tool was started for a fix, from "Where it's been" (S05-6 AC4,
  /// S05-10 AC8): "Fix position" alone, in every view.
  final bool fixOnly;

  /// The tool was started for "Add an earlier place" (S05-6 AC2), with the
  /// day the feature moved from the earlier place: "It moved later" alone,
  /// on that day, about [question]'s place, the earliest.
  final DateTime? earlierOn;

  @override
  ConsumerState<ChangeAnswers> createState() => _ChangeAnswersState();
}

class _ChangeAnswersState extends ConsumerState<ChangeAnswers>
    with SheetAsking<ChangeAnswers> {
  ChangeBox get _box => changeBoxFor(widget.question, fixOnly: widget.fixOnly);

  /// The answer with a date this box offers: "It moved" on today's map,
  /// "It moved later" on a past year.
  PlaceAnswer get _datedAnswer =>
      _box == ChangeBox.pastYear ? PlaceAnswer.movedLater : PlaceAnswer.moved;

  AnswerOffer get _datedOffer => offerFor(_datedAnswer, widget.question);

  /// The dated answer's date: its default (today for "It moved", Jan 1 of
  /// the next year for "It moved later") until "Change date" picks another.
  late DateTime _date = switch (_datedOffer) {
    Offered(:final defaultDate?) => defaultDate,
    _ => widget.question.today,
  };

  /// "Change date", inside the dated answer's limits (S05-4 AC2: the days
  /// after the place shown began, up to today; S05-10 AC2: from Jan 1 of
  /// the next year to the place's last day, or today). The answer is used
  /// only while this box is the route on top (D44): a box closed meanwhile
  /// (another property, a reminder's "Discard") takes no date.
  Future<void> _changeDate() async {
    final offer = _datedOffer;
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

  /// The advice under [answer] (S05-13 AC7), with the dated answer's date;
  /// null while the entries load and when none is among the dates.
  Advice? _advice(PlaceAnswer answer, List<DateTime>? entryDates) {
    if (entryDates == null) return null;
    return entriesFollowAdvice(
      featureName: widget.name,
      kind: widget.kind,
      dates: changedDates(
        widget.question,
        answer,
        date: answer == PlaceAnswer.fix ? null : _date,
      ),
      entryDates: entryDates,
    );
  }

  void _answer(ChangeAnswer answer) => Navigator.of(context).pop(answer);

  void _fix() => _answer(const ChangeAnswer.fix());

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(featureEntriesProvider(widget.featureId)).value;
    final entryDates = entries == null
        ? null
        : [for (final entry in entries) entry.startDate];
    if (widget.earlierOn case final date?) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _earlier(date, entryDates),
      );
    }
    final box = _box;
    final fixAdvice = _advice(PlaceAnswer.fix, entryDates);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...switch (box) {
          ChangeBox.movedOrFix => _movedOrFix(entryDates),
          ChangeBox.pastYear => _pastYear(entryDates),
          ChangeBox.fixOnly || ChangeBox.plain => _fixOnly(),
        },
        if (fixAdvice != null)
          AdviceView(fixAdvice, textKey: const ValueKey('change-fix-advice')),
        if (box == ChangeBox.pastYear) ..._whyNotLines(),
      ],
    );
  }

  /// Today's two answers (S05-4 AC1 to AC3): "It moved" with its line,
  /// "Change date" and advice, then "Fix position" with "It was always
  /// here." (its advice follows in [build]).
  List<Widget> _movedOrFix(List<DateTime>? entryDates) {
    final kind = widget.kind;
    final movedAdvice = _advice(PlaceAnswer.moved, entryDates);
    return [
      FilledButton(
        key: const ValueKey('change-moved'),
        style: FilledButton.styleFrom(minimumSize: _tall),
        onPressed: () => _answer(ChangeAnswer.moved(_date)),
        child: Text(ChangeBoxTexts.moved(kind)),
      ),
      const SizedBox(height: 4),
      Text(
        ChangeBoxTexts.movedLine(
          _date,
          today: widget.question.today,
          kind: kind,
        ),
        key: const ValueKey('change-moved-line'),
      ),
      _changeDateButton(),
      if (movedAdvice != null)
        AdviceView(movedAdvice, textKey: const ValueKey('change-moved-advice')),
      // Space between the two answers, for a gloved finger (AC10).
      const SizedBox(height: 24),
      OutlinedButton(
        key: const ValueKey('change-fix'),
        style: OutlinedButton.styleFrom(minimumSize: _tall),
        onPressed: _fix,
        child: Text(ChangeBoxTexts.fix(kind)),
      ),
      const SizedBox(height: 4),
      Text(
        ChangeBoxTexts.fixLine(kind),
        key: const ValueKey('change-fix-line'),
      ),
    ];
  }

  /// "Fix position" alone (S05-4 AC8, S05-10 AC8): the sentence that names
  /// the dates of the place shown, the maps that change, and the button.
  List<Widget> _fixOnly() => [
    ..._fixLines(),
    const SizedBox(height: 16),
    FilledButton(
      key: const ValueKey('change-fix'),
      style: FilledButton.styleFrom(minimumSize: _tall),
      onPressed: _fix,
      child: Text(ChangeBoxTexts.fix(widget.kind)),
    ),
  ];

  /// A past year's answers (S05-10 AC1, AC2, AC6): "It moved later" when
  /// offered, with its line, the sentence that names the dates it changes
  /// and says later dates don't, the maps that change, "Change date" and
  /// its advice; then "Fix position" with its sentence and maps (its advice
  /// follows in [build]).
  List<Widget> _pastYear(List<DateTime>? entryDates) {
    final kind = widget.kind;
    final laterDates = _datedOffer.isOffered
        ? changedDates(widget.question, PlaceAnswer.movedLater, date: _date)
        : null;
    final laterAdvice = laterDates == null
        ? null
        : _advice(PlaceAnswer.movedLater, entryDates);
    final fixLabel = Text(ChangeBoxTexts.fix(kind));
    return [
      if (laterDates != null) ...[
        FilledButton(
          key: const ValueKey('change-moved-later'),
          style: FilledButton.styleFrom(minimumSize: _tall),
          onPressed: () => _answer(ChangeAnswer.movedLater(_date)),
          child: Text(ChangeBoxTexts.movedLater(kind)),
        ),
        const SizedBox(height: 4),
        Text(
          ChangeBoxTexts.movedLaterLine(_date, kind: kind),
          key: const ValueKey('change-moved-later-line'),
        ),
        const SizedBox(height: 4),
        Text(
          laterUnchangedSentence(_subject, laterDates, from: _date),
          key: const ValueKey('change-moved-later-sentence'),
        ),
        const SizedBox(height: 4),
        Text(
          mapsThatChangeLine(laterDates.maps),
          key: const ValueKey('change-moved-later-maps'),
        ),
        _changeDateButton(),
        if (laterAdvice != null)
          AdviceView(
            laterAdvice,
            textKey: const ValueKey('change-moved-later-advice'),
          ),
        // Space between the two answers, for a gloved finger (S05-4 AC10).
        const SizedBox(height: 24),
        OutlinedButton(
          key: const ValueKey('change-fix'),
          style: OutlinedButton.styleFrom(minimumSize: _tall),
          onPressed: _fix,
          child: fixLabel,
        ),
      ] else
        FilledButton(
          key: const ValueKey('change-fix'),
          style: FilledButton.styleFrom(minimumSize: _tall),
          onPressed: _fix,
          child: fixLabel,
        ),
      const SizedBox(height: 4),
      ..._fixLines(),
    ];
  }

  /// "Add an earlier place" (S05-6 AC2): "It moved later" (or "It changed
  /// later") alone on [date], the day chosen in "Where it's been", with
  /// "It was here until it moved on Jun 14, 2022.", "This changes where
  /// Feeder 4 was up to Jun 13, 2022. From Jun 14, 2022 nothing changes.",
  /// the maps that change and the advice, as S05-10's past year words them.
  /// The day was chosen in the list, so there is no "Change date".
  List<Widget> _earlier(DateTime date, List<DateTime>? entryDates) {
    final kind = widget.kind;
    final dates = changedDates(
      widget.question,
      PlaceAnswer.movedLater,
      date: date,
    );
    final advice = entryDates == null
        ? null
        : entriesFollowAdvice(
            featureName: widget.name,
            kind: kind,
            dates: dates,
            entryDates: entryDates,
          );
    return [
      FilledButton(
        key: const ValueKey('change-moved-later'),
        style: FilledButton.styleFrom(minimumSize: _tall),
        onPressed: () => _answer(ChangeAnswer.movedLater(date)),
        child: Text(ChangeBoxTexts.movedLater(kind)),
      ),
      const SizedBox(height: 4),
      Text(
        ChangeBoxTexts.movedLaterLine(date, kind: kind),
        key: const ValueKey('change-moved-later-line'),
      ),
      const SizedBox(height: 4),
      Text(
        laterUnchangedSentence(_subject, dates, from: date),
        key: const ValueKey('change-moved-later-sentence'),
      ),
      const SizedBox(height: 4),
      Text(
        mapsThatChangeLine(dates.maps),
        key: const ValueKey('change-moved-later-maps'),
      ),
      if (advice != null)
        AdviceView(
          advice,
          textKey: const ValueKey('change-moved-later-advice'),
        ),
    ];
  }

  /// The sentence that names the dates of the place shown, "This changes
  /// where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.", and the maps
  /// that change (S05-13 AC8).
  List<Widget> _fixLines() {
    final dates = changedDates(widget.question, PlaceAnswer.fix);
    return [
      Text(
        changesSentence(_subject, dates),
        key: const ValueKey('change-fix-sentence'),
      ),
      const SizedBox(height: 4),
      Text(
        mapsThatChangeLine(dates.maps),
        key: const ValueKey('change-fix-maps'),
      ),
    ];
  }

  /// On a past year, the line that says why "It moved later" isn't
  /// offered, then "To change that, use "Where it's been"." once (S05-10
  /// AC2, AC12; S05-13 AC3); none when it is offered or has no line.
  List<Widget> _whyNotLines() {
    final lines = whyNotOfferedLines(
      [_datedOffer],
      name: widget.name,
      kind: widget.kind,
    );
    if (lines.isEmpty) return const [];
    return [
      const SizedBox(height: 16),
      for (final (i, line) in lines.indexed)
        Text(line, key: ValueKey('change-why-not-$i')),
    ];
  }

  Widget _changeDateButton() => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton(
      key: const ValueKey('change-date'),
      style: TextButton.styleFrom(
        minimumSize: const Size(64, changeBoxButtonHeight),
      ),
      onPressed: _changeDate,
      child: const Text(ChangeBoxTexts.changeDate),
    ),
  );

  FeatureSubject get _subject => FeatureSubject(widget.name, widget.kind);

  static const _tall = Size.fromHeight(changeBoxButtonHeight);
}

/// What "Move Feeder 4 here?" closes with when the user cancels it:
/// "Cancel", Back or a tap outside (D05-6). A box closed from outside,
/// by a reminder's `closeRootPopups`, closes with null instead, so the
/// move keeps its drag (S05-20 AC4), as Save's box keeps an edit's moves.
enum MoveBoxClosed {
  /// The user canceled: the point goes back and moving goes on.
  canceled,
}

/// The boxes' "Cancel", at least 48 dp high: closes with [result] (no
/// answer).
class ChangeBoxCancel extends StatelessWidget {
  const ChangeBoxCancel({super.key, this.result});

  /// What the box closes with: [MoveBoxClosed.canceled] for "Move"'s box,
  /// null for Save's.
  final Object? result;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(64, changeBoxButtonHeight),
    ),
    onPressed: () => Navigator.of(context).pop(result),
    child: const Text(ChangeBoxTexts.cancel),
  );
}

/// "Edit shape"'s Save box (S05-4 AC3, AC9; S05-10 AC6, AC8; S05-6 AC2,
/// AC4; design 6.11): "Save the new shape of Food plot 2?" ("Change the
/// 2023 map?" on a past year, but for "Add an earlier place") with the answers of [ChangeAnswers] and "Cancel", which
/// goes back to the edit with its moves (S05-4 AC7). It closes with the
/// [ChangeAnswer], or null.
class ShapeChangeDialog extends StatelessWidget {
  const ShapeChangeDialog({
    super.key,
    required this.name,
    required this.featureId,
    required this.kind,
    required this.question,
    this.fixOnly = false,
    this.earlierOn,
  });

  final String name;
  final String featureId;
  final GeometryKind kind;
  final PlaceQuestion question;

  /// The edit was started for a fix, from "Where it's been" (S05-6 AC4).
  final bool fixOnly;

  /// The edit was started for "Add an earlier place", with the day it
  /// changed from the earlier shape (S05-6 AC2): the tool's own title in
  /// every view, since the year shown may not be among the maps that
  /// change, and "It changed later" alone.
  final DateTime? earlierOn;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(
      earlierOn == null
          ? changeBoxTitle(question, saveShapeTitle(name))
          : saveShapeTitle(name),
    ),
    content: ChangeAnswers(
      question: question,
      featureId: featureId,
      name: name,
      kind: kind,
      fixOnly: fixOnly,
      earlierOn: earlierOn,
    ),
    actions: const [ChangeBoxCancel()],
  );
}
