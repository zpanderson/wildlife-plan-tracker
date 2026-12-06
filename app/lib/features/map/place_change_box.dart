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

/// What today's "Move" or "Edit shape" box answered (S05-4): "Fix
/// position" / "Fix the outline" (also the plain case's "Move"), or "It
/// moved" / "It changed" from [date].
final class ChangeAnswer {
  /// "Fix position" or "Fix the outline": the place shown gets the shape.
  const ChangeAnswer.fix() : answer = PlaceAnswer.fix, date = null;

  /// "It moved" or "It changed": a new place from [date].
  const ChangeAnswer.moved(DateTime this.date) : answer = PlaceAnswer.moved;

  final PlaceAnswer answer;

  /// The day the new place begins; null for a fix.
  final DateTime? date;

  @override
  String toString() => 'ChangeAnswer(${answer.name}, $date)';
}

/// The least height of the boxes' buttons (S05-4 AC1, AC9): 48 dp.
const changeBoxButtonHeight = 48.0;

/// The answers of today's "Move" and "Edit shape" boxes (S05-4 AC1 to
/// AC3, AC8; design 6.1, 6.11), for [question] about feature [featureId]
/// named [name]:
/// - [TodaysChangeBox.movedOrFix]: "It moved" with "From today. Earlier
///   dates keep the old place." and "Change date", then "Fix position"
///   with "It was always here.";
/// - [TodaysChangeBox.fixOnly]: "Fix position" alone, with the sentence
///   that names the dates of the place shown and the maps that change.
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
  });

  final PlaceQuestion question;
  final String featureId;
  final String name;
  final GeometryKind kind;

  @override
  ConsumerState<ChangeAnswers> createState() => _ChangeAnswersState();
}

class _ChangeAnswersState extends ConsumerState<ChangeAnswers>
    with SheetAsking<ChangeAnswers> {
  /// "It moved"'s date: today until "Change date" picks another.
  late DateTime _date = widget.question.today;

  AnswerOffer get _movedOffer => offerMoved(widget.question);

  /// "Change date": the days after the place shown began, up to today
  /// (S05-4 AC2). The answer is used only while this box is the route on
  /// top (D44): a box closed meanwhile (another property, a reminder's
  /// "Discard") takes no date.
  Future<void> _changeDate() async {
    final offer = _movedOffer;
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

  /// The advice under [answer] (S05-13 AC7), with "It moved"'s date; null
  /// while the entries load and when none is among the dates.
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

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(featureEntriesProvider(widget.featureId)).value;
    final entryDates = entries == null
        ? null
        : [for (final entry in entries) entry.startDate];
    final kind = widget.kind;
    final twoAnswers =
        todaysChangeBox(widget.question) == TodaysChangeBox.movedOrFix;
    final movedAdvice = twoAnswers
        ? _advice(PlaceAnswer.moved, entryDates)
        : null;
    final fixAdvice = _advice(PlaceAnswer.fix, entryDates);
    final fixDates = changedDates(widget.question, PlaceAnswer.fix);
    final fixLabel = Text(ChangeBoxTexts.fix(kind));
    const tall = Size.fromHeight(changeBoxButtonHeight);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (twoAnswers) ...[
          FilledButton(
            key: const ValueKey('change-moved'),
            style: FilledButton.styleFrom(minimumSize: tall),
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
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('change-date'),
              style: TextButton.styleFrom(
                minimumSize: const Size(64, changeBoxButtonHeight),
              ),
              onPressed: _changeDate,
              child: const Text(ChangeBoxTexts.changeDate),
            ),
          ),
          if (movedAdvice != null)
            AdviceView(
              movedAdvice,
              textKey: const ValueKey('change-moved-advice'),
            ),
          // Space between the two answers, for a gloved finger (AC10).
          const SizedBox(height: 24),
          OutlinedButton(
            key: const ValueKey('change-fix'),
            style: OutlinedButton.styleFrom(minimumSize: tall),
            onPressed: () => _answer(const ChangeAnswer.fix()),
            child: fixLabel,
          ),
          const SizedBox(height: 4),
          Text(
            ChangeBoxTexts.fixLine(kind),
            key: const ValueKey('change-fix-line'),
          ),
        ] else ...[
          Text(
            changesSentence(FeatureSubject(widget.name, kind), fixDates),
            key: const ValueKey('change-fix-sentence'),
          ),
          const SizedBox(height: 4),
          Text(
            mapsThatChangeLine(fixDates.maps),
            key: const ValueKey('change-fix-maps'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('change-fix'),
            style: FilledButton.styleFrom(minimumSize: tall),
            onPressed: () => _answer(const ChangeAnswer.fix()),
            child: fixLabel,
          ),
        ],
        if (fixAdvice != null)
          AdviceView(fixAdvice, textKey: const ValueKey('change-fix-advice')),
      ],
    );
  }
}

/// The boxes' "Cancel", at least 48 dp high: closes with no answer.
class ChangeBoxCancel extends StatelessWidget {
  const ChangeBoxCancel({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(64, changeBoxButtonHeight),
    ),
    onPressed: () => Navigator.of(context).pop(),
    child: const Text(ChangeBoxTexts.cancel),
  );
}

/// "Edit shape"'s Save box on today's map (S05-4 AC3, AC9; design 6.11):
/// "Save the new shape of Food plot 2?" with "It changed" or "Fix the
/// outline" ([ChangeAnswers]) and "Cancel", which goes back to the edit
/// with its moves (AC7). It closes with the [ChangeAnswer], or null.
class ShapeChangeDialog extends StatelessWidget {
  const ShapeChangeDialog({
    super.key,
    required this.name,
    required this.featureId,
    required this.kind,
    required this.question,
  });

  final String name;
  final String featureId;
  final GeometryKind kind;
  final PlaceQuestion question;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(saveShapeTitle(name)),
    content: ChangeAnswers(
      question: question,
      featureId: featureId,
      name: name,
      kind: kind,
    ),
    actions: const [ChangeBoxCancel()],
  );
}
