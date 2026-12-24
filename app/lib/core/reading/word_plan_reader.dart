import 'package:path/path.dart' as p;

import '../domain/plan_reading/plan_answers.dart';
import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/word_fields.dart';
import 'plan_reader.dart';

/// Reads a plan typed into TPWD's Word form, from its form fields (S14-2 to
/// S14-4; plan-reading design 6.4).
class WordPlanReader implements PlanReader {
  const WordPlanReader({
    required this.form,
    required this.lists,
    required this.today,
    required this.readFile,
  });

  /// TPWD's form and the lists, loaded once a Word file with fields needs
  /// them.
  final Future<PlanForm> Function() form;
  final Future<PlanLists> Function() lists;
  final DateTime Function() today;

  /// `readWordFile`, but in tests.
  final Future<WordReading> Function(String path) readFile;

  @override
  bool reads(PlanSourceFile file) =>
      const {'.doc', '.docx'}.contains(p.extension(file.name).toLowerCase());

  @override
  Future<PlanReading> read(PlanSourceFile file) async {
    try {
      return switch (await readFile(file.path)) {
        final WordFieldsRead fields => readPlan(
          await form(),
          PlanAnswers.word(fields),
          lists: await lists(),
          today: today(),
        ),
        WordNotRead(:final reason) => PlanReading.notRead(_outcome(reason)),
      };
    } on Object {
      // The form or a list couldn't be loaded.
      return const PlanReading.notRead(PlanReadOutcome.unreadable);
    }
  }

  static PlanReadOutcome _outcome(WordNotReadReason reason) => switch (reason) {
    WordNotReadReason.unreadable ||
    WordNotReadReason.damaged ||
    WordNotReadReason.password ||
    WordNotReadReason.tooLarge => PlanReadOutcome.unreadable,
    WordNotReadReason.oldWord ||
    WordNotReadReason.richText ||
    WordNotReadReason.webPage ||
    WordNotReadReason.notWord => PlanReadOutcome.otherKind,
  };
}
