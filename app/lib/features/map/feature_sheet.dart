import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/app/census_providers.dart'
    show
        nestBoxSeasonProvider,
        propertySpeciesListProvider,
        watchCensusKinds,
        watchCensusLines;
import '../../core/app/route_visibility.dart';
import '../../core/app/today.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/database.dart';
import '../../core/data/feature_service.dart';
import '../../core/data/mappers.dart';
import '../../core/data/photo_providers.dart';
import '../../core/data/place_writes.dart' show ShownDates;
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/census/census_advice.dart';
import '../../core/domain/census/nest_box_check.dart'
    show boxForLine, boxTargetSpecies, boxTypes;
import '../../core/domain/census/nest_box_rules.dart' show lastBoxCheck;
import '../../core/domain/census/nest_box_texts.dart'
    show BoxCheckTexts, boxLastCheckLine, boxYearLine;
import '../../core/domain/census/route_rules.dart';
import '../../core/domain/census/visible_acres.dart';
import '../../core/domain/dashboard.dart';
import '../../core/domain/entry_list.dart';
import '../../core/domain/formatting.dart' show formatDate;
import '../../core/domain/map/drawing.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/map/geo_point.dart' show formatCoordinates;
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_shown.dart' show MapOnDate, MapShown, YearMap;
import '../../core/domain/map/map_symbol.dart';
import '../../core/domain/map/map_views.dart';
import '../../core/domain/map/place_list.dart' show PlaceListTexts;
import '../../core/domain/map/place_uses.dart';
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/map/placements.dart' show Place;
import '../../core/domain/map/symbol_library.dart';
import '../../core/domain/photos/photo_item.dart';
import '../../core/domain/photos/photo_messages.dart';
import '../../core/domain/photos/photo_screening.dart';
import '../../core/domain/retired_practices.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/map/feature_badge.dart';
import '../../core/map/map_providers.dart';
import '../../core/widgets/add_photos_sheet.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/destructive.dart';
import '../../core/widgets/entry_tile.dart';
import '../../core/widgets/photo_list.dart' show photoViewerDeletedLast;
import '../../core/widgets/photo_section.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'feature_form_screen.dart' show FeatureFormRemove;
import 'filters_sheet.dart' show MapFilterTexts;
import 'map_data.dart';
import 'places_sheet.dart';
import 'remove_box.dart';
import 'used_for_screen.dart' show UsedForTexts;

/// The feature sheet's texts (S03-10 AC1, AC2, AC6, AC7).
abstract final class FeatureSheetTexts {
  static const logWorkHere = 'Log work here';
  static const edit = 'Edit';

  /// The button that opens "Where it's been" (S05-6; S09-2, M2: a word
  /// that says what it does).
  static const history = 'History';

  /// The coordinates' copy button and its message (S09-2, M3).
  static const copyCoordinates = 'Copy coordinates';
  static const coordinatesCopied = 'Coordinates copied';
  static const move = 'Move';
  static const editShape = 'Edit shape';

  /// The button that opens "Remove Feeder 4?" (S05-5 AC1), in place of
  /// v0.4.0's "Delete".
  static const remove = RemoveTexts.remove;

  /// The delete dialog's button, "Delete Feeder 4?" (S03-10 AC6), opened
  /// by "Remove"'s "Delete" (S05-5 AC3).
  static const delete = 'Delete';
  static const cancel = 'Cancel';
  static const logEntries = 'Log entries';
  static const noEntries = 'No log entries yet.';
  static const entriesFailed = "The log entries couldn't be loaded.";

  /// The sheet's, when the feature or a route's measurements can't be
  /// read (S07-6 AC1).
  static const loadFailed = "This feature couldn't be loaded.";
  static const deleteFailed = "The feature couldn't be deleted.";

  /// After "Log work here" saved an entry, as "Log work" says it (S01-11).
  static const entrySaved = 'Entry saved';

  /// The sheet of a feature a link opens where it wasn't on the link's
  /// date (S05-12 AC2 (c); design 6.1).
  static String wasntOnMap(DateTime date) =>
      "It wasn't on the map on ${formatDate(date)}.";
}

/// What the sheet asks the map to do once it has closed.
sealed class FeatureSheetResult {
  const FeatureSheetResult();

  /// "Move": let the point be dragged (S03-10 AC5).
  static const move = FeatureSheetMove();

  /// "Edit shape": move a line's or an area's points (S03-11 AC6).
  static const editShape = FeatureSheetEditShape();
}

/// [FeatureSheetResult.move].
final class FeatureSheetMove extends FeatureSheetResult {
  const FeatureSheetMove();
}

/// [FeatureSheetResult.editShape].
final class FeatureSheetEditShape extends FeatureSheetResult {
  const FeatureSheetEditShape();
}

/// What "Where it's been" chose (S05-6): "Show", "Fix position" (or "Fix
/// the outline") or "Add an earlier place", for the map to do once the list
/// and the sheet have closed.
final class FeatureSheetPlaces extends FeatureSheetResult {
  const FeatureSheetPlaces(this.action);

  final PlaceListAction action;

  @override
  String toString() => 'FeatureSheetPlaces($action)';
}

/// Opens feature [featureId]'s sheet over the map (S03-10 AC1). It returns
/// [FeatureSheetResult.move] when "Move" was tapped,
/// [FeatureSheetResult.editShape] for "Edit shape" (S03-11 AC6), else null. "Edit", "Log
/// work here", "Remove" and "It's back" are done from the sheet (S05-5). Its messages show
/// through [onMessage], the Map tab's messenger (S04-32 AC1).
///
/// With [visit], the sheet shows the feature as the map on that date draws
/// it (S05-12); with [notThereOn], it says "It wasn't on the map on Mar 3,
/// 2021." (S05-12 AC2 (c)).
Future<FeatureSheetResult?> showFeatureSheet(
  BuildContext context, {
  required String propertyId,
  required String featureId,
  MapOnDate? visit,
  DateTime? notThereOn,
  ValueChanged<String>? onMessage,
}) => showModalBottomSheet<FeatureSheetResult>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => FeatureSheet(
    propertyId: propertyId,
    featureId: featureId,
    visit: visit,
    notThereOn: notThereOn,
    onMessage: onMessage,
  ),
);

