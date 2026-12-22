import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/today.dart';
import '../../core/data/place_writes.dart' show ShownDates;
import '../../core/data/providers.dart';
import '../../core/domain/advice.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/map_views.dart' show featureHistory;
import '../../core/domain/map/place_list.dart';
import '../../core/domain/map/placement_changes.dart' show DateLimits;
import '../../core/domain/map/placement_checks.dart' show dateOrderAdvice;
import '../../core/domain/map/placements.dart';
import '../../core/domain/photos/photo_messages.dart'
    show photoChangeFailedMessage;
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/advice_view.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/change_date.dart';
import '../../core/widgets/destructive.dart';
import '../../core/widgets/sheet_messenger.dart';
import 'map_data.dart' show mapFeaturesProvider;

/// What "Where it's been" asks the map to do once it and the feature's
/// sheet have closed (S05-6 AC1, AC2, AC4): each names the row's
/// placement, [placeId], whose place the map shows first.
sealed class PlaceListAction {
  const PlaceListAction(this.placeId);

  /// The row's placement id.
  final String placeId;
}

/// "Show" (AC1): the camera goes to the place and the feature's sheet opens
/// over the view that has it there.
final class PlaceListShow extends PlaceListAction {
  const PlaceListShow(super.placeId);

  @override
  String toString() => 'PlaceListShow($placeId)';
}

/// "Fix position" or "Fix the outline" (AC4): the place shows as for
/// "Show", and "Move" or "Edit shape" starts for a fix.
final class PlaceListFix extends PlaceListAction {
  const PlaceListFix(super.placeId);

  @override
  String toString() => 'PlaceListFix($placeId)';
}

/// "Add an earlier place" (AC2): the place that was earliest, [placeId],
/// shows as for "Show", and "Move" or "Edit shape" starts from it; saved,
/// the new place takes its date and it takes [date], the day it moved from
/// the earlier place (S05-9's `movedLater` without a view).
final class PlaceListAddEarlier extends PlaceListAction {
  const PlaceListAddEarlier(super.placeId, this.date);

  final DateTime date;

  @override
  String toString() => 'PlaceListAddEarlier($placeId, $date)';
}

/// Opens "Where it's been" for feature [featureId] of property
/// [propertyId] (S05-6), over the feature's sheet. It closes with the
/// [PlaceListAction] chosen, or null.
Future<PlaceListAction?> showPlacesSheet(
  BuildContext context, {
  required String propertyId,
  required String featureId,
}) => showModalBottomSheet<PlaceListAction>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => PlacesSheet(propertyId: propertyId, featureId: featureId),
);

/// "Where it's been" (S05-6 AC1 to AC8; design 6.1): the feature's places,
/// newest first, each with its dates and its buttons ([placeRows]), and
/// "Add an earlier place" under them. It follows the rows as they change,
/// so after "Change date" and "Remove this change" the list shows the
/// result, with no message (design 6.11). A failed or refused write says
/// "The change couldn't be saved." over the list, which stays (S04-34
/// AC7).
class PlacesSheet extends ConsumerStatefulWidget {
  const PlacesSheet({
    super.key,
    required this.propertyId,
    required this.featureId,
  });

  final String propertyId;
  final String featureId;

  @override
  ConsumerState<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState extends ConsumerState<PlacesSheet>
    with SheetAsking<PlacesSheet> {
  /// One action at a time.
  var _busy = false;

  /// The list closed with an action, or for a feature that's gone.
  var _closing = false;

  /// The advice of the last "Change date" that passed or equaled another
  /// row's date (S05-13 AC7), shown over the rows until the next change.
  Advice? _advice;

  final _sheetMessenger = GlobalKey<SheetMessengerState>();

  /// Where a failure shows: over the list while it is open (S04-34 AC7),
  /// else in the nearest messenger. Read before a wait.
  ValueChanged<String> _failures() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    return (message) {
      if (_sheetMessenger.currentState?.show(message) ?? false) return;
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    };
  }

  /// Closes the list with [action], once, only while its route is current
  /// (D04-17).
  void _close([PlaceListAction? action]) {
    if (_closing || !ask().still) return;
    _closing = true;
    Navigator.of(context).pop(action);
  }

  /// "Change date" on [row] (AC3): any day up to today, from Flutter's
  /// date picker; the row is named with the dates it had as the picker
  /// opened (D40). A date that passes or equals another row's gets S05-13's
  /// advice, and saves; the list then shows the new order, with no message.
  Future<void> _changeDate(PlaceHistory history, PlaceRow row) async {
    if (_busy || _closing) return;
    final shown = ShownDates.inHistory(history, row.id);
    if (shown == null) return;
    final today = ref.read(todayProvider);
    final places = ref.read(mapFeatureRepositoryProvider).places;
    final failed = _failures();
    final asked = ask();
    _busy = true;
    try {
      final picked = await pickChangeDate(
        context,
        limits: DateLimits(null, calendarDate(today)),
        initial: row.place?.firstDay ?? today,
      );
      if (!asked.still || picked == null) return;
      final advice = dateOrderAdvice(
        history: history,
        id: row.id,
        date: picked,
      );
      final saved = await writeSucceeded(
        () => places.setDate(widget.featureId, shown, picked),
      );
      if (!asked.still) {
        // The list has closed meanwhile; a failure still says so.
        if (!saved) failed(photoChangeFailedMessage);
        return;
      }
      if (!saved) {
        failed(photoChangeFailedMessage);
        return;
      }
      setState(() => _advice = advice);
    } finally {
      _busy = false;
    }
  }

