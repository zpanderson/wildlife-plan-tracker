import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/census_providers.dart';
import '../../core/catalog/work_details_provider.dart';
import '../../core/data/database.dart';
import '../../core/data/document_providers.dart';
import '../../core/data/photo_providers.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/domain/details/entry_answers.dart';
import '../../core/domain/entry_detail.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/logged_site.dart';
import '../../core/domain/photos/photo_item.dart';
import '../../core/domain/attachments.dart';
import '../../core/domain/census/census_kinds.dart' show CensusKind;
import '../../core/domain/census/census_texts.dart';
import '../../core/domain/census/tally.dart' show TallyTexts;
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/photos/photo_screening.dart';
import '../../core/domain/retired_practices.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/documents_section.dart';
import '../../core/widgets/entry_texts.dart';
import '../../core/widgets/failed_write.dart';
import '../../core/widgets/photo_list.dart' show photoViewerDeletedLast;
import '../../core/widgets/photo_section.dart';
import '../../core/widgets/status_pill.dart';
import '../../core/widgets/system_bar.dart';
import 'census/census_entry_view.dart';
import 'entry_providers.dart';
import 'logged_site_line.dart';
import 'map_location_picker.dart';
import '../../core/widgets/destructive.dart';

/// The Entry screen at `/log/<id>` (S02-14 AC1, AC2, AC10, AC12): the
/// entry's date, practice, activity, chips and fields, who logged and last
/// changed it and when, with "Edit entry" and "Delete entry".
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen>
    with SheetAsking<EntryScreen> {
  /// The view shown last, kept while the screen closes after a delete, so
  /// it doesn't flash "This entry was deleted.".
  EntryView? _shown;
  var _deleting = false;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<void> _edit() async {
    final updated = await context.push<bool>(
      AppRoutes.editEntry(widget.entryId),
    );
    if (updated != true || !mounted) return;
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text(EntryTexts.updated)),
    );
  }

  /// "Receipts and documents" (S03-18 AC5), or null with none. A kind or a
  /// removal is saved at once here.
  Widget? _documents(LogEntry entry) {
    final items = ref.watch(entryDocumentsProvider(entry.id)).value;
    if (items == null || items.isEmpty) return null;
    final documents = ref.read(documentRepositoryProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: DocumentsSection(
        title: receiptsSectionTitle,
        items: items,
        removeTarget: PhotoTarget.entry.thisLabel,
        onOpen: (item) => openDocumentItem(
          context,
          ref,
          item,
          messenger: _messengerKey.currentState,
        ),
        // Awaited: a failure says so, and the list shows what is stored
        // (S04-34 AC5).
        onKindChanged: (item, kind) => unawaited(
          saveOrSay(
            _messengerKey.currentState,
            () => documents.setKind(item.id, kind),
          ),
        ),
        onRemove: (item) => unawaited(
          saveOrSay(
            _messengerKey.currentState,
            () => documents.softDelete(item.id),
          ),
        ),
      ),
    );
  }

  /// "Details" (S10-5): what was said about the job, each answered question
  /// with its answer in the file's order, whatever the entry's practice is
  /// today; null with none, or while they load.
  Widget? _answers(LogEntry entry) {
    final answers = ref.watch(entryAnswersProvider(entry.id)).value;
    final details = ref.watch(workDetailsProvider).value;
    if (answers == null) return null;
    final said = EntryAnswers.of(details, answers);
    return said == null ? null : _Answers(said);
  }

  /// The map against the amount (S13-1), or null when they agree or the
  /// amount isn't the entry's places.
  Widget? _mapCheck(LogEntry entry) {
    final check = ref.watch(entryMapCheckProvider(entry.id));
    final advice = [?check?.deletedAdvice, ?check?.measureAdvice];
    if (advice.isEmpty) return null;
    return Padding(
      key: const ValueKey('entry-map-check'),
      padding: const EdgeInsets.only(bottom: AppSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final a in advice) AdviceView(a),
          if (check?.mapAmount case final amount?)
            TextButton(
              key: const ValueKey('entry-update-amount'),
              onPressed: _deleting
                  ? null
                  : () => unawaited(_updateAmount(entry.id, amount)),
              child: const Text(EntryTexts.updateAmount),
            ),
        ],
      ),
    );
  }

  /// "Update amount" (S13-1): the entry says what the map measures now.
  Future<void> _updateAmount(String entryId, double amount) async {
    final messenger = _messengerKey.currentState;
    final service = ref.read(entryServiceProvider);
    final saved = await saveOrSay(
      messenger,
      () => service.updateAmount(entryId, amount),
    );
    if (!saved || messenger == null || !messenger.mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text(EntryTexts.updated)));
  }

  /// Opens the viewer at [item], in its saved mode (S03-16 AC6, AC9).
  Future<void> _openPhoto(String entryId, PhotoItem item) async {
    final result = await context.push<Object?>(
      AppRoutes.entryPhoto(entryId, item.id),
    );
    if (result == photoViewerDeletedLast) {
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text(photoDeletedMessage)),
      );
    }
  }

  /// "Delete entry" (S02-14 AC10): its question names what goes with the
  /// entry: its photos and files (S03-16 AC13, S03-18 AC7), and a census
  /// entry's counts or harvest details (S07-7 AC9). After each wait, what
  /// pops or announces checks that this screen's route is still the
  /// current one (D48).
  Future<void> _delete(LogEntry entry) async {
    if (_deleting) return;
    final asked = ask();
    final router = GoRouter.of(context);
    // S03-16 AC13: its photos go with it.
    final photos = ref.read(entryPhotosProvider(entry.id)).value ?? const [];
    // S03-18 AC7: and its receipts and documents.
    final files = ref.read(entryDocumentsProvider(entry.id)).value ?? const [];
    // S07-7 AC9: and its counts or harvest details; and a round's checks
    // (S17-5), once it has one.
    final census = ref.read(entryCensusProvider(entry.id)).value;
    final kind = switch (census?.kind) {
      CensusKind.nestBoxCheck when census!.checks.isEmpty => null,
      final kind => kind,
    };
    final withIt = deletedWithText(
      photos.length,
      files: files.length,
      anyInGallery:
          photos.any((photo) => photo.hasGalleryCopy) ||
          files.any((file) => file.hasGalleryCopy),
      census: censusDeletedWith(kind),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(EntryTexts.deleteTitle),
        content: Text(
          [
            EntryTexts.deleteMessage(entry.startDate.year),
            if (withIt.isNotEmpty) withIt,
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(EntryTexts.cancel),
          ),
          TextButton(
            style: destructiveTextStyle(context),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(EntryTexts.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !asked.still) return;
    setState(() => _deleting = true);
    try {
      final deletion = await ref
          .read(entryServiceProvider)
          .softDelete(entry.id);
      // Covered meanwhile (a reminder's screen): the entry is deleted, and
      // this screen says so when it shows again.
      if (!asked.still) {
        if (mounted) setState(() => _deleting = false);
        return;
      }
      if (router.canPop()) {
        router.pop(deletion);
      } else {
        router.go(AppRoutes.entries);
      }
    } on Exception {
      if (!asked.still) {
        if (mounted) setState(() => _deleting = false);
        return;
      }
      setState(() => _deleting = false);
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text(EntryTexts.notDeleted)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(entryViewProvider(widget.entryId));
    var shown = view.value;
    if (shown != null) _shown = shown;
    if (_deleting) shown = _shown;
    final Widget body;
    final List<Widget> actions;
    if (shown != null) {
      final entry = shown.entry;
      final photos = ref.watch(entryPhotosProvider(entry.id)).value;
      // Kept while the screen shows, for "Delete entry"'s question (S07-7
      // AC9).
      ref.watch(entryCensusProvider(entry.id));
      // S07-9 AC13: the count in progress on this phone continues here.
      final inProgress =
          ref.watch(countInProgressProvider).value?.entryId == entry.id;
      body = _EntryDetails(
        continueCounting: inProgress && !_deleting
            ? FilledButton.icon(
                key: const ValueKey('entry-continue-counting'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: () => context.push(AppRoutes.tally(entry.id)),
                icon: const Icon(Icons.play_arrow),
                label: const Text(TallyTexts.continueCounting),
              )
            : null,
        detail: shown.detail,
        mapCheck: _mapCheck(entry),
        answers: _answers(entry),
        // S07-7 AC8: a census entry's counts, under its fields.
        census: CensusEntryView(
          entryId: entry.id,
          propertyId: entry.propertyId,
        ),
        // S03-19 AC6, AC7: from the boundary as it is now.
        loggedSite: watchLoggedSite(ref, entry),
        location: _LocationOnMap(
          propertyId: entry.propertyId,
          date: entry.startDate,
          features:
              ref.watch(entryLinkedFeaturesProvider(entry.id)).value ??
              const [],
        ),
        // S03-18 AC5: not shown with none.
        documents: _documents(entry),
        // S03-16 AC12: not shown with no photos.
        photos: photos == null || photos.isEmpty
            ? null
            : PhotoSection(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                items: photos,
                onOpen: (item) => _openPhoto(entry.id, item),
              ),
      );
      actions = [
        IconButton(
          tooltip: EntryTexts.editTooltip,
          onPressed: _deleting ? null : _edit,
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: EntryTexts.deleteTooltip,
          onPressed: _deleting ? null : () => _delete(entry),
          icon: const Icon(Icons.delete_outline),
        ),
      ];
    } else if (view.hasError) {
      body = const _Centered(text: EntryTexts.loadFailed);
      actions = const [];
    } else if (view.hasValue) {
      body = const EntryGone();
      actions = const [];
    } else {
      body = const Center(child: CircularProgressIndicator());
      actions = const [];
    }
    // Its own messenger, so "Entry updated" shows on this screen and
    // doesn't follow it back to the list.
    return ScaffoldMessenger(
      key: _messengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(EntryTexts.screenTitle),
          actions: actions,
        ),
        body: body,
      ),
    );
  }
}

/// "This entry was deleted." and "Back", for a deleted or unknown entry
/// (S02-14 AC12).
class EntryGone extends StatelessWidget {
  const EntryGone({super.key});

  @override
  Widget build(BuildContext context) {
    return _Centered(
      text: EntryTexts.gone,
      button: FilledButton(
        onPressed: () {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            router.go(AppRoutes.entries);
          }
        },
        child: const Text(EntryTexts.back),
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.text, this.button});

  final String text;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final action = button;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}

class _EntryDetails extends StatelessWidget {
  const _EntryDetails({
    this.continueCounting,
    required this.detail,
    this.mapCheck,
    this.answers,
    required this.census,
    required this.location,
    this.loggedSite,
    this.photos,
    this.documents,
  });

  /// "Continue counting", first, for the count in progress on this phone
  /// (S07-9 AC13); null otherwise.
  final Widget? continueCounting;

  final EntryDetail detail;

  /// What the map says of the amount, under it (S13-1), or null.
  final Widget? mapCheck;

  /// "Details" (S10-5), or null with none.
  final Widget? answers;

  /// A census entry's part (S07-7 AC8); it shows nothing for a plain entry.
  final Widget census;

  /// Where it was logged (S03-19 AC6); null while the boundary loads.
  final LoggedSite? loggedSite;

  /// "Location on map" (S03-10 AC9); it shows nothing with no features.
  final Widget location;

  /// "Photos" (S03-16 AC12), or null with none.
  final Widget? photos;

  /// "Receipts and documents" (S03-18 AC5), or null with none.
  final Widget? documents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final changed = detail.changedText;
    final site = loggedSite;
    final onSite = site?.status == LoggedSiteStatus.onSite;
    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.all(16)),
      children: [
        if (continueCounting case final button?) ...[
          button,
          const SizedBox(height: 16),
        ],
        Text(
          detail.dateText,
          key: const ValueKey('entry-date'),
          style: secondary,
        ),
        const SizedBox(height: 4),
        Text(
          detail.title,
          key: const ValueKey('entry-title'),
          style: theme.textTheme.titleLarge,
        ),
        Text(
          detail.activity.label,
          key: const ValueKey('entry-activity'),
          style: secondary,
        ),
        if (detail.isUnplanned ||
            detail.isOutsidePlanYears ||
            detail.isRetired ||
            detail.isLate ||
            onSite)
          Padding(
            key: const ValueKey('entry-chips'),
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (detail.isUnplanned)
                  const StatusPill(
                    label: EntryTexts.unplannedChip,
                    tone: PillTone.caution,
                  ),
                if (detail.isOutsidePlanYears)
                  const StatusPill(
                    label: EntryTexts.outsidePlanYearsChip,
                    tone: PillTone.caution,
                  ),
                // S02-16 AC8: a practice dropped during the year.
                if (detail.isRetired)
                  const StatusPill(label: retiredLabel, tone: PillTone.neutral),
                if (detail.isLate)
                  const StatusPill(
                    label: EntryTexts.lateChip,
                    tone: PillTone.caution,
                  ),
                // S03-19 AC6: beside "Unplanned" and "Late".
                if (onSite)
                  const StatusPill(
                    key: ValueKey('logged-on-site'),
                    label: loggedOnSiteChip,
                    tone: PillTone.done,
                  ),
              ],
            ),
          ),
        const Divider(height: 32),
        ?_field('amount', EntryTexts.amount, detail.amountText),
        ?mapCheck,
        ?_field('hours', EntryTexts.hours, detail.hoursText),
        ?_field('cost', EntryTexts.cost, detail.costText),
        ?_field('performed-by', EntryTexts.performedBy, detail.performedBy),
        ?_field('notes', EntryTexts.notes, detail.notes),
        ?answers,
        census,
        location,
        ?photos,
        ?documents,
        const Divider(height: 32),
        // S09-6 (E4): the record's own details in one small gray block at
        // the foot, below the work.
        Semantics(
          container: true,
          child: Column(
            key: const ValueKey('entry-record-details'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  EntryTexts.recordDetails,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                key: const ValueKey('entry-field-version'),
                spacing: 8,
                children: [
                  Text(EntryTexts.planVersion, style: secondary),
                  Text(detail.versionText, style: secondary),
                ],
              ),
              Text(
                detail.loggedText,
                key: const ValueKey('entry-logged'),
                style: secondary,
              ),
              // S03-19 AC6: under "Logged by You on …".
              if (site != null) LoggedSiteLine(site),
              if (changed != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    changed,
                    key: const ValueKey('entry-changed'),
                    style: secondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// A labeled value, or null when [value] is empty (AC1).
  Widget? _field(String key, String label, String? value) {
    if (value == null) return null;
    return _Field(
      key: ValueKey('entry-field-$key'),
      label: label,
      value: value,
    );
  }
}

/// The "Details" block (S10-5; log details design 6.9).
class _Answers extends StatelessWidget {
  const _Answers(this.answers);

  final EntryAnswers answers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('entry-details'),
      padding: const EdgeInsets.only(top: AppSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(EntryTexts.details, style: theme.sectionText),
          ),
          const SizedBox(height: AppSpace.s),
          for (final answer in answers.read)
            _Field(
              key: ValueKey('entry-detail-${answer.question.detailKey}'),
              label: answer.question.label,
              value: answer.text,
            ),
          if (answers.unreadLine case final line?)
            Padding(
              key: const ValueKey('entry-details-unread'),
              padding: const EdgeInsets.only(bottom: AppSpace.m),
              child: Text(line, style: theme.secondaryText),
            ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// The Entry screen's "Location on map" (S03-10 AC9): "Location on map:
/// Feeder 4", which opens the Map tab centered on the feature with its sheet
/// open, on the entry's start date (S05-7 AC1); "… Feeder 4 (deleted)",
/// which opens nothing; or, with several, "… Feeder 1, Feeder 2 and 4
/// more", which opens "Places on the map". Under it, advice for each
/// feature that wasn't on the map on that date (S05-7 AC3).
class _LocationOnMap extends StatelessWidget {
  const _LocationOnMap({
    required this.propertyId,
    required this.date,
    required this.features,
  });

  final String propertyId;

  /// The entry's start date: the links carry it (design 6.3, "An entry's
  /// place").
  final DateTime date;
  final List<StoredMapFeature> features;

  @override
  Widget build(BuildContext context) {
    final linked = [for (final f in features) linkedFeatureOf(f)];
    final text = linkedFeaturesText(linked);
    if (text == null) return const SizedBox.shrink();
    final VoidCallback? onTap = switch (linked) {
      [LinkedFeature(deleted: true)] => null,
      [final one] => () => _openOnMap(context, propertyId, one.id, date),
      _ => () => _showPlaces(context, propertyId, linked, date),
    };
    final advice = entryFeaturesAdvice([
      for (final f in features) namedFeatureOf(f),
    ], date: date);
    final line = _line(context, text, onTap);
    if (advice.isEmpty) return line;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line,
        Padding(
          key: const ValueKey('entry-location-advice'),
          padding: const EdgeInsets.only(left: 36, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final a in advice) AdviceView(a)],
          ),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, String text, VoidCallback? onTap) {
    final theme = Theme.of(context);
    return InkWell(
      key: const ValueKey('entry-location-on-map'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(
              Icons.place_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  LocationOnMapTexts.line(text),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// Opens the Map tab centered on feature [featureId], with its sheet open
/// (S03-10 AC9), where it stood on the entry's start [date] (S05-7 AC1;
/// what opens is S05-12's `featureLinkOpens`).
void _openOnMap(
  BuildContext context,
  String propertyId,
  String featureId,
  DateTime date,
) =>
    GoRouter.of(context)
        .go(AppRoutes.mapFeature(propertyId, featureId, on: date));

/// "Places on the map" (S03-10 AC9): each feature by name; a deleted one
/// with "(deleted)", not tappable. The one chosen opens on [date] (S05-7
/// AC1).
Future<void> _showPlaces(
  BuildContext context,
  String propertyId,
  List<LinkedFeature> features,
  DateTime date,
) async {
  final router = GoRouter.of(context);
  final featureId = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _PlacesSheet(features: sortLinkedFeatures(features)),
  );
  if (featureId != null) {
    router.go(AppRoutes.mapFeature(propertyId, featureId, on: date));
  }
}

class _PlacesSheet extends StatelessWidget {
  const _PlacesSheet({required this.features});

  final List<LinkedFeature> features;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                LocationOnMapTexts.placesTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
            for (final feature in features)
              ListTile(
                key: ValueKey('place-${feature.id}'),
                minTileHeight: 56,
                leading: const Icon(Icons.place_outlined),
                title: Text(feature.label),
                trailing: feature.deleted
                    ? null
                    : const Icon(Icons.chevron_right),
                onTap: feature.deleted
                    ? null
                    : () => Navigator.of(context).pop(feature.id),
              ),
          ],
        ),
      ),
    );
  }
}