/// Feature [featureId]'s linked entries that aren't deleted, latest start
/// date first (S03-10 AC2).
final featureEntriesProvider = StreamProvider.autoDispose
    .family<List<LogEntry>, String>(
      (ref, featureId) => ref
          .watch(entryFeatureRepositoryProvider)
          .watchEntriesForFeature(featureId),
      retry: noRetry,
    );

/// A property and one of its features: the key of [featureEntryRowsProvider].
typedef FeatureKey = ({String propertyId, String featureId});

/// The sheet's "Log entries" as Entries rows (S01-11 AC12), each named and
/// marked for its own year, as the Entries tab shows it.
final featureEntryRowsProvider = Provider.autoDispose
    .family<AsyncValue<List<EntryRow>>, FeatureKey>((ref, key) {
      final entries = ref.watch(featureEntriesProvider(key.featureId));
      final plans = ref.watch(propertyPlansProvider(key.propertyId));
      final today = ref.watch(todayProvider);
      for (final value in [entries, plans]) {
        if (value case AsyncError(:final error, :final stackTrace)) {
          return AsyncError(error, stackTrace);
        }
      }
      if (!entries.hasValue || !plans.hasValue) return const AsyncLoading();
      // S07-7 AC10: the census entries' lines, in one query for the list.
      final infos = [for (final entry in entries.requireValue) entry.toInfo()];
      final lines = watchCensusLines(ref, key.propertyId, infos);
      if (!lines.hasValue) return const AsyncLoading();
      final kinds = watchCensusKinds(ref, key.propertyId, infos);
      final all = plans.requireValue;
      final retired = <int, List<RetiredPractice>>{};
      return AsyncData([
        for (final entry in entries.requireValue)
          ...entryRows(
            year: entry.startDate.year,
            plan: all.forYear(entry.startDate.year, today),
            plans: all,
            entries: [entry.toInfo()],
            localTime: (utc) => utc.toLocal(),
            retired: retired.putIfAbsent(
              entry.startDate.year,
              () => all.retiredIn(entry.startDate.year, today),
            ),
            censusLines: lines.requireValue,
            censusKinds: kinds,
          ),
      ]);
    });

/// The sheet of a feature tapped on the map (S03-10 AC1 to AC3, AC6, AC7):
/// its name, type and activity, practice, notes and measurement, the
/// buttons, and its log entries. It follows the feature as it changes, and
/// closes when the feature is deleted.
class FeatureSheet extends ConsumerStatefulWidget {
  const FeatureSheet({
    super.key,
    required this.propertyId,
    required this.featureId,
    this.visit,
    this.notThereOn,
    this.onMessage,
  });

  final String propertyId;
  final String featureId;

  /// The date the map visits (S05-12): the sheet shows the feature as the
  /// map on that date draws it, and its tools ask about that place (S05-10
  /// AC8, S05-14 AC4). Null for the view the saved filter chooses.
  final MapOnDate? visit;

  /// The date a link asked for, when the feature wasn't on the map that
  /// day: "It wasn't on the map on Mar 3, 2021." (S05-12 AC2 (c)).
  final DateTime? notThereOn;

  /// Shows the sheet's messages ("Entry saved", a failed delete) in the Map
  /// tab's own messenger, so the map's overlays lift over them (S04-32
  /// AC1). Without it, they show in the nearest messenger.
  final ValueChanged<String>? onMessage;

  @override
  ConsumerState<FeatureSheet> createState() => _FeatureSheetState();
}

