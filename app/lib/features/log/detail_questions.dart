import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/data/entry_service.dart' show DetailChanges;
import '../../core/domain/details/detail_values.dart';
import '../../core/domain/details/entry_answers.dart';
import '../../core/domain/details/entry_marks.dart';
import '../../core/domain/details/last_time.dart';
import '../../core/domain/details/work_details.dart';
import '../../core/widgets/action_bar.dart';
import 'entry_providers.dart';

/// The most options a question shows as chips; with more, a row opens them
/// as a checklist (S10-4; log details design 6.7).
const maxDetailChips = 6;

/// The most lines a field's help, or the error in its place, takes (S11-4):
/// enough for the files' longest at 2.0x text on a 320 dp phone.
const fieldHelpMaxLines = 20;

/// The style of help that isn't a field's own: that of a field's.
TextStyle? _helpStyle(ThemeData theme) => theme.textTheme.bodySmall?.copyWith(
  color: theme.colorScheme.onSurfaceVariant,
);

/// The words on Log work's questions (S10-4) that aren't the file's.
abstract final class DetailQuestionTexts {
  /// The row of a question with a checklist, not answered yet.
  static const chooseAny = 'Choose any that apply';
  static const chooseOne = 'Choose one';

  /// Fills the questions in from last time (S11-2).
  static const useThese = 'Use these';

  /// Closes the checklist.
  static const done = 'Done';
}

/// The answers on a Log work form (S10-4; D84, D88): the questions of its
/// practice's [set], what each held as the form opened and what it holds
/// now. The form owns one, asks its questions through [DetailQuestionsView]
/// and saves [changes] with the entry. It notifies when an option is chosen,
/// which may reveal or hide a question, and when the user types, which may
/// make or mend an error under "More details".
///
/// Answers to questions the form doesn't ask are never written, so those of
/// another set stay as they are stored (D16, D41).
class DetailAnswersController extends ChangeNotifier {
  DetailAnswersController({
    required this.set,
    Map<String, String> opened = const {},
  }) : opened = Map.unmodifiable(opened) {
    for (final question in set?.questions ?? const <DetailQuestion>[]) {
      final stored = opened[question.detailKey];
      switch (question.kind) {
        case DetailKind.text || DetailKind.number:
          _texts[question] = TextEditingController(
            text: detailFieldText(question, stored),
          );
        case DetailKind.yesNo || DetailKind.choice || DetailKind.choices:
          _chosen[question] = stored;
        case null:
          // Of a kind this build doesn't know: not asked (D16).
          break;
      }
    }
  }

  /// What the practice's work is asked; null for a practice with no set and
  /// for unplanned work, whose form asks nothing.
  final DetailSet? set;

  /// The entry's stored answers as the form opened, by detail key.
  final Map<String, String> opened;

  final _texts = <DetailQuestion, TextEditingController>{};

  /// The stored value of each question answered with options.
  final _chosen = <DetailQuestion, String?>{};

  TextEditingController textOf(DetailQuestion question) => _texts[question]!;

  /// The options of [question] chosen now, as stored.
  String? chosenOf(DetailQuestion question) => _chosen[question];

  void choose(DetailQuestion question, String option, {required bool chosen}) {
    _chosen[question] = chosenDetail(
      question,
      stored: _chosen[question],
      option: option,
      chosen: chosen,
    );
    notifyListeners();
  }

  /// The user typed in a question's field.
  void typed() => notifyListeners();

  /// Every answer now, those of hidden questions and those the form doesn't
  /// ask included.
  Map<String, String> get _answers {
    final answers = {...opened};
    void put(DetailQuestion question, String? value) {
      if (value == null) {
        answers.remove(question.detailKey);
      } else {
        answers[question.detailKey] = value;
      }
    }

    _chosen.forEach(put);
    for (final MapEntry(key: question, value: field) in _texts.entries) {
      put(
        question,
        typedDetail(
          question,
          stored: opened[question.detailKey],
          typed: field.text,
        ),
      );
    }
    return answers;
  }

  /// Whether the entry has an answer, this build's to read or not; one that
  /// Save would clear is none.
  bool get hasAnswer {
    final set = this.set;
    final answers = _answers;
    return (set == null ? answers : answersToSave(set, answers)).keys.any(
      (key) => !isEntryMark(key),
    );
  }

  /// "Use these" (S11-2): every question holds what [values] says, as
  /// stored, and nothing else. For a form with no answer of its own.
  void fill(Map<String, String> values) {
    for (final question in _chosen.keys) {
      _chosen[question] = values[question.detailKey];
    }
    for (final MapEntry(key: question, value: field) in _texts.entries) {
      field.text = detailFieldText(question, values[question.detailKey]);
    }
    notifyListeners();
  }

  /// The questions that show at [place] now, top to bottom, each followed
  /// by those its options reveal (design 6.7).
  List<DetailQuestion> shownAt(DetailAsk place) {
    final set = this.set;
    if (set == null) return const [];
    final shown = shownQuestions(set, _answers);
    Iterable<DetailQuestion> withRevealed(DetailQuestion question) => [
      question,
      for (final other in shown)
        if (other.showWhen?.question == question.key) ...withRevealed(other),
    ];
    return [
      for (final question in shown)
        if (question.showWhen == null && question.ask == place)
          ...withRevealed(question),
    ];
  }

