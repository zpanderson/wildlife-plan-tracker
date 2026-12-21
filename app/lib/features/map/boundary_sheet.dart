import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/today.dart';
import '../../core/data/database.dart';
import '../../core/data/place_writes.dart' show ShownDates;
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/map/boundary.dart';
import '../../core/domain/map/drawing.dart';
import '../../core/domain/map/geometry.dart';
import '../../core/domain/map/map_shown.dart' show MapOnDate;
import '../../core/domain/map/placement_changes.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'boundary_change_box.dart';
import 'map_data.dart';
import '../../core/widgets/destructive.dart';

/// The property boundary's texts (S03-12).
abstract final class BoundaryTexts {
  static const title = 'Property boundary';

  /// "Measures 1,262.4 acres" (S03-12 AC2, AC6).
  static String measures(double acres) => 'Measures ${acresLabel(acres)}';

  /// A stored boundary that fails S03-6 AC4 (S03-12 AC6, O12).
  static const cantBeMeasured = "Measures: Can't be measured";

  /// "Total acres: 1,250", or "Total acres: Not set" (S03-12 AC6).
  static String totalAcres(double? acres) =>
      'Total acres: ${acres == null ? 'Not set' : formatNumber(acres)}';

  static const cancel = 'Cancel';
  static const save = 'Save';
  static const editShape = 'Edit shape';
  static const useAsTotalAcres = 'Use as total acres';
  static const delete = 'Delete boundary';

  /// The offer once the boundary is saved or reshaped (S03-12 AC3, AC4).
  static const offerTitle = "Use the boundary's acreage?";

  /// "Set Hilltop Ranch's total acres to 1,262.4?"
  static String setTotal(String property, double acres) =>
      "Set $property's total acres to ${boundaryAcresNumber(acres)}?";

  /// "Hilltop Ranch's total acres is 1,250. The boundary measures 1,262.4
  /// acres."
  static String replaceTotal(String property, double total, double acres) =>
      "$property's total acres is ${formatNumber(total)}. The boundary "
      'measures ${boundaryAcresNumber(acres)} acres.';

  static const notNow = 'Not now';
  static String keep(double total) => 'Keep ${formatNumber(total)}';
  static String use(double acres) => 'Use ${boundaryAcresNumber(acres)}';

  /// "Wildlife acres (1,300) would be more than the boundary's 1,262.4
  /// acres. Check both in Edit property."
  static String wildlifeTooHigh(double wildlife, double acres) =>
      'Wildlife acres (${formatNumber(wildlife)}) would be more than the '
      "boundary's ${boundaryAcresNumber(acres)} acres. Check both in Edit "
      'property.';
  static const ok = 'OK';

  /// The boundary's sheet on a date (S05-12 AC5; S05-3 AC7 until S05-8).
  static const changeOnToday = "The boundary can be changed on today's map.";

  /// A failed or refused change in the boundary's boxes ("Texts and
  /// labels", "After a change"): its Save and "Add to the 2023 map?" say
  /// [saveFailed]; its delete answers (two on today's map, three on a past
  /// year's) say [deleteFailed].
  static const saveFailed = "The boundary couldn't be saved.";
  static const useFailed = "Total acres couldn't be changed.";
  static const deleteFailed = "The boundary couldn't be deleted.";
}

/// Finish on the boundary (S03-12 AC2): a sheet "Property boundary" with
/// its acreage, "Cancel" and "Save". It returns true for "Save".
Future<bool?> showBoundaryFinishSheet(
  BuildContext context, {
  required AreaGeometry area,
}) => showModalBottomSheet<bool>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => BoundaryFinishSheet(area: area),
);

/// The content of [showBoundaryFinishSheet].
class BoundaryFinishSheet extends StatelessWidget {
  const BoundaryFinishSheet({super.key, required this.area});