class _FeatureSheetState extends ConsumerState<FeatureSheet>
    with SheetAsking<FeatureSheet> {
  /// The sheet is closing: nothing more is done from it.
  var _closing = false;

  /// One action at a time.
  var _busy = false;

  FeatureKey get _key =>
      (propertyId: widget.propertyId, featureId: widget.featureId);

  /// The service that counts this feature's photos being prepared, and
  /// its changes, so the placeholders follow photos picked on an earlier
  /// sheet too (S04-26 AC4).
  late final FeatureService _features;
  late final StreamSubscription<String> _preparingChanged;

  /// The once-only photo messages, once while this sheet is open (S03-15
  /// AC7, AC16; S04-39 AC5), as the entry form keeps its own. A flow that
  /// ends after the sheet closed still uses them; a sheet opened again
  /// starts afresh.
  final _notices = PhotoNotices();

  @override
  void initState() {
    super.initState();
    _features = ref.read(featureServiceProvider);
    _preparingChanged = _features.photosPreparingChanged.listen((id) {
      if (id == widget.featureId && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_preparingChanged.cancel());
    super.dispose();
  }

  /// Where the sheet's messages go: [FeatureSheet.onMessage], else the
  /// nearest messenger. Read before an await, as a messenger is.
  ValueChanged<String> _messages() {
    if (widget.onMessage case final show?) return show;
    final messenger = ScaffoldMessenger.maybeOf(context);
    return (message) =>
        messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  /// The sheet's own messenger, for a failure while the sheet stays open
  /// (S04-34 AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// Where a failure from the sheet shows: over the sheet while it is
  /// open, where it can be read (S04-34 AC7); else as [_messages]. Read
  /// before an await, as a messenger is.
  ValueChanged<String> _failures() {
    final elsewhere = _messages();
    return (message) {
      if (_sheetMessenger.currentState?.show(message) ?? false) return;
      elsewhere(message);
    };
  }

  /// "Show" on "Your filters hide this feature." (S04-31 AC3): a filter
  /// that can't be saved says so over the sheet, and the line stays
  /// (S04-34 AC6).
  Future<void> _showHidden(MapFeatureInfo feature) async {
    final show = _failures();
    // No check: only a failure is said, over the sheet or, once it has
    // closed, in the Map tab, whatever shows by then (S04-34 AC6).
    final shown = await showHiddenFeature(
      ref,
      widget.propertyId,
      feature,
      onDate: widget.visit != null,
    );
    if (!shown) show(photoChangeFailedMessage);
  }

  /// Closes the sheet with [result], once. It pops only while the sheet's
  /// route is current (D04-17), as the boundary sheet's close for a
  /// boundary deleted elsewhere does: the post-frame close for a feature
  /// deleted elsewhere can run after the Map tab has popped the sheet, and
  /// a pop then would pop the Map tab's page.
  void _close([FeatureSheetResult? result]) {
    if (_closing || !ask().still) return;
    _closing = true;
    Navigator.of(context).pop(result);
  }

  /// "Log work here" (AC7, S15-5): the form for the one practice of the
  /// plan for today's year the place is [usedFor], else "Pick a practice"
  /// (with none, or several); either way,
  /// "Location on map" starts with the feature.
  Future<void> _logWorkHere(
    MapFeatureInfo feature,
    PropertyPlans plans,
    Set<String> usedFor,
  ) async {
    final key = logWorkPracticeKey(
      usedFor,
      plans: plans,
      today: ref.read(todayProvider),
    );
    final location = key == null
        ? AppRoutes.logPickAt(feature.id)
        : AppRoutes.logPractice(
            key,
            dateToday: true,
            propertyId: widget.propertyId,
            mapFeatureId: feature.id,
          );
    final show = _messages();
    // No check: "Entry saved" is said in the Map tab, in a messenger read
    // before the wait, whatever shows by then (S04-32 AC1).
    final saved = await _run(() => context.push<bool>(location));
    if (saved == true) show(FeatureSheetTexts.entrySaved);
  }

  /// "Edit" (AC4): the feature form with the saved values. The sheet stays
  /// open and shows the saved changes. From a past year's [view], the route
  /// names the year, and the form says what isn't kept by year (S05-11
  /// AC7).
  /// "Edit": the feature's form. Its "Remove" (S09-2, M2: "Remove" is
  /// inside Edit) comes back here and runs the sheet's own "Remove", asking
  /// about the place the view shows ([question]).
  Future<void> _edit(
    MapFeatureInfo feature,
    MapShown view, {
    required PlaceQuestion? question,
    required int linkedEntries,
  }) async {
    final year = switch (view) {
      YearMap(:final year) when isPastYear(view, ref.read(todayProvider)) =>
        year,
      _ => null,
    };
    final asked = ask();
    final result = await _run(
      () => context.push<Object?>(
        AppRoutes.editMapFeature(feature.id, year: year),
      ),
    );
    if (!asked.still) return;
    if (result is FeatureFormRemove) {
      await _remove(feature, question, linkedEntries);
    }
  }

  /// Photos being prepared for this feature, from this sheet or one closed
  /// meanwhile: shown as placeholders until they are saved (S03-17 AC2),
  /// and counted by feature id in [FeatureService] (S04-26 AC4).
  int get _preparing => _features.photosPreparing(widget.featureId);

  /// "Add photos" (S03-17 AC1, AC2): S03-15's sheet; the photos are saved
  /// to the feature as soon as they are prepared, by a service that
  /// outlives this sheet, so closing it meanwhile still saves them, and
  /// still counts them until then (S04-26 AC4, AC5).
  ///
  /// While the sheet is closing ("Delete" or a change of place writing),
  /// nothing opens: a sheet over it would keep it from closing when the
  /// write ends, and leave it open and empty until Back (S05-5 AC8,
  /// v0.4.0 observation 120).
  Future<void> _addPhotos(List<PhotoItem> saved) async {
    if (_closing) return;
    final features = _features;
    final intake = ref.read(photoIntakeProvider);
    final featureId = widget.featureId;
    // The flow's messages, "2 photos added" included, show in the Map
    // tab's messenger when the map gave one (S04-32 AC1, D04-10).
    final onMessage = widget.onMessage;
    PhotoPreparation? preparation;
    try {
      await addPhotos(
        context,
        ref,
        target: PhotoIntakeTarget(
          kind: PhotoTarget.feature,
          propertyId: widget.propertyId,
          existing: [
            for (final item in saved)
              if (item.contentHash case final hash?)
                (contentHash: hash, isDeleted: false),
          ],
          // Photos still being prepared count toward the 20 (D03-172),
          // those of a sheet closed meanwhile too (S04-26 AC4).
          reserved: features.photosPreparing(featureId),
        ),
        notices: _notices,
        onMessage: onMessage,
        onPicked: (count, _) {
          preparation = features.startPreparing(featureId, count);
        },
        onPrepared: (photos) async {
          try {
            if (photos.isEmpty) return const PreparedOutcome();
            // No check: the photos are the feature's whatever shows, and
            // the flow that asked outlives the sheet (S04-26 AC4).
            final stored = await features.addPhotos(
              featureId,
              photos,
              preparation: preparation,
            );
            // The feature was deleted meanwhile: they went with it, as its
            // delete dialog said, so nothing is said of them, gallery copy
            // included (S04-36 AC4, D04-11).
            if (stored.any((row) => row.deletedAt != null)) {
              return const PreparedOutcome.storedDeleted();
            }
            return PreparedOutcome([photosAddedMessage(photos.length)]);
          } on Object catch (error) {
            // A refusal or a failed save (S04-35 AC16); anything else is a
            // bug and surfaces.
            if (!isWriteRefusal(error)) rethrow;
            // Not saved: their files go now, not with the sweep. A refusal
            // (the feature filled meanwhile, D03-172) says why.
            try {
              await intake.discard(photos);
            } on Exception {
              // The sweep takes them later.
            }
            // None was stored, so nothing says it was added (S04-39).
            // The count given to the save, not the number picked: "The
            // photos couldn't be added." for two or more (S04-34 AC8). The
            // limit's message is chosen by the refusal's reason, never by
            // the error's class (S05-21 AC2, D45).
            return PreparedOutcome.notStored([
              refusalReason(error) == WriteRefusalReason.limit
                  ? overLimitMessage(PhotoTarget.feature, photos.length)
                  : photosNotAddedMessage(photos.length),
            ]);
          } finally {
            preparation?.end();
          }
        },
      );
    } finally {
      // Preparing failed, or ended any other way: never left counted
      // (S04-26 AC5).
      preparation?.end();
    }
  }

  /// Opens the viewer at [item], in its saved mode (S03-17 AC3).
  Future<void> _openPhoto(PhotoItem item) async {
    final show = _messages();
    // No check: "Photo deleted" is said in the Map tab, in a messenger read
    // before the wait, whatever shows by then (S04-32 AC1).
    final result = await _run(
      () => context.push<Object?>(
        AppRoutes.featurePhoto(widget.featureId, item.id),
      ),
    );
    if (result == photoViewerDeletedLast) show(photoDeletedMessage);
  }

  /// "Remove" (S05-5 AC1 to AC3; S05-14 AC1 to AC4): "Remove Feeder 4?"
  /// (on a past year "Change the 2023 map?"), asked about [question]'s
  /// place (taken from the view as the box opens, D40; null when the view
  /// hasn't the feature, and then only "Delete" is offered). "No longer
  /// there" and "It wasn't there yet" write from their date; "Delete"
  /// closes the box and asks today's "Delete Feeder 4?" ([_delete]). The
  /// answer is used only while the sheet's route is current (D44).
  Future<void> _remove(
    MapFeatureInfo feature,
    PlaceQuestion? question,
    int linkedEntries,
  ) async {
    final entries =
        ref.read(featureEntriesProvider(feature.id)).value ?? const [];
    final asked = ask();
    final answer = await _run(
      () => showDialog<RemoveAnswer>(
        context: context,
        builder: (context) => RemoveFeatureDialog(
          name: feature.name,
          question: question,
          entryDates: [for (final entry in entries) entry.startDate],
        ),
      ),
    );
    if (!asked.still) return;
    switch (answer) {
      case RemoveDelete():
        await _delete(feature, linkedEntries);
      case RemoveNoLongerThere(:final date) when question != null:
        await _noLongerThere(feature, question, date);
      case RemoveNotThereYet(:final date) when question != null:
        await _notThereYet(feature, question, date);
      case RemoveNoLongerThere() || RemoveNotThereYet() || null:
        return;
    }
  }

  /// "No longer there" from [date] (S05-5 AC2, S05-14 AC3): a "not there"
  /// place after [question]'s place shown, named with the dates the box
  /// showed (D40, S05-9's `notThereFrom`), asked on the view the box asked
  /// about. The feature, its entries and its photos are kept. Saved, "Feeder
  /// 4 is off the map from …" shows ([_saveChange]).
  Future<void> _noLongerThere(
    MapFeatureInfo feature,
    PlaceQuestion question,
    DateTime date,
  ) {
    final places = ref.read(mapFeatureRepositoryProvider).places;
    return _saveChange(
      () => places.notThereFrom(
        feature.id,
        ShownDates.of(question.shown),
        date: date,
        view: question.view,
      ),
      RemoveTexts.offTheMap(feature.name, date),
    );
  }

  /// "It wasn't there yet" on a past year (S05-14 AC2; Q202): [question]'s
  /// place shown, the feature's first, begins on [date], named with the
  /// dates the box showed (D40, S05-9's `setDate` with the view). Saved,
  /// "Feeder 4 is on the map from …" shows ([_saveChange]).
  Future<void> _notThereYet(
    MapFeatureInfo feature,
    PlaceQuestion question,
    DateTime date,
  ) {
    final places = ref.read(mapFeatureRepositoryProvider).places;
    return _saveChange(
      () => places.setDate(
        feature.id,
        ShownDates.of(question.shown),
        date,
        view: question.view,
      ),
      RemoveTexts.onTheMapFrom(feature.name, date),
    );
  }

  /// "It's back" (S05-5 AC5, S05-14 AC5): "Put Feeder 4 back on the map?"
  /// about [question]'s place, followed by "not there" and nothing else, in
  /// any view; "Put it back" adds a place from its date with the shape the
  /// feature last had (S05-9's `back`). Saved, "Feeder 4 is back from …"
  /// shows ([_saveChange]); the view stays.
  Future<void> _back(MapFeatureInfo feature, PlaceQuestion question) async {
    final places = ref.read(mapFeatureRepositoryProvider).places;
    final asked = ask();
    final date = await _run(
      () => showDialog<DateTime>(
        context: context,
        builder: (context) =>
            BackDialog(name: feature.name, question: question),
      ),
    );
    if (!asked.still || date == null) return;
    await _saveChange(
      () => places.back(feature.id, ShownDates.of(question.shown), date: date),
      RemoveTexts.isBack(feature.name, date),
    );
  }

  /// Runs a change of place from the sheet ("No longer there", "It wasn't
  /// there yet", "It's back"; S05-5 AC2, AC5, AC6, AC8; S05-14 AC2, AC3,
  /// AC5, AC6). The sheet is closing while [write] runs, so nothing more is
  /// done from it (S05-5 AC8). Saved, the sheet closes (only while its
  /// route is current, D04-17) and [message] shows in the Map tab, whose
  /// view stays as it was (design 6.1, "What the map shows afterward"). A
  /// failed or refused write says "The change couldn't be saved." over the
  /// sheet, which stays open and works (S04-34 AC7).
  Future<void> _saveChange(
    Future<void> Function() write,
    String message,
  ) async {
    final show = _failures();
    final done = _messages();
    final navigator = Navigator.of(context);
    final asked = ask();
    _closing = true;
    final saved = await writeSucceeded(write);
    if (!asked.still) {
      // The Map tab has popped the sheet meanwhile: a pop would pop its
      // page (D04-17). A failure still says so.
      if (!saved) {
        _closing = false;
        show(photoChangeFailedMessage);
      }
      return;
    }
    if (!saved) {
      _closing = false;
      show(photoChangeFailedMessage);
      return;
    }
    navigator.pop();
    done(message);
  }

  /// "Delete", from "Remove Feeder 4?" (AC6; S05-5 AC3): "Delete Feeder
  /// 4?", unchanged, then a soft delete, with its photos (S03-17 AC5). Its
  /// links to entries stay, so the entries still name it (Q110), and they
  /// keep their own photos. "Cancel" goes back to the sheet.
  Future<void> _delete(MapFeatureInfo feature, int linkedEntries) async {
    final photos =
        ref.read(featurePhotosProvider(feature.id)).value ?? const [];
    // Those being prepared go with it too (S04-36 AC3); the gallery copies
    // are only known for saved ones.
    final withPhotos = deletedWithText(
      photos.length + _preparing,
      anyInGallery: photos.any((photo) => photo.hasGalleryCopy),
    );
    final asked = ask();
    final navigator = Navigator.of(context);
    final confirmed = await _run(
      () => showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(deleteFeatureTitle(feature.name)),
          content: Text(
            [
              deleteFeatureMessage(linkedEntries),
              if (withPhotos.isNotEmpty) withPhotos,
            ].join(' '),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(FeatureSheetTexts.cancel),
            ),
            TextButton(
              style: destructiveTextStyle(context),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(FeatureSheetTexts.delete),
            ),
          ],
        ),
      ),
    );
    if (!asked.still || confirmed != true) return;
    final show = _failures();
    _closing = true;
    // A refusal (an `ArgumentError` or a `StateError`) says so as a failed
    // write does; the sheet stays open, and the message shows over it
    // (S04-34 AC7).
    final deleted = await writeSucceeded(
      () => ref.read(featureServiceProvider).softDelete(feature.id),
    );
    if (!asked.still) {
      // The Map tab has popped the sheet meanwhile (another property
      // became current): it stays mounted for its exit animation, and a
      // pop would pop the Map tab's page (D04-17). A failure still says
      // so.
      if (!deleted) {
        _closing = false;
        show(FeatureSheetTexts.deleteFailed);
      }
      return;
    }
    if (!deleted) {
      _closing = false;
      show(FeatureSheetTexts.deleteFailed);
      return;
    }
    navigator.pop();
  }

  /// "Where it's been" (S05-6 AC1): the list of the feature's places, over
  /// the sheet, in every view. Its "Change date" and "Remove this change"
  /// write from the list, which stays open; "Show", "Fix position" (or "Fix
  /// the outline") and "Add an earlier place" close it, and then the sheet,
  /// with the list's choice, which the map carries out (D04-17: only while
  /// the sheet's route is current).
  Future<void> _openPlaces() async {
    final asked = ask();
    final action = await _run(
      () => showPlacesSheet(
        context,
        propertyId: widget.propertyId,
        featureId: widget.featureId,
      ),
    );
    if (!asked.still) return;
    if (action == null) {
      // Built again, so a feature deleted while the list showed closes the
      // sheet now that its route is current.
      setState(() {});
      return;
    }
    _close(FeatureSheetPlaces(action));
  }

  /// "Check this box" (S17-6): the box screen on this box, by its route
  /// (D10), in today's round or a new one.
  Future<void> _checkBox() => _run(
    () => context.push<void>(
      AppRoutes.checkBox(widget.propertyId, widget.featureId),
    ),
  );

  /// "Visible acres" (S07-6 AC1): the route's measurements, over the Map
  /// tab. The sheet stays open and shows the line for what was saved.
  Future<void> _openVisibleAcres() => _run(
    () => context.push<Object?>(AppRoutes.routeVisibility(widget.featureId)),
  );

  /// A line's visible acres on the sheet (S07-6 AC1, AC6): for a spotlight
  /// route, and for another line once it has a live measurement; null for
  /// a point or an area, and for a line without one. [line] is null while
  /// the measurements load. The line reads the measurement in effect on
  /// the date the map shows the route for ([routeDateShown]). Measurements
  /// that can't be read say "This feature couldn't be loaded." in the
  /// line, with no "Visible acres" button, for any line (D07-3): an error
  /// isn't loading.
  _RouteAcres? _routeAcres(
    MapFeatureInfo feature,
    Place? place,
    MapShown view,
    DateTime today,
  ) {
    if (feature.type.kind != GeometryKind.line) return null;
    final measured = ref.watch(routeMeasurementsProvider(feature.id));
    if (measured.hasError) return const _RouteAcres.unreadable();
    final rows = measured.value;
    final spotlight = feature.type == MapFeatureType.spotlightRoute;
    if (!spotlight && (rows == null || rows.isEmpty)) return null;
    if (rows == null) return const _RouteAcres(line: null, advice: null);
    final history = featureHistory(feature);
    final date = routeDateShown(view, place: place, today: today);
    final measurements = routeRuleMeasurements(rows);
    final acres = runAcres(
      measurementInEffect(measurements, date),
      mappedLengthMeters: mappedLengthMetersOn(history, date),
    );
    return _RouteAcres(
      line: sheetAcresLine(acres),
      advice: routeChangedAdvice(
        shapeChangedOn: routeShapeChangedOn(history),
        measurements: measurements,
      ),
    );
  }

  /// What a box is for, "For Eastern bluebird" (S17-2); null for any other
  /// place, for a nest box that doesn't say, and until both can be read.
  String? _forLine(MapFeatureInfo feature) {
    if (!boxTypes.contains(feature.type)) return null;
    final targets = ref.watch(targetSpeciesProvider(widget.propertyId)).value;
    final species = ref
        .watch(propertySpeciesListProvider(widget.propertyId))
        .value;
    if (targets == null || species == null) return null;
    final key = boxTargetSpecies(feature.type, targets[feature.id]);
    return key == null ? null : boxForLine(species.info(key).name);
  }

  /// A box's last check up to [date], the day the map shows it for, and that
  /// year's line when it was checked more than once in it (S17-7); none for
  /// any other place, and until all of it can be read.
  List<String> _boxLines(MapFeatureInfo feature, DateTime date) {
    if (!boxTypes.contains(feature.type)) return const [];
    final propertyId = widget.propertyId;
    final checks = ref.watch(boxChecksProvider(propertyId)).value;
    final species = ref.watch(propertySpeciesListProvider(propertyId)).value;
    final year = date.year;
    final box = ref
        .watch(nestBoxSeasonProvider((propertyId: propertyId, year: year)))
        ?.box(feature.id);
    if (checks == null || species == null) return const [];
    final last = lastBoxCheck(feature.id, checks, date: date);
    return [
      if (last != null) boxLastCheckLine(last, species, date: date),
      if (box != null && box.checks.length > 1)
        '$year: ${boxYearLine(box, species)}',
    ];
  }

  /// Copies a point's coordinates (S09-2, M3) and says so over the sheet.
  Future<void> _copy(String text) async {
    final asked = ask();
    await Clipboard.setData(ClipboardData(text: text));
    if (!asked.still) return;
    _sheetMessenger.currentState?.show(FeatureSheetTexts.coordinatesCopied);
  }

  Future<T?> _run<T>(Future<T?> Function() action) async {
    if (_busy || _closing) return null;
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      SheetMessenger(key: _sheetMessenger, child: _content(context));

  Widget _content(BuildContext context) {
    final features = ref.watch(
      mapShownFeaturesProvider((
        propertyId: widget.propertyId,
        visit: widget.visit,
      )),
    );
    final plans = ref.watch(propertyPlansProvider(widget.propertyId));
    final uses = ref.watch(placeUsesProvider(widget.propertyId));
    if (features.hasError || plans.hasError || uses.hasError) {
      return const _Padded(Text(FeatureSheetTexts.loadFailed));
    }
    if (!features.hasValue || !plans.hasValue || !uses.hasValue) {
      return const _Padded(Center(child: CircularProgressIndicator()));
    }
    final resolved = features.requireValue;
    // The feature as the view draws it, with the place shown (S05-3 AC6);
    // when the view hasn't it (opened from an entry), where it last stood,
    // with no line (QA round 4, observation 25).
    final inView = resolved.inView(widget.featureId);
    final stored = resolved.stored(widget.featureId);
    final Place? place = inView?.place;
    MapFeatureInfo? feature = inView?.item;
    if (feature == null && stored != null) {
      final last = lastStood(featureHistory(stored));
      feature = last == null ? stored : featureAt(stored, last);
    }
    if (feature == null) {
      // Deleted, here or elsewhere: the sheet closes, after the frame and
      // only while its route is current (D04-17).
      if (!_closing) {
        final asked = ask();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (asked.still) _close();
        });
      }
      return const SizedBox(height: 120);
    }
    final usedFor = uses.requireValue.practicesOf(feature.id);
    final rows = ref.watch(featureEntryRowsProvider(_key));
    final photos = ref.watch(featurePhotosProvider(widget.featureId)).value;
    // Opened from an entry while the filters hide it (S04-31 AC3); the
    // line goes once the feature is on the map again.
    final filter = ref.watch(mapFilterProvider(widget.propertyId)).value;
    final years = ref
        .watch(entryYearsByFeatureProvider(widget.propertyId))
        .value;
    // Hidden by the year chosen (not there that year) or by the other
    // filters (S05-3 AC8); on a date, by the filters other than the year
    // (S05-12 AC3). A feature that isn't on today's map with "Any year"
    // isn't hidden by a filter.
    final applied = filter == null ? null : filterIn(resolved.view, filter);
    final hidden =
        applied != null &&
        years != null &&
        (place == null ? applied.year != null : applied.hides(feature, years));
    // Every tool of the sheet is on in every view: "Move" and "Edit shape"
    // since S05-10, "Remove" and "It's back" since S05-14, each asking
    // about the place the view shows.
    final today = ref.watch(todayProvider);
    final line = place == null ? null : placeLine(place, resolved.view);
    // The question "Remove" and "It's back" ask, about the place the view
    // shows (D40); none when the view hasn't the feature.
    final question = place == null
        ? null
        : PlaceQuestion(
            shown: place,
            view: resolved.view,
            today: today,
            addedOn: feature.addedOn,
          );
    // "It's back" beside "Removed Jun 2, 2026" when the place shown is
    // followed by "not there" and nothing else, with a day left to put it
    // back on (S05-5 AC5, `offerBack`).
    final offersBack = question != null && offerBack(question).isOffered;
    final notThereOn = widget.notThereOn;
    final routeAcres = _routeAcres(feature, place, resolved.view, today);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (hidden)
            _HiddenByFilters(onShow: () => unawaited(_showHidden(feature!))),
          _Details(
            feature: feature!,
            choices: ref.watch(
              symbolChoicesOrDefaultsProvider(widget.propertyId),
            ),
            usedFor: placeUsesText(
              placeUsesOf(usedFor, plans: plans.requireValue, today: today),
            ),
            forLine: _forLine(feature),
            boxLines: _boxLines(
              feature,
              routeDateShown(resolved.view, place: place, today: today),
            ),
            placeLine: line,
            acresLine: routeAcres?.line,
            acresAdvice: routeAcres?.advice,
            notThereLine: notThereOn == null
                ? null
                : FeatureSheetTexts.wasntOnMap(notThereOn),
            // In every view (S05-5 AC5, S05-14 AC5).
            showBack: offersBack,
            onBack: question == null ? null : () => _back(feature!, question),
          ),
          _Buttons(
            feature: feature,
            onLogWork: () =>
                _logWorkHere(feature!, plans.requireValue, usedFor),
            // S17-6: a nest box or a bat house there today, in any view.
            onCheckBox:
                boxTypes.contains(feature.type) && isThereOn(feature, today)
                ? _checkBox
                : null,
            onEdit: () => _edit(
              feature!,
              resolved.view,
              question: question,
              linkedEntries: rows.value?.length ?? 0,
            ),
            onMove: () => _close(FeatureSheetResult.move),
            onEditShape: () => _close(FeatureSheetResult.editShape),
            // In every view: the sheet has no gate left (S05-14).
            onPlaces: _openPlaces,
            onVisibleAcres: routeAcres == null || routeAcres.unreadable
                ? null
                : _openVisibleAcres,
          ),
          // S03-17 AC1: below the notes; after S03-10's buttons, so they
          // stay in the sheet's first view.
          if (photos != null) ...[
            const Divider(height: 32),
            PhotoSection(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              items: [
                ...photos,
                for (var i = 0; i < _preparing; i++)
                  PhotoItem.preparing(
                    'preparing-$i',
                    propertyId: widget.propertyId,
                  ),
              ],
              emptyText: noPhotosYet,
              onOpen: _openPhoto,
              onAdd: () => _addPhotos(photos),
            ),
          ],
          const Divider(height: 32),
          _Entries(rows: rows),
          if (feature.geometry case PointGeometry(:final point))
            _Coordinates(
              text: formatCoordinates(point),
              onCopy: () => unawaited(_copy(formatCoordinates(point))),
            ),
        ],
      ),
    );
  }
}

