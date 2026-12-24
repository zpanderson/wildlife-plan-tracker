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

/// Opens "From your plan" for [documents], a file or all the page photos.
/// Once the person is back, its answers count as looked at; [onUsed] is
/// given what "Use these" saved.
Future<void> reviewPlanFile(
  BuildContext context,
  WidgetRef ref, {
  required List<Document> documents,
  required String propertyId,
  required WizardMode mode,
  required ValueChanged<PlanUsed> onUsed,
}) async {
  final used = await context.push<PlanUsed>(
    AppRoutes.planReading(propertyId, documents.first.id, mode: mode),
  );
  if (used != null) onUsed(used);
  await _setReviewed(ref, documents, isReviewed: true);
}

/// Where the button that reads a scan is.
enum ReadButton {
  /// Under its file, as one of the things to do.
  link,

  /// Under its file, as the step's main button.
  main,

  /// In the step's bar.
  bar,
}

/// What can still be read of a scan, and the button that does it.
final class ScanOffer {
  const ScanOffer({
    required this.label,
    required this.unread,
    required this.read,
  });

  final String label;

  /// The files nobody has read, or not to the end. None when it would only
  /// be tried again.
  final List<PlanFileRef> unread;
  final VoidCallback read;
}

/// What can be read of [source], of plan version [versionId]: null when
/// nothing is, or while it is being read.
ScanOffer? scanOffer(WidgetRef ref, String versionId, PlanSource source) =>
    isPlanPhoto(source.documents.first)
    ? _photosOffer(ref, versionId)
    : _scanOffer(ref, source.documents.first, source.reading.value);

ScanOffer? _photosOffer(WidgetRef ref, String versionId) {
  final photos = ref.watch(photoPagesProvider(versionId));
  final files = [
    for (final document in ref.watch(planPhotosProvider(versionId)))
      planFileRef(document),
  ];
  final waiting = photos.waiting(files);
  if (photos.reading != null || waiting.isEmpty) return null;
  return ScanOffer(
    label: readPhotosLabel(waiting.length, files.length),
    unread: [
      for (final file in files)
        if (photos.pages[file] == null) file,
    ],
    read: () => ref.read(photoPagesProvider(versionId).notifier).start(files),
  );
}

ScanOffer? _scanOffer(WidgetRef ref, Document document, PlanReading? reading) {
  final file = planFileRef(document);
  final scan = ref.watch(scanReadingProvider(file));
  if (scan is ScanReadingPage) return null;
  final left = scan is ScanWasRead ? scan.left : 0;
  final isUnread = left > 0 || reading?.outcome == PlanReadOutcome.scan;
  // One that failed can be tried again: the phone may have been busy.
  final hasFailed =
      scan is ScanWasRead && scan.reading.outcome == PlanReadOutcome.unreadable;
  if (!isUnread && !hasFailed) return null;
  return ScanOffer(
    label: left > 0 ? readOtherPagesLabel(left) : readScanLabel,
    unread: [if (isUnread) file],
    read: () {
      ref.read(scanReadingProvider(file).notifier).start();
      // The other pages' answers are new.
      if (left > 0) _setReviewed(ref, [document], isReviewed: false);
    },
  );
}