  final AreaGeometry area;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final acres = areaAcres(area);
    const size = Size(0, 48);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(BoundaryTexts.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              acres == null
                  ? BoundaryTexts.cantBeMeasured
                  : BoundaryTexts.measures(acres),
              key: const ValueKey('boundary-finish-measure'),
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: size),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(BoundaryTexts.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: size),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(BoundaryTexts.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the boundary's sheet asks the map to do once it has closed.
enum BoundarySheetResult {
  /// "Edit shape": move the boundary's points (S03-11 AC6).
  editShape,

  /// "Delete boundary" removed it: the camera fits the features (AC7).
  deleted,
}

/// The boundary's sheet (S03-12 AC6), when it is tapped or "Edit property
/// boundary" is chosen. "Use as total acres" and "Delete boundary" are done
/// from the sheet. Its messages show through [onMessage], the Map tab's
/// messenger (S04-32 AC1).
///
/// It shows the boundary the map's view draws and its acreage (S05-3 AC4,
/// S05-8 AC4), or on [visit] that day's (S05-12). On a past year its
/// tools ask about the dates they change (S05-8 AC5). Without
/// [changeable] (a date: S05-12 AC5), "Edit shape", "Use as total acres"
/// and "Delete boundary" are off and it says "The boundary can be changed
/// on today's map." "Use as total acres" shows only while the outline
/// shown is today's (S05-8 AC4).
Future<BoundarySheetResult?> showBoundarySheet(
  BuildContext context, {
  required String propertyId,
  MapOnDate? visit,
  bool changeable = true,
  ValueChanged<String>? onMessage,
}) => showModalBottomSheet<BoundarySheetResult>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) => BoundarySheet(
    propertyId: propertyId,
    visit: visit,
    changeable: changeable,
    onMessage: onMessage,
  ),
);

/// [onMessage], else a message in the nearest messenger of [context]. Read
/// before an await, as a messenger is (S04-32 AC1).
ValueChanged<String> _messages(
  BuildContext context,
  ValueChanged<String>? onMessage,
) {
  if (onMessage != null) return onMessage;
  final messenger = ScaffoldMessenger.maybeOf(context);
  return (message) => messenger?.showSnackBar(SnackBar(content: Text(message)));
}

/// The content of [showBoundarySheet]: "Measures 1,262.4 acres" (or "Can't
/// be measured" with the reason as advice), "Total acres: 1,250", and "Edit
/// shape" (one part with no holes, Q103), "Use as total acres" (when the
/// acreage differs, AC3) and "Delete boundary".
class BoundarySheet extends ConsumerStatefulWidget {
  const BoundarySheet({
    super.key,
    required this.propertyId,
    this.visit,
    this.changeable = true,
    this.onMessage,
  });

  final String propertyId;

  /// The date the map visits (S05-12): the sheet shows that day's
  /// boundary. Null for the view the saved filter chooses.
  final MapOnDate? visit;

  /// Whether the boundary shown can be changed here: false on a date
  /// (S05-12 AC5; on a past year until S05-8, S05-3 AC7).
  final bool changeable;

  /// Shows the sheet's messages (a failed delete, total acres not changed)
  /// in the Map tab's own messenger, so the map's overlays lift over them
  /// (S04-32 AC1). Without it, they show in the nearest messenger.
  final ValueChanged<String>? onMessage;

  @override
  ConsumerState<BoundarySheet> createState() => _BoundarySheetState();
}