  /// Whether a question under "More details" holds an answer, which opens
  /// it.
  bool get foldedHaveValue {
    final answers = _answers;
    return shownAt(DetailAsk.more).any(
      (question) => isDetailAnswered(question, answers[question.detailKey]),
    );
  }

  /// Whether a question under "More details" has an error, which keeps it
  /// open.
  bool get foldedHaveError => shownAt(DetailAsk.more).any(
    (question) => switch (_texts[question]) {
      final field? => detailInputError(question, field.text) != null,
      null => false,
    },
  );

  /// The raw inputs for the form's session (D42): the questions that show
  /// (what a hidden one holds isn't saved), texts as typed.
  List<Object?> get inputs => [
    for (final place in DetailAsk.values)
      for (final question in shownAt(place))
        [question.detailKey, _texts[question] ?? _chosen[question]],
  ];

  /// What Save writes with the entry: the answers of the questions the form
  /// asks, those that no longer show cleared ([answersToSave]).
  DetailChanges get changes {
    final set = this.set;
    if (set == null) return DetailChanges.none;
    final kept = answersToSave(set, _answers);
    final asked = [..._texts.keys, ..._chosen.keys];
    return DetailChanges(
      opened: opened,
      now: {
        for (final question in asked)
          question.detailKey: kept[question.detailKey],
      },
      kinds: {for (final question in asked) question.detailKey: question.kind!},
    );
  }

  @override
  void dispose() {
    for (final field in _texts.values) {
      field.dispose();
    }
    super.dispose();
  }
}

/// "Same as Apr 20, 2025? Milo" with "Use these" (S11-2; design 6.7), above
/// the first question: what the practice's entry before this one says. It
/// shows only while this entry has no answer, and fills nothing until
/// tapped; [onUse] then has the form fill it in.
class LastTimeOffer extends ConsumerWidget {
  const LastTimeOffer({
    super.key,
    required this.answers,
    required this.propertyId,
    required this.practiceKey,
    required this.date,
    this.entryId,
    this.createdAt,
    required this.onUse,
  });

  final DetailAnswersController answers;
  final String propertyId;

  /// Null for unplanned work, which has no last time.
  final String? practiceKey;

  /// The entry's date as the form has it now.
  final DateTime date;

  /// The edited entry's id and when it was logged; null for new work.
  final String? entryId;
  final DateTime? createdAt;
  final void Function(LastTime last) onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final set = answers.set;
    final practiceKey = this.practiceKey;
    if (set == null || set.questions.isEmpty || practiceKey == null) {
      return const SizedBox.shrink();
    }
    final work = ref
        .watch(
          answeredWorkProvider((
            propertyId: propertyId,
            practiceKey: practiceKey,
          )),
        )
        .value;
    final last = work == null
        ? null
        : lastTime(
            set,
            work,
            date: date,
            entryId: entryId,
            createdAt: createdAt,
          );
    if (last == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: answers,
      builder: (context, _) {
        if (answers.hasAnswer) return const SizedBox.shrink();
        // The button is beside the words when both fit, else under them.
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s),
          child: Wrap(
            key: const ValueKey('last-time'),
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s,
            children: [
              Text(last.text, style: Theme.of(context).secondaryText),
              TextButton(
                key: const ValueKey('last-time-use'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpace.minTarget,
                    AppSpace.minTarget,
                  ),
                ),
                onPressed: () => onUse(last),
                child: const Text(DetailQuestionTexts.useThese),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The questions of [answers] at [place] (S10-4; design 6.7): under the
/// amount, or first under "More details". Nothing when there are none.
/// Nothing here is required; only a value's own shape is checked (6.10).
class DetailQuestionsView extends StatelessWidget {
  const DetailQuestionsView({
    super.key,
    required this.answers,
    required this.place,
  });

  final DetailAnswersController answers;
  final DetailAsk place;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: answers,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final question in answers.shownAt(place))
          Padding(
            key: ValueKey('detail-${question.detailKey}'),
            padding: const EdgeInsets.only(bottom: AppSpace.l),
            child: _QuestionView(answers: answers, question: question),
          ),
      ],
    ),
  );
}