/// A point's coordinates at the sheet's foot (S09-2, M3): small gray text
/// and a button that copies them.
class _Coordinates extends StatelessWidget {
  const _Coordinates({required this.text, required this.onCopy});

  final String text;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('feature-sheet-coordinates'),
      padding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
      child: Row(
        children: [
          Expanded(child: Text(text, style: theme.secondaryText)),
          IconButton(
            key: const ValueKey('feature-sheet-copy-coordinates'),
            tooltip: FeatureSheetTexts.copyCoordinates,
            onPressed: onCopy,
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.all(24), child: child);
}

/// "Your filters hide this feature." with "Show" (S04-31 AC3), at the top
/// of the sheet of a feature the filters keep off the map.
class _HiddenByFilters extends StatelessWidget {
  const _HiddenByFilters({required this.onShow});

  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('feature-sheet-hidden'),
      padding: const EdgeInsets.fromLTRB(24, 0, 16, 8),
      child: Row(
        children: [
          Icon(
            Icons.filter_alt_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              MapFilterTexts.hidesFeature,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onShow,
            child: const Text(MapFilterTexts.show),
          ),
        ],
      ),
    );
  }
}

/// The name, "Feeder · Supplemental food", practice, notes and measurement
/// (AC1, AC3).
class _Details extends StatelessWidget {
  const _Details({
    required this.feature,
    required this.choices,
    required this.usedFor,
    this.forLine,
    this.boxLines = const [],
    this.placeLine,
    this.acresLine,
    this.acresAdvice,
    this.notThereLine,
    this.showBack = false,
    this.onBack,
  });

