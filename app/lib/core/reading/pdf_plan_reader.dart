/// Reads a filled plan form from a PDF's text (S14-6; plan-reading design
/// 6.5; D100).
library;

import 'dart:isolate';

import '../domain/plan_reading/plan_form.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/plan_text_answers.dart';
import '../domain/plan_reading/plan_text_limits.dart';
import '../platform/pdf_pages.dart';
import 'plan_reader.dart';

/// The [PlanReader] for PDFs with text.
final class PdfPlanReader implements PlanReader {
  const PdfPlanReader({
    required this.form,
    required this.lists,
    required this.today,
    required this.text,
  });

  /// TPWD's form and the lists, loaded once a PDF with text needs them.
  final Future<PlanForm> Function() form;
  final Future<PlanLists> Function() lists;

  /// The day it is, for the plan's years.
  final DateTime Function() today;

  final PdfText text;

  @override
  bool reads(PlanSourceFile file) => file.name.toLowerCase().endsWith('.pdf');

  @override
  Future<PlanReading> read(PlanSourceFile file) async {
    try {
      final read = await text.read(
        file.path,
        maxPages: PlanTextLimits.pagesRead,
      );
      if (read is! PdfTextPages) {
        return const PlanReading.notRead(PlanReadOutcome.unreadable);
      }
      final form = await this.form();
      return switch (await _placed(form, read)) {
        PlanTextIsScan() => const PlanReading.notRead(PlanReadOutcome.scan),
        PlanTextOtherForm() => const PlanReading.notRead(
          PlanReadOutcome.otherForm,
        ),
        PlanTextAnswers(:final answers) => readPlan(
          form,
          answers,
          lists: await lists(),
          today: today(),
        ),
      };
    } on Object {
      return const PlanReading.notRead(PlanReadOutcome.unreadable);
    }
  }

  /// Finding the answers takes long enough to hold up a screen, so it has
  /// an isolate of its own. Static, so that nothing but the form and the
  /// text goes there.
  static Future<PlanTextRead> _placed(PlanForm form, PdfTextPages read) =>
      Isolate.run(() => readPlanText(form, read.pages));
}