Future<void> _setReviewed(
  WidgetRef ref,
  List<Document> documents, {
  required bool isReviewed,
}) async {
  final settings = ref.read(localSettingsRepositoryProvider);
  try {
    for (final document in documents) {
      await settings.setValue(
        '${SettingKeys.planReviewedPrefix}${document.id}',
        '$isReviewed',
      );
    }
  } on Exception {
    // The step only offers the review again, or doesn't.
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
    required this.readButton,
    required this.onUsed,
  });

  /// The draft [document] is attached to.
  final String versionId;
  final Document document;
  final String propertyId;
  final WizardMode mode;

  final ReadButton readButton;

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
          onStop: () {
            ref.read(scanReadingProvider(file).notifier).stop();
            ref.read(scansPassedProvider(versionId).notifier).pass([file]);
          },
        ),
      );
    }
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
        text: [
          text,
          if (scan case ScanWasRead(:final left) when left > 0)
            pagesWaitingText(left),
        ].join('\n'),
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
        offer: _scanOffer(ref, document, reading.value),
        readButton: readButton,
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
          readButton: readButton,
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
    required this.readButton,
    required this.onUsed,
  });

  final String versionId;
  final String propertyId;
  final WizardMode mode;

  final ReadButton readButton;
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
        readButton: readButton,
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
    required this.readButton,
    required this.onUsed,
  });

  final String versionId;
  final String propertyId;
  final WizardMode mode;
  final ReadButton readButton;
  final ValueChanged<PlanUsed> onUsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(planPhotosProvider(versionId));
    final photos = ref.watch(photoPagesProvider(versionId));
    final total = documents.length;
    final unread = [
      for (final document in documents)
        if (planFileRef(document) case final file
            when photos.pages[file] == null)
          file,
    ];
    if (photos.reading case (:final photo, :final of)) {
      return _ReadingProgress(
        text: readingPhotoText(photo, of, total),
        page: photo,
        of: of,
        onStop: () {
          ref.read(photoPagesProvider(versionId).notifier).stop();
          ref.read(scansPassedProvider(versionId).notifier).pass(unread);
        },
      );
    }
    final reading = ref.watch(planPhotosReadingProvider(versionId));
    final value = reading.value;
    return _ReadingLine(
      text: [
        if (reading.hasError)
          readingLine(const PlanReading.notRead(PlanReadOutcome.unreadable))
        else if (unread.length == total)
          pagePhotosText(total)
        else
          reading.hasValue ? readingLine(value) : readingFileText,
        if (unread.isNotEmpty && unread.length < total)
          photosWaitingText(unread.length),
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
      offer: _photosOffer(ref, versionId),
      readButton: readButton,
    );
  }
}

/// [text] with "Review them" and what [offer] reads, each when there is any.
/// What reading a scan sends Google is said before it can be tapped (D98).
class _ReadingLine extends StatelessWidget {
  const _ReadingLine({
    required this.text,
    required this.onReview,
    required this.offer,
    required this.readButton,
  });

  final String text;
  final VoidCallback? onReview;
  final ScanOffer? offer;
  final ReadButton readButton;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(text, style: Theme.of(context).secondaryText),
      if (onReview case final review?)
        _LineButton(label: reviewReadingLabel, onPressed: review),
      if (offer case ScanOffer(:final label, :final read)?
          when readButton != ReadButton.bar) ...[
        const SizedBox(height: AppSpace.s),
        Text(scanNotice, style: Theme.of(context).secondaryText),
        if (readButton == ReadButton.main)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s),
            child: FilledButton(
              key: const ValueKey('read-scan'),
              onPressed: read,
              child: Text(label, textAlign: TextAlign.center),
            ),
          )
        else
          _LineButton(label: label, onPressed: read),
      ],
    ],
  );
}

/// [text], which page of [of] is being read, with a way to stop. It comes
/// into view when reading starts: the button that started it can be below,
/// or its card can have been taller (D14-6).
class _ReadingProgress extends StatefulWidget {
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
  State<_ReadingProgress> createState() => _ReadingProgressState();
}

class _ReadingProgressState extends State<_ReadingProgress> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.findRenderObject()?.showOnScreen(
          duration: const Duration(milliseconds: 200),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(widget.text, style: Theme.of(context).secondaryText),
      ),
      const SizedBox(height: AppSpace.s),
      ExcludeSemantics(
        child: LinearProgressIndicator(
          value: widget.of == 0 ? 0 : (widget.page - 1) / widget.of,
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: _LineButton(label: stopReadingLabel, onPressed: widget.onStop),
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