/// One question: its words, then its field, its chips or the row that opens
/// its checklist. The words are above the control for every kind, so a long
/// question wraps rather than being cut in a field's border. Its help, if
/// it has any, is under the control (S11-4).
class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.answers, required this.question});

  final DetailAnswersController answers;
  final DetailQuestion question;

  @override
  Widget build(BuildContext context) {
    final help = question.help;
    final asChips = switch (question.kind) {
      DetailKind.yesNo ||
      DetailKind.choice ||
      DetailKind.choices => question.options.length <= maxDetailChips,
      DetailKind.text || DetailKind.number || null => false,
    };
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.labelGap),
          child: Text(
            question.label,
            style: Theme.of(context).labelText,
            // Chips' help is heard with the question, before them.
            semanticsLabel: asChips && help != null
                ? '${question.label}\n$help'
                : null,
          ),
        ),
        switch (question.kind) {
          DetailKind.text || DetailKind.number || null => _field(),
          _ when !asChips => _row(context),
          _ => _chips(),
        },
        if (asChips && help != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: ExcludeSemantics(
              child: Text(help, style: _helpStyle(Theme.of(context))),
            ),
          ),
      ],
    );
    // Chips are each their own button under the question. A screen reader
    // hears the question with its field or its row, and the help too.
    return asChips ? content : MergeSemantics(child: content);
  }

  Widget _field() {
    final isNumber = question.kind == DetailKind.number;
    return TextFormField(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      controller: answers.textOf(question),
      decoration: InputDecoration(
        hintText: question.hint,
        helperText: question.help,
        helperMaxLines: fieldHelpMaxLines,
        border: const OutlineInputBorder(),
        errorMaxLines: fieldHelpMaxLines,
      ),
      validator: (text) => detailInputError(question, text ?? ''),
      onChanged: (_) => answers.typed(),
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      minLines: 1,
      maxLines: isNumber ? 1 : 4,
      textCapitalization: isNumber
          ? TextCapitalization.none
          : TextCapitalization.sentences,
    );
  }

  Widget _chips() {
    final chosen = chosenOptions(question, answers.chosenOf(question));
    return Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.xs,
      children: [
        for (final option in question.options)
          _chip(option, chosen.contains(option)),
      ],
    );
  }

  Widget _chip(DetailOption option, bool selected) {
    final key = ValueKey('detail-${question.detailKey}-${option.key}');
    // Long options wrap in large text rather than being cut. The check is
    // in the label: the chip's own is as large as the label's lines are
    // high, so it would squeeze one that wraps.
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected) ...[
          const Icon(Icons.check, size: 18),
          const SizedBox(width: AppSpace.s),
        ],
        Flexible(child: Text(option.label, softWrap: true, maxLines: 12)),
      ],
    );
    void choose(bool chosen) =>
        answers.choose(question, option.key, chosen: chosen);
    return question.kind == DetailKind.choices
        ? FilterChip(
            key: key,
            label: label,
            selected: selected,
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: choose,
          )
        : ChoiceChip(
            key: key,
            label: label,
            selected: selected,
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            // Tapping the chosen one again leaves none.
            onSelected: choose,
          );
  }

  Widget _row(BuildContext context) {
    final text = detailAnswerText(question, answers.chosenOf(question));
    final theme = Theme.of(context);
    return InkWell(
      key: ValueKey('detail-${question.detailKey}-row'),
      onTap: () => unawaited(
        showDetailChecklist(context, answers: answers, question: question),
      ),
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          helperText: question.help,
          helperMaxLines: fieldHelpMaxLines,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.chevron_right),
        ),
        child: Text(
          text ?? _unanswered(question),
          style: text == null
              ? theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : null,
        ),
      ),
    );
  }

  static String _unanswered(DetailQuestion question) =>
      question.kind == DetailKind.choices
      ? DetailQuestionTexts.chooseAny
      : DetailQuestionTexts.chooseOne;
}

/// Opens [question]'s options as a checklist (S10-4). Each tap is the
/// form's at once, so closing the sheet any way keeps it.
Future<void> showDetailChecklist(
  BuildContext context, {
  required DetailAnswersController answers,
  required DetailQuestion question,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => DetailChecklistSheet(answers: answers, question: question),
);

/// The checklist: the question, a row an option, and "Done".
class DetailChecklistSheet extends StatelessWidget {
  const DetailChecklistSheet({
    super.key,
    required this.answers,
    required this.question,
  });

  final DetailAnswersController answers;
  final DetailQuestion question;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ListenableBuilder(
            listenable: answers,
            builder: (context, _) {
              final chosen = chosenOptions(
                question,
                answers.chosenOf(question),
              );
              // A column: the options are few, and all stay built.
              return SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpace.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.xl,
                        0,
                        AppSpace.xl,
                        AppSpace.s,
                      ),
                      child: Text(
                        question.label,
                        style: Theme.of(context).screenTitleText,
                      ),
                    ),
                    // Here too (S11-4): it explains the options' words.
                    if (question.help case final help?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.xl,
                          0,
                          AppSpace.xl,
                          AppSpace.s,
                        ),
                        child: Text(help, style: _helpStyle(Theme.of(context))),
                      ),
                    for (final option in question.options)
                      CheckboxListTile(
                        key: ValueKey(
                          'detail-${question.detailKey}-${option.key}',
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.xl,
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        checkboxShape: question.kind == DetailKind.choices
                            ? null
                            : const CircleBorder(),
                        title: Text(option.label),
                        value: chosen.contains(option),
                        onChanged: (checked) => answers.choose(
                          question,
                          option.key,
                          chosen: checked ?? false,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        BottomActionBar(
          buttonKey: const ValueKey('detail-checklist-done'),
          label: DetailQuestionTexts.done,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