  final MapFeatureInfo feature;

  /// The property's own icons (S04-9).
  final SymbolChoices choices;

  /// The practices it is used for (`placeUsesText`); null for none.
  final String? usedFor;

  /// What a box is for: "For Eastern bluebird" (S17-2); null for none.
  final String? forLine;

  /// A box's last check, and its year (S17-7).
  final List<String> boxLines;

  /// The line for the place shown: "Here since Jun 14, 2022", "Removed Jun
  /// 2, 2025" and so on (S05-3 AC6); null for none.
  final String? placeLine;

  /// A route's visible acres on the date the map shows it for: "420.00
  /// visible acres, from the beginning" or "Visible acres not measured
  /// yet" (S07-6 AC1); null for none.
  final String? acresLine;

  /// "The route changed on Jun 1, 2027, after its visible acres were
  /// measured. Measure again." under it (S07-6 AC6); null for none.
  final Advice? acresAdvice;

  /// "It wasn't on the map on Mar 3, 2021." (S05-12 AC2 (c)); null for
  /// none.
  final String? notThereLine;

  /// Whether "It's back" shows, under the place line "Removed Jun 2,
  /// 2026" (S05-5 AC5; design 6.1: the button sits beside that line).
  final bool showBack;

  /// "It's back"; null when the view hasn't the feature (it then has no
  /// place line, so the button doesn't show).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final measure = featureMeasure(feature);
    final advice = measure.advice;
    final notes = feature.notes;
    final usedFor = this.usedFor;
    final forLine = this.forLine;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FeatureBadge(
                picture: choices.pictureFor(
                  featureSymbol(feature.type, feature.activity),
                ),
                activity: feature.activity,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feature.name,
                      key: const ValueKey('feature-sheet-name'),
                      style: theme.textTheme.titleLarge,
                    ),
                    Text(
                      featureKindLine(feature.type, feature.activity),
                      key: const ValueKey('feature-sheet-kind'),
                      style: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // S09-2 (M3): no "No practice" line.
          if (usedFor != null)
            _Line(
              key: const ValueKey('feature-sheet-practice'),
              icon: Icons.assignment_outlined,
              text: UsedForTexts.line(usedFor),
            ),
          if (forLine != null)
            _Line(
              key: const ValueKey('feature-sheet-for-species'),
              icon: Icons.pets,
              text: forLine,
            ),
          for (final (i, line) in boxLines.indexed)
            _Line(
              key: ValueKey('feature-sheet-box-$i'),
              icon: Icons.fact_check_outlined,
              text: line,
            ),
          if (notes != null)
            _Line(
              key: const ValueKey('feature-sheet-notes'),
              icon: Icons.notes,
              text: notes,
            ),
          // A point's coordinates are at the sheet's foot, small, with
          // a copy button (S09-2, M3); a line's length and an area's acres
          // stay here.
          if (feature.geometry is! PointGeometry)
            _Line(
              key: const ValueKey('feature-sheet-measure'),
              icon: switch (feature.geometry) {
                null => Icons.help_outline,
                PointGeometry() => Icons.place_outlined,
                LineGeometry() => Icons.straighten,
                AreaGeometry() => Icons.square_foot,
              },
              text: measure.text,
              below: advice == null
                  ? null
                  : AdviceView(
                      advice,
                      key: const ValueKey('feature-sheet-area-advice'),
                    ),
            ),
          if (acresLine case final line?)
            _Line(
              key: const ValueKey('feature-sheet-visible-acres'),
              icon: Icons.visibility_outlined,
              text: line,
              below: switch (acresAdvice) {
                null => null,
                final advice => AdviceView(
                  advice,
                  key: const ValueKey('feature-sheet-route-changed'),
                ),
              },
            ),
          if (placeLine case final line?)
            _Line(
              key: const ValueKey('feature-sheet-place-line'),
              icon: Icons.history,
              text: line,
              below: showBack
                  ? Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        key: const ValueKey('feature-sheet-its-back'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: onBack,
                        icon: const Icon(Icons.undo),
                        label: const Text(RemoveTexts.itsBack),
                      ),
                    )
                  : null,
            ),
          if (notThereLine case final line?)
            _Line(
              key: const ValueKey('feature-sheet-not-there'),
              icon: Icons.event_busy_outlined,
              text: line,
            ),
        ],
      ),
    );
  }
}

