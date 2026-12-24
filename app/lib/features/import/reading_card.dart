import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/import_steps.dart';
import '../../core/app/plan_reading_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/plan_reading_service.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/local_settings_repository.dart';
import '../../core/domain/plan_reading/plan_reading.dart';
import '../../core/domain/plan_reading/plan_reading_texts.dart';
import '../../core/reading/plan_reader.dart';

/// "What the app can read" on the Attach step (S14-4; O95): what reading is
/// useful for, always in view, and on a tap what it fills in, what is left
/// to enter and how well each kind of file works.
class ReadingCard extends ConsumerStatefulWidget {
  const ReadingCard({super.key});

  @override
  ConsumerState<ReadingCard> createState() => _ReadingCardState();
}

class _ReadingCardState extends ConsumerState<ReadingCard> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readers = ref.watch(planReadersProvider);
    bool reads(String name) => readers.any(
      (reader) => reader.reads(PlanSourceFile(name: name, path: '')),
    );
    return Card(
      key: const ValueKey('reading-card'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: _open,
            child: ListTile(
              key: const ValueKey('reading-card-toggle'),
              title: Text(readingCardTitle, style: theme.sectionText),
              subtitle: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.xs),
                child: Text(readingCardText),
              ),
              trailing: Icon(_open ? Icons.expand_less : Icons.expand_more),
              onTap: () => setState(() => _open = !_open),
            ),
          ),
          if (_open)
            Padding(
              key: const ValueKey('reading-card-more'),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._part(theme, readingFillsHeading, readingFillsText),
                  ..._part(theme, readingEnterHeading, readingEnterText),
                  Text(readingKindsHeading, style: theme.textTheme.titleSmall),
                  for (final kind in readingKinds(
                    readsPdf: reads('plan.pdf'),
                    readsScan: reads('page.jpg'),
                  ))
                    MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(kind.file, style: theme.textTheme.labelLarge),
                            Text(kind.line, style: theme.secondaryText),
                            if (kind.note case final note?)
                              Text(note, style: theme.secondaryText),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _part(ThemeData theme, String heading, String text) => [
    Text(heading, style: theme.textTheme.titleSmall),
    const SizedBox(height: AppSpace.xs),
    Text(text, style: theme.textTheme.bodyMedium),
    const SizedBox(height: AppSpace.m),
  ];
}

/// Opens "From your plan" for [document]. Once the person is back, its
/// answers count as looked at; [onUsed] is given what "Use these" saved.
Future<void> reviewPlanFile(
  BuildContext context,
  WidgetRef ref, {
  required Document document,
  required String propertyId,
  required WizardMode mode,
  required ValueChanged<PlanUsed> onUsed,
}) async {
  final settings = ref.read(localSettingsRepositoryProvider);
  final used = await context.push<PlanUsed>(
    AppRoutes.planReading(propertyId, document.id, mode: mode),
  );
  if (used != null) onUsed(used);
  try {
    await settings.setValue(
      '${SettingKeys.planReviewedPrefix}${document.id}',
      'true',
    );
  } on Exception {
    // The step only offers the review again.
  }
}

/// The line under an attached file: what came of reading it, with "Review
/// them" when it is a plan form with answers, and "Read this scan" for a
/// scan, which nothing reads until then (S14-8). It never stops Next
/// (NFR-15).
class PlanFileLine extends ConsumerWidget {
  const PlanFileLine({
    super.key,
    required this.document,
    required this.propertyId,
    required this.mode,
    required this.onUsed,
  });

  final Document document;
  final String propertyId;
  final WizardMode mode;

  /// "Use these" was tapped and saved.
  final ValueChanged<PlanUsed> onUsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A deleted file says so in its name and has no copy to read.
    if (document.deletedAt != null) return const SizedBox.shrink();
    final file = planFileRef(document);
    final reading = ref.watch(planFileReadingProvider(file));
    final scan = ref.watch(scanReadingProvider(file));
    if (scan case ScanReadingPage(:final page, :final of)) {
      return _ScanProgress(
        key: ValueKey('reading-line-${document.id}'),
        page: page,
        of: of,
        onStop: ref.read(scanReadingProvider(file).notifier).stop,
      );
    }
    // A scan that failed can be tried again: the phone may have been busy.
    final readScan =
        reading.value?.outcome == PlanReadOutcome.scan ||
        scan is ScanWasRead &&
            scan.reading.outcome == PlanReadOutcome.unreadable;
    final (text, review) = switch (reading) {
      AsyncValue(hasValue: true, :final value) => (
        readingLine(value),
        // With nothing read, there can still be words to look at (D14-2).
        value != null && (value.answered > 0 || value.unplaced.isNotEmpty),
      ),
      AsyncValue(hasError: true) => (
        readingLine(const PlanReading.notRead(PlanReadOutcome.unreadable)),
        false,
      ),
      _ => (readingFileText, false),
    };
    return Padding(
      key: ValueKey('reading-line-${document.id}'),
      padding: EdgeInsets.fromLTRB(16, 0, 16, review || readScan ? 4 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: Theme.of(context).secondaryText),
          if (review)
            _LineButton(
              label: reviewReadingLabel,
              onPressed: () => reviewPlanFile(
                context,
                ref,
                document: document,
                propertyId: propertyId,
                mode: mode,
                onUsed: onUsed,
              ),
            ),
          if (readScan)
            _LineButton(
              label: readScanLabel,
              onPressed: ref.read(scanReadingProvider(file).notifier).start,
            ),
        ],
      ),
    );
  }
}

/// Which page of a scan is being read, with a way to stop.
class _ScanProgress extends StatelessWidget {
  const _ScanProgress({
    super.key,
    required this.page,
    required this.of,
    required this.onStop,
  });

  final int page;
  final int of;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            of == 0 ? readingFileText : readingPageText(page, of),
            style: Theme.of(context).secondaryText,
          ),
        ),
        const SizedBox(height: AppSpace.s),
        ExcludeSemantics(
          child: LinearProgressIndicator(value: of == 0 ? 0 : (page - 1) / of),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _LineButton(label: stopReadingLabel, onPressed: onStop),
        ),
      ],
    ),
  );
}

class _LineButton extends StatelessWidget {
  const _LineButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(vertical: 8),
      alignment: AlignmentDirectional.centerStart,
    ),
    child: Text(label),
  );
}
