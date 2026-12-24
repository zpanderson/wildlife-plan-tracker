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

/// Opens "From your plan" for [documents], a file or
/// all the page photos. Once the person is back, its
/// answers count as looked at; [onUsed] is given what "Use these" saved.
Future<void> reviewPlanFile(
  BuildContext context,
  WidgetRef ref, {
  required List<Document> documents,
  required String propertyId,
  required WizardMode mode,
  required ValueChanged<PlanUsed> onUsed,
}) async {
  final settings = ref.read(localSettingsRepositoryProvider);
  final used = await context.push<PlanUsed>(
    AppRoutes.planReading(propertyId, documents.first.id, mode: mode),
  );
  if (used != null) onUsed(used);
  try {
    for (final document in documents) {
      await settings.setValue(
        '${SettingKeys.planReviewedPrefix}${document.id}',
        'true',
      );
    }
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
    required this.versionId,
    required this.document,
    required this.propertyId,
    required this.mode,
    required this.onUsed,
  });

  /// The draft [document] is attached to.
  final String versionId;
  final Document document;
  final String propertyId;
  final WizardMode mode;

  /// "Use these" was tapped and saved.
  final ValueChanged<PlanUsed> onUsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A deleted file says so in its name and has no copy to read.
    if (document.deletedAt != null) return const SizedBox.shrink();
    if (isPlanPhoto(document)) return _photo(ref);
    final file = planFileRef(document);
    final reading = ref.watch(planFileReadingProvider(file));
    final scan = ref.watch(scanReadingProvider(file));
    if (scan case ScanReadingPage(:final page, :final of)) {
      return _padded(
        _ReadingProgress(
          text: of == 0 ? readingFileText : readingPageText(page, of),
          page: page,
          of: of,
          onStop: ref.read(scanReadingProvider(file).notifier).stop,
        ),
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
    return _padded(
      _ReadingLine(
        text: text,
        onReview: review
            ? () => reviewPlanFile(
                context,
                ref,
                documents: [document],
                propertyId: propertyId,
                mode: mode,
                onUsed: onUsed,
              )
            : null,
        readLabel: readScanLabel,
        onRead: readScan
            ? ref.read(scanReadingProvider(file).notifier).start
            : null,
      ),
    );
  }

  Widget _padded(Widget child) => Padding(
    key: ValueKey('reading-line-${document.id}'),
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: child,
  );

  /// The only photo is read here; one of several has [PagePhotosCard] for
  /// that, and says here only what is to be done about it.
  Widget _photo(WidgetRef ref) {
    if (ref.watch(planPhotosProvider(versionId)).length == 1) {
      return _padded(
        _PhotosReading(
          versionId: versionId,
          propertyId: propertyId,
          mode: mode,
          onUsed: onUsed,
        ),
      );
    }
    final PhotoPages(:pages, :reading) = ref.watch(
      photoPagesProvider(versionId),
    );
    final page = pages[planFileRef(document)];
    final text = page == null
        ? (pages.isEmpty || reading != null ? null : photoNotReadYetText)
        : switch (page.problem) {
            null => null,
            final problem => photoProblemText(problem),
          };
    if (text == null) return const SizedBox.shrink();
    return _padded(
      Builder(
        builder: (context) =>
            Text(text, style: Theme.of(context).secondaryText),
      ),
    );
  }
}

/// All of a plan's page photos, two or more, above the files: one tap reads
/// them, and their answers are reviewed once (S14-8).
class PagePhotosCard extends StatelessWidget {
  const PagePhotosCard({
    super.key,
    required this.versionId,
    required this.propertyId,
    required this.mode,
    required this.onUsed,
  });

  final String versionId;
  final String propertyId;
  final WizardMode mode;
  final ValueChanged<PlanUsed> onUsed;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: _PhotosReading(
        versionId: versionId,
        propertyId: propertyId,
        mode: mode,
        onUsed: onUsed,
      ),
    ),
  );
}

/// What came of the plan's page photos, with what can be done next.
class _PhotosReading extends ConsumerWidget {
  const _PhotosReading({
    required this.versionId,
    required this.propertyId,
    required this.mode,
    required this.onUsed,
  });

  final String versionId;
  final String propertyId;
  final WizardMode mode;
  final ValueChanged<PlanUsed> onUsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(planPhotosProvider(versionId));
    final photos = ref.watch(photoPagesProvider(versionId));
    final notifier = ref.read(photoPagesProvider(versionId).notifier);
    final total = documents.length;
    if (photos.reading case (:final photo, :final of)) {
      return _ReadingProgress(
        text: readingPhotoText(photo, of, total),
        page: photo,
        of: of,
        onStop: notifier.stop,
      );
    }
    final files = [for (final document in documents) planFileRef(document)];
    final waiting = photos.waiting(files);
    final unread = files.where((file) => photos.pages[file] == null).length;
    final reading = ref.watch(planPhotosReadingProvider(versionId));
    final value = reading.value;
    return _ReadingLine(
      text: [
        if (reading.hasError)
          readingLine(const PlanReading.notRead(PlanReadOutcome.unreadable))
        else if (total > 1 && unread == total)
          pagePhotosText(total)
        else
          reading.hasValue ? readingLine(value) : readingFileText,
        if (unread > 0 && unread < total) photosWaitingText(unread),
      ].join('\n'),
      onReview:
          value != null && (value.answered > 0 || value.unplaced.isNotEmpty)
          ? () => reviewPlanFile(
              context,
              ref,
              documents: readPlanPhotos(documents, photos),
              propertyId: propertyId,
              mode: mode,
              onUsed: onUsed,
            )
          : null,
      readLabel: readPhotosLabel(waiting.length, total),
      onRead: waiting.isEmpty ? null : () => notifier.start(files),
    );
  }
}

/// [text] with "Review them" and [readLabel], each when it does something.
/// What reading a scan sends Google is said before it can be tapped (D98).
class _ReadingLine extends StatelessWidget {
  const _ReadingLine({
    required this.text,
    required this.onReview,
    required this.readLabel,
    required this.onRead,
  });

  final String text;
  final VoidCallback? onReview;
  final String readLabel;
  final VoidCallback? onRead;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, style: Theme.of(context).secondaryText),
      if (onReview case final review?)
        _LineButton(label: reviewReadingLabel, onPressed: review),
      if (onRead case final read?) ...[
        const SizedBox(height: AppSpace.s),
        Text(scanNotice, style: Theme.of(context).secondaryText),
        _LineButton(label: readLabel, onPressed: read),
      ],
    ],
  );
}

/// [text], which page of [of] is being read, with a way to stop.
class _ReadingProgress extends StatelessWidget {
  const _ReadingProgress({
    required this.text,
    required this.page,
    required this.of,
    required this.onStop,
  });

  final String text;
  final int page;
  final int of;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(text, style: Theme.of(context).secondaryText),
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