/// One line of the details: an icon, [text], and [below] under it.
class _Line extends StatelessWidget {
  const _Line({super.key, required this.icon, required this.text, this.below});

  final IconData icon;
  final String text;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final below = this.below;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(text, style: theme.textTheme.bodyLarge),
                if (below != null) ...[const SizedBox(height: 4), below],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Log work here", full width; under it one row of icon-and-word
/// buttons (S09-2, M2): "Edit" (with "Remove" inside it), "Move" (a point
/// with a shape this version can read) or "Edit shape" (a line, or an
/// area of one part with no holes, S03-11 AC6, Q103), "History" (S05-6's
/// "Where it's been") and a route's "Visible acres" (S07-6 AC1). Each is
/// at least 48 dp; their words shrink to fit rather than wrap (D47). On in
/// every view (S05-10, S05-14).
class _Buttons extends StatelessWidget {
  const _Buttons({
    required this.feature,
    required this.onLogWork,
    this.onCheckBox,
    required this.onEdit,
    required this.onMove,
    required this.onEditShape,
    required this.onPlaces,
    this.onVisibleAcres,
  });

  final MapFeatureInfo feature;
  final VoidCallback onLogWork;

  /// "Check this box" (S17-6), under "Log work here"; null for none.
  final VoidCallback? onCheckBox;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final VoidCallback onEditShape;
  final VoidCallback onPlaces;