class _BoundarySheetState extends ConsumerState<BoundarySheet>
    with SheetAsking<BoundarySheet> {
  var _busy = false;

  /// The sheet's own messenger, for a failure while the sheet stays open
  /// (S04-34 AC7).
  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// Where a failure from the sheet shows: over the sheet while it is
  /// open, where it can be read (S04-34 AC7); else where the sheet's other
  /// messages go. Read before an await, as a messenger is.
  ValueChanged<String> _failures() {
    final elsewhere = _messages(context, widget.onMessage);
    return (message) {
      if (_sheetMessenger.currentState?.show(message) ?? false) return;
      elsewhere(message);
    };
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _use(Property property, double? acres) => _run(() async {
    await useBoundaryAcres(
      context,
      ref,
      asked: ask(),
      property: property,
      boundaryAcres: acres,
      ask: false,
      onMessage: _failures(),
    );
  });

  /// "Delete boundary" (S05-8 AC2, AC5): its box asks about the outline the
  /// view shows, taken as the box opens (D40, design 6.10), and the answer
  /// is written for the property the sheet shows. "Remove it from every
  /// year" removes every row; "No boundary from" and, on a past year, "No
  /// boundary yet" change the dates the box named.
  Future<void> _delete() => _run(() async {
    final asked = ask();
    final navigator = Navigator.of(context);
    final question = ref
        .read(
          mapBoundaryInViewProvider((
            propertyId: widget.propertyId,
            visit: widget.visit,
          )),
        )
        .value
        ?.question(ref.read(todayProvider));
    if (question == null) return;
    final answer = await showDialog<BoundaryDeleteAnswer>(
      context: context,
      builder: (context) => BoundaryDeleteDialog(question: question),
    );
    if (!asked.still || answer == null) return;
    final show = _failures();
    // A refusal (a `WriteRefused`, an `ArgumentError`, or a `StateError`
    // for a property that is gone) says so as a failed write does (S04-34
    // AC4), in the words of every delete answer.
    final deleted = await writeSucceeded(
      () => _writeDelete(widget.propertyId, question, answer),
    );
    if (!asked.still) {
      // The Map tab has popped the sheet meanwhile (another property
      // became current): it stays mounted for its exit animation, and a
      // pop would pop the Map tab's page (D04-17). A failure still says
      // so.
      if (!deleted) show(BoundaryTexts.deleteFailed);
      return;
    }
    if (!deleted) {
      show(BoundaryTexts.deleteFailed);
      return;
    }
    navigator.pop(BoundarySheetResult.deleted);
  });

  /// The write for [answer] about [question]'s outline of property
  /// [propertyId]: each names the outline shown with the dates the box
  /// showed (D40), on the view it asked about.
  Future<Object> _writeDelete(
    String propertyId,
    PlaceQuestion question,
    BoundaryDeleteAnswer answer,
  ) {
    final repository = ref.read(propertyRepositoryProvider);
    final places = repository.boundaryPlaces;
    final shown = ShownDates.of(question.shown);
    return switch ((answer.answer, answer.date)) {
      (PlaceAnswer.noLongerThere, final date?) => places.notThereFrom(
        propertyId,
        shown,
        date: date,
        view: question.view,
      ),
      (PlaceAnswer.notThereYet, final date?) => places.setDate(
        propertyId,
        shown,
        date,
        view: question.view,
      ),
      _ => repository.clearBoundary(propertyId),
    };
  }

  @override
  Widget build(BuildContext context) =>
      SheetMessenger(key: _sheetMessenger, child: _content(context));

  Widget _content(BuildContext context) {
    final property = ref.watch(propertyProvider(widget.propertyId));
    // The boundary the map's view draws: today's, the year's (S05-3 AC4),
    // or that day's on a visit (S05-12).
    final boundary = ref.watch(
      mapShownBoundaryProvider((
        propertyId: widget.propertyId,
        visit: widget.visit,
      )),
    );
    // Where the boundary was over time, for whether the outline shown is
    // today's (S05-8 AC4).
    final inView = ref.watch(
      mapBoundaryInViewProvider((
        propertyId: widget.propertyId,
        visit: widget.visit,
      )),
    );
    final theme = Theme.of(context);
    if (property.hasError || boundary.hasError || inView.hasError) {
      return const _Padded(Text("The boundary couldn't be loaded."));
    }
    if (!property.hasValue || !boundary.hasValue || !inView.hasValue) {
      return const _Padded(Center(child: CircularProgressIndicator()));
    }
    final row = property.requireValue;
    final reading = boundary.requireValue;
    final changeable = widget.changeable;
    // The acreage offered is today's boundary's only (S05-8 AC4): on
    // today's map, and on a past year whose outline is today's.
    final todays = inView.requireValue.showsTodays;
    // The view draws no outline any more (deleted here or elsewhere, or
    // taken off the year shown).
    if (row == null || (reading.area == null && !reading.isUnreadable)) {
      // Deleted, here or elsewhere: the sheet closes, after the frame and
      // only while its route is current (D04-17).
      final asked = ask();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (asked.still) Navigator.of(context).pop();
      });
      return const SizedBox(height: 120);
    }
    final area = reading.area;
    final acres = area == null ? null : areaAcres(area);
    final problem = area == null ? null : areaProblem(area);
    final offer = boundaryAcresOffer(
      boundaryAcres: acres,
      totalAcres: row.totalAcres,
      wildlifeAcres: row.wildlifeAcres,
    );
    const size = Size(48, 48);
    final outlined = OutlinedButton.styleFrom(minimumSize: size);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(BoundaryTexts.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(
            area == null
                ? unreadableShapeLabel
                : acres == null
                ? BoundaryTexts.cantBeMeasured
                : BoundaryTexts.measures(acres),
            key: const ValueKey('boundary-sheet-measure'),
            style: theme.textTheme.bodyLarge,
          ),
          if (problem != null) ...[
            const SizedBox(height: 4),
            AdviceView(
              Advice.recommendation(problem),
              key: const ValueKey('boundary-sheet-advice'),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            BoundaryTexts.totalAcres(row.totalAcres),
            key: const ValueKey('boundary-sheet-total'),
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          // The boundary can't be changed on a date (S05-12 AC5; design
          // 6.5).
          if (!changeable) ...[
            Row(
              key: const ValueKey('boundary-sheet-cant-be-changed'),
              children: [
                Icon(
                  Icons.lock_outline,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    BoundaryTexts.changeOnToday,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canEditShape(area))
                OutlinedButton.icon(
                  style: outlined,
                  onPressed: _busy || !changeable
                      ? null
                      : () =>
                            Navigator.of(context)
                                .pop(BoundarySheetResult.editShape),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text(BoundaryTexts.editShape),
                ),
              // The acreage offered is today's boundary's only (S05-8 AC4).
              if (offer is! NoAcresOffer && changeable && todays)
                OutlinedButton.icon(
                  style: outlined,
                  onPressed: _busy ? null : () => _use(row, acres),
                  icon: const Icon(Icons.square_foot),
                  label: const Text(BoundaryTexts.useAsTotalAcres),
                ),
              OutlinedButton.icon(
                style: destructiveOutlinedStyle(context).merge(outlined),
                onPressed: _busy || !changeable ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text(BoundaryTexts.delete),
              ),
            ],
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

/// Offers, or with [ask] false applies, the boundary's acreage as
/// [property]'s total acres (S03-12 AC3 to AC5):
/// - nothing when they already agree (within 0.05 acre) or the boundary
///   can't be measured;
/// - "Wildlife acres (1,300) would be more than…" with "OK" when using it
///   would put wildlife acres above total acres, and nothing changes;
/// - otherwise, with [ask], "Use the boundary's acreage?" with "Not now" (or
///   "Keep 1,250") and "Use 1,262.4". "Use" stores it rounded to one decimal
///   place.
///
/// Total acres change only through "Use" (NFR-15: advice, never a block).
/// A failed write says so through [onMessage], the Map tab's messenger
/// (S04-32 AC1), else in the nearest messenger of [context].
///
/// [asked] is the caller's token (D44): after the question, total acres
/// are written only while what it was asked for is still current.
Future<void> useBoundaryAcres(
  BuildContext context,
  WidgetRef ref, {
  required Asked asked,
  required Property property,
  required double? boundaryAcres,
  bool ask = true,
  ValueChanged<String>? onMessage,
}) async {
  final offer = boundaryAcresOffer(
    boundaryAcres: boundaryAcres,
    totalAcres: property.totalAcres,
    wildlifeAcres: property.wildlifeAcres,
  );
  // Read before a wait, as a messenger is.
  final show = _messages(context, onMessage);
  switch (offer) {
    case NoAcresOffer():
      return;
    case WildlifeAcresTooHigh(:final acres, :final wildlifeAcres):
      // It ends the offer: nothing follows the dialog.
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(BoundaryTexts.offerTitle),
          content: Text(BoundaryTexts.wildlifeTooHigh(wildlifeAcres, acres)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(BoundaryTexts.ok),
            ),
          ],
        ),
      );
      return;
    case UseBoundaryAcres(:final acres, :final totalAcres):
      if (ask) {
        final use = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text(BoundaryTexts.offerTitle),
            content: Text(
              totalAcres == null
                  ? BoundaryTexts.setTotal(property.name, acres)
                  : BoundaryTexts.replaceTotal(
                      property.name,
                      totalAcres,
                      acres,
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  totalAcres == null
                      ? BoundaryTexts.notNow
                      : BoundaryTexts.keep(totalAcres),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(BoundaryTexts.use(acres)),
              ),
            ],
          ),
        );
        if (!asked.still || use != true) return;
      }
      // No check: only a failure is said, in a messenger read before the
      // write (S04-32 AC1), whatever shows by then.
      final used = await writeSucceeded(
        () => ref
            .read(propertyRepositoryProvider)
            .setTotalAcres(property.id, acres),
      );
      if (!used) show(BoundaryTexts.useFailed);
  }
}
