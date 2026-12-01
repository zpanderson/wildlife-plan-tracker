import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/domain/entry_detail.dart';
import '../../core/domain/map/feature_details.dart';
import '../../core/domain/retired_practices.dart';
import '../../core/widgets/entry_texts.dart';
import '../../core/widgets/status_pill.dart';
import 'entry_providers.dart';
import 'map_location_picker.dart';

/// The Entry screen at `/log/<id>` (S02-14 AC1, AC2, AC10, AC12): the
/// entry's date, practice, activity, chips and fields, who logged and last
/// changed it and when, with "Edit entry" and "Delete entry".
class EntryScreen extends ConsumerStatefulWidget {
  const EntryScreen({super.key, required this.entryId});

  final String entryId;

  @override
  ConsumerState<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends ConsumerState<EntryScreen> {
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

  Future<void> _delete(LogEntry entry) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(EntryTexts.deleteTitle),
        content: Text(EntryTexts.deleteMessage(entry.startDate.year)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(EntryTexts.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(EntryTexts.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    final router = GoRouter.of(context);
    try {
      final deletion = await ref
          .read(logEntryRepositoryProvider)
          .softDelete(entry.id);
      if (!mounted) return;
      if (router.canPop()) {
        router.pop(deletion);
      } else {
        router.go(AppRoutes.entries);
      }
    } on Exception {
      if (!mounted) return;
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
      body = _EntryDetails(
        detail: shown.detail,
        location: _LocationOnMap(
          propertyId: entry.propertyId,
          features:
              ref.watch(entryLinkedFeaturesProvider(entry.id)).value ??
              const [],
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
  const _EntryDetails({required this.detail, required this.location});

  final EntryDetail detail;

  /// "Location on map" (S03-10 AC9); it shows nothing with no features.
  final Widget location;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final changed = detail.changedText;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
            detail.isLate)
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
              ],
            ),
          ),
        const Divider(height: 32),
        ?_field('amount', EntryTexts.amount, detail.amountText),
        ?_field('hours', EntryTexts.hours, detail.hoursText),
        ?_field('cost', EntryTexts.cost, detail.costText),
        ?_field('performed-by', EntryTexts.performedBy, detail.performedBy),
        ?_field('notes', EntryTexts.notes, detail.notes),
        ?_field('version', EntryTexts.planVersion, detail.versionText),
        location,
        const Divider(height: 32),
        Text(
          detail.loggedText,
          key: const ValueKey('entry-logged'),
          style: secondary,
        ),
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
    );
  }

  /// A labelled value, or null when [value] is empty (AC1).
  Widget? _field(String key, String label, String? value) {
    if (value == null) return null;
    return _Field(
      key: ValueKey('entry-field-$key'),
      label: label,
      value: value,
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
/// Feeder 4", which opens the Map tab centred on the feature with its sheet
/// open; "… Feeder 4 (deleted)", which opens nothing; or, with several,
/// "… Feeder 1, Feeder 2 and 4 more", which opens "Places on the map".
class _LocationOnMap extends StatelessWidget {
  const _LocationOnMap({required this.propertyId, required this.features});

  final String propertyId;
  final List<StoredMapFeature> features;

  @override
  Widget build(BuildContext context) {
    final linked = [for (final f in features) linkedFeatureOf(f)];
    final text = linkedFeaturesText(linked);
    if (text == null) return const SizedBox.shrink();
    final VoidCallback? onTap = switch (linked) {
      [LinkedFeature(deleted: true)] => null,
      [final one] => () => _openOnMap(context, propertyId, one.id),
      _ => () => _showPlaces(context, propertyId, linked),
    };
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

/// Opens the Map tab centred on feature [featureId], with its sheet open
/// (S03-10 AC9).
void _openOnMap(BuildContext context, String propertyId, String featureId) =>
    GoRouter.of(context).go(AppRoutes.mapFeature(propertyId, featureId));

/// "Places on the map" (S03-10 AC9): each feature by name; a deleted one
/// with "(deleted)", not tappable.
Future<void> _showPlaces(
  BuildContext context,
  String propertyId,
  List<LinkedFeature> features,
) async {
  final router = GoRouter.of(context);
  final featureId = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _PlacesSheet(features: sortLinkedFeatures(features)),
  );
  if (featureId != null) {
    router.go(AppRoutes.mapFeature(propertyId, featureId));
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