  /// "Visible acres" (S07-6 AC1), beside "History"; null for none.
  final VoidCallback? onVisibleAcres;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _SheetAction(
        icon: Icons.edit_outlined,
        label: FeatureSheetTexts.edit,
        onPressed: onEdit,
      ),
      if (feature.geometry is PointGeometry)
        _SheetAction(
          icon: Icons.open_with,
          label: FeatureSheetTexts.move,
          onPressed: onMove,
        ),
      if (canEditShape(feature.geometry))
        _SheetAction(
          icon: Icons.edit_location_alt_outlined,
          label: FeatureSheetTexts.editShape,
          onPressed: onEditShape,
        ),
      _SheetAction(
        key: const ValueKey('feature-sheet-where-its-been'),
        icon: Icons.history,
        label: FeatureSheetTexts.history,
        tooltip: PlaceListTexts.title,
        onPressed: onPlaces,
      ),
      if (onVisibleAcres case final open?)
        _SheetAction(
          key: const ValueKey('feature-sheet-visible-acres-button'),
          icon: Icons.visibility_outlined,
          label: VisibleAcresTexts.title,
          onPressed: open,
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpace.primaryAction),
            ),
            onPressed: onLogWork,
            icon: const Icon(Icons.edit_note),
            label: const Text(FeatureSheetTexts.logWorkHere),
          ),
          if (onCheckBox case final check?) ...[
            const SizedBox(height: AppSpace.s),
            OutlinedButton.icon(
              key: const ValueKey('feature-sheet-check-box'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSpace.minTarget),
              ),
              onPressed: check,
              icon: const Icon(Icons.checklist),
              label: const Text(BoxCheckTexts.checkThisBox),
            ),
          ],
          const SizedBox(height: AppSpace.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final action in actions) Expanded(child: action)],
          ),
        ],
      ),
    );
  }
}