  /// "Remove this change" on [row] (AC3, AC5, AC6): the row is
  /// soft-deleted, alone, named with the dates it has now (D40); the list
  /// shows the result, with no message.
  Future<void> _removeChange(PlaceHistory history, PlaceRow row) async {
    if (_busy || _closing) return;
    final shown = ShownDates.inHistory(history, row.id);
    if (shown == null) return;
    final places = ref.read(mapFeatureRepositoryProvider).places;
    final failed = _failures();
    final asked = ask();
    _busy = true;
    try {
      final saved = await writeSucceeded(
        () => places.remove(widget.featureId, shown),
      );
      if (!asked.still) {
        // The list has closed meanwhile; a failure still says so.
        if (!saved) failed(photoChangeFailedMessage);
        return;
      }
      if (!saved) {
        failed(photoChangeFailedMessage);
        return;
      }
      setState(() => _advice = null);
    } finally {
      _busy = false;
    }
  }

  /// "Add an earlier place" (AC2): the day it moved from there, inside
  /// [offer]'s limits; then the list and the sheet close and the map
  /// places it.
  Future<void> _addEarlier(EarlierPlaceOffer offer) async {
    if (_busy || _closing) return;
    final asked = ask();
    _busy = true;
    try {
      final picked = await pickChangeDate(
        context,
        limits: offer.limits,
        initial: offer.defaultDate,
      );
      if (!asked.still || picked == null) return;
      _busy = false;
      _close(PlaceListAddEarlier(offer.earliest.id, picked));
    } finally {
      _busy = false;
    }
  }

  void _act(PlaceListAction action) {
    if (_busy) return;
    _close(action);
  }

  @override
  Widget build(BuildContext context) =>
      SheetMessenger(key: _sheetMessenger, child: _content(context));

  Widget _content(BuildContext context) {
    final features = ref.watch(mapFeaturesProvider(widget.propertyId));
    if (features.hasError) {
      return const _Padded(Text("This feature couldn't be loaded."));
    }
    if (!features.hasValue) {
      return const _Padded(Center(child: CircularProgressIndicator()));
    }
    MapFeatureInfo? found;
    for (final candidate in features.requireValue) {
      if (candidate.id == widget.featureId) found = candidate;
    }
    final feature = found;
    if (feature == null) {
      // Deleted meanwhile: the list closes, after the frame and only while
      // its route is current (D04-17).
      if (!_closing) {
        final asked = ask();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (asked.still) _close();
        });
      }
      return const SizedBox(height: 120);
    }
    final history = featureHistory(feature);
    final rows = placeRows(history);
    final today = ref.watch(todayProvider);
    final earlier = offerEarlierPlace(history, today);
    final theme = Theme.of(context);
    final advice = _advice;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        key: const ValueKey('places-list'),
        controller: controller,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          Text(
            PlaceListTexts.title,
            key: const ValueKey('places-title'),
            style: theme.textTheme.titleLarge,
          ),
          Text(feature.name, style: theme.textTheme.bodyMedium),
          if (advice != null) ...[
            const SizedBox(height: 8),
            AdviceView(advice, textKey: const ValueKey('places-advice')),
          ],
          for (final row in rows) ...[
            const Divider(height: 24),
            _Row(
              row: row,
              onShow: () => _act(PlaceListShow(row.id)),
              onFix: () => _act(PlaceListFix(row.id)),
              onChangeDate: () => _changeDate(history, row),
              onRemove: () => _removeChange(history, row),
            ),
          ],
          if (earlier != null) ...[
            const Divider(height: 24),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const ValueKey('places-add-earlier'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => _addEarlier(earlier),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text(PlaceListTexts.addEarlier),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One row of the list: its dates (or "Replaced: …"), "Shape can't be
/// shown in this version" for a shape this version can't read, and its
/// buttons, each at least 48 dp (AC8).
class _Row extends StatelessWidget {
  const _Row({
    required this.row,
    required this.onShow,
    required this.onFix,
    required this.onChangeDate,
    required this.onRemove,
  });

  final PlaceRow row;
  final VoidCallback onShow;
  final VoidCallback onFix;
  final VoidCallback onChangeDate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const size = Size(48, 48);
    final outlined = OutlinedButton.styleFrom(minimumSize: size);
    final id = row.id;
    final kind = row.place?.shape?.kind;
    return Column(
      key: ValueKey('place-row-$id'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          row.line,
          key: ValueKey('place-line-$id'),
          style: theme.textTheme.bodyLarge,
        ),
        if (row.unreadable)
          Text(
            PlaceListTexts.unreadable,
            key: ValueKey('place-unreadable-$id'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (row.show)
              OutlinedButton(
                key: ValueKey('place-show-$id'),
                style: outlined,
                onPressed: onShow,
                child: const Text(PlaceListTexts.show),
              ),
            if (row.fix && kind != null)
              OutlinedButton(
                key: ValueKey('place-fix-$id'),
                style: outlined,
                onPressed: onFix,
                child: Text(PlaceListTexts.fix(kind)),
              ),
            if (row.changeDate)
              OutlinedButton(
                key: ValueKey('place-change-date-$id'),
                style: outlined,
                onPressed: onChangeDate,
                child: const Text(PlaceListTexts.changeDate),
              ),
            if (row.remove)
              OutlinedButton(
                key: ValueKey('place-remove-$id'),
                style: destructiveOutlinedStyle(context).merge(outlined),
                onPressed: onRemove,
                child: const Text(PlaceListTexts.removeChange),
              ),
          ],
        ),
      ],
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
