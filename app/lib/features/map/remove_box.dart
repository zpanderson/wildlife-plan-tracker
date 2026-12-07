import 'package:material_ui/material_ui.dart';

import '../../core/domain/map/change_box.dart' show ChangeBoxTexts;
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placement_checks.dart';
import '../../core/domain/map/placement_texts.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import 'place_change_box.dart' show ChangeBoxCancel, changeBoxButtonHeight;

/// What "Remove Feeder 4?" answered (S05-5 AC1): "No longer there" from a
/// date, or "Delete", which then asks today's "Delete Feeder 4?".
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

/// "Delete": the box closes and today's dialog asks (design 6.1, "Delete"
/// still asks twice).
final class RemoveDelete extends RemoveAnswer {
  const RemoveDelete();

  @override
  String toString() => 'RemoveDelete()';
}

/// "Remove Feeder 4?" on today's map (S05-5 AC1, AC2; design 6.1, 6.11;
/// O49 question 5, D38): "No longer there", with "From today. It stays on
/// earlier years' maps with its entries and photos.", "Change date" (after
/// the place shown began, up to today) and the advice when entries name
/// the feature on or after the date; then "Delete", with "It was a
/// mistake. It goes from every year."; and "Cancel". Each button is at
/// least 48 dp (AC7).
///
/// [question] is about the place the view shows, taken when the box opens
/// (D40, design 6.10); null when the view hasn't the feature, and then only
/// "Delete" is offered. When "No longer there" isn't offered with a reason
/// (the feature is already marked removed, or the place shown began today,
/// S05-5 AC10), the line that says so shows in its place (S05-13 AC3).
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
  AnswerOffer get _offer => switch (widget.question) {
    final question? => offerNoLongerThere(question),
    null => const NotOffered(),
  };

  /// "No longer there"'s date: today by default (S05-13), until "Change
  /// date" picks another. When it isn't offered the date is never shown
  /// or used.
  late DateTime _date = switch (_offer) {
    Offered(:final defaultDate?) => defaultDate,
    _ => widget.question?.today ?? DateTime.utc(1),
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
    final offer = _offer;
    final advice = offer.isOffered
        ? entriesOtherSideAdvice(
            answer: PlaceAnswer.noLongerThere,
            date: _date,
            featureName: widget.name,
            entryDates: widget.entryDates,
          )
        : null;
    final whyNot = whyNotOfferedLines(
      [offer],
      name: widget.name,
      kind: question?.shown.shape?.kind ?? GeometryKind.point,
    );
    return AlertDialog(
      scrollable: true,
      title: Text(RemoveTexts.title(widget.name)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (question != null && offer.isOffered) ...[
            FilledButton(
              key: const ValueKey('remove-no-longer-there'),
              style: FilledButton.styleFrom(minimumSize: _tall),
              onPressed: () =>
                  Navigator.of(context).pop(RemoveNoLongerThere(_date)),
              child: const Text(RemoveTexts.noLongerThere),
            ),
            const SizedBox(height: 4),
            Text(
              RemoveTexts.noLongerThereLine(_date, today: question.today),
              key: const ValueKey('remove-no-longer-there-line'),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('remove-change-date'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(64, changeBoxButtonHeight),
                ),
                onPressed: _changeDate,
                child: const Text(ChangeBoxTexts.changeDate),
              ),
            ),
            if (advice != null)
              AdviceView(
                advice,
                textKey: const ValueKey('remove-no-longer-there-advice'),
              ),
            // Space between the two answers, for a gloved finger (as
            // S05-4 AC10's).
            const SizedBox(height: 24),
          ] else if (whyNot.isNotEmpty) ...[
            for (final (i, line) in whyNot.indexed)
              Text(line, key: ValueKey('remove-why-not-$i')),
            const SizedBox(height: 24),
          ],
          OutlinedButton(
            key: const ValueKey('remove-delete'),
            style: OutlinedButton.styleFrom(minimumSize: _tall),
            onPressed: () => Navigator.of(context).pop(const RemoveDelete()),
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