/// One of the sheet's row of actions: its icon over its word, at least
/// 56 dp tall; the word shrinks to fit (S09-2, M2).
class _SheetAction extends StatelessWidget {
  const _SheetAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// A longer name for screen readers and a long press.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
    final tooltip = this.tooltip;
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// A route's line on the sheet and its advice (S07-6 AC1, AC6).
final class _RouteAcres {
  const _RouteAcres({required this.line, required this.advice})
    : unreadable = false;

  /// The route's measurements can't be read (D07-3): the sheet's own
  /// "This feature couldn't be loaded." in the line, and no button.
  const _RouteAcres.unreadable()
    : line = FeatureSheetTexts.loadFailed,
      advice = null,
      unreadable = true;

  /// The line, or null while the measurements load.
  final String? line;
  final Advice? advice;
  final bool unreadable;
}

/// "Log entries" (AC2): the linked entries as Entries rows, or "No log
/// entries yet.". Tapping one opens the Entry screen.
class _Entries extends StatelessWidget {
  const _Entries({required this.rows});

  final AsyncValue<List<EntryRow>> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = this.rows;
    final Widget content;
    if (rows.hasError) {
      content = const _Padded(Text(FeatureSheetTexts.entriesFailed));
    } else if (!rows.hasValue) {
      content = const _Padded(Center(child: CircularProgressIndicator()));
    } else if (rows.requireValue.isEmpty) {
      content = const Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
        child: Text(
          FeatureSheetTexts.noEntries,
          key: ValueKey('feature-sheet-no-entries'),
        ),
      );
    } else {
      final list = rows.requireValue;
      content = Column(
        key: const ValueKey('feature-sheet-entries'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in list.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            EntryTile(row: row),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
          child: Text(
            FeatureSheetTexts.logEntries,
            style: theme.textTheme.titleMedium,
          ),
        ),
        content,
      ],
    );
  }
}
