import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/year_providers.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/data/watch_providers.dart' show placeUsesProvider;
import '../../core/domain/details/last_time.dart';
import '../../core/domain/formatting.dart';
import '../../core/domain/map/counted_once.dart' show CountedYear;
import '../../core/domain/map/geo_point.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/picked_places.dart';
import '../../core/map/add_place_button.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/more_details.dart';
import '../../core/widgets/system_bar.dart';
import 'detail_questions.dart' show DetailQuestionTexts;
import 'entry_providers.dart';
import 'map_location_picker.dart';

/// The words of the place list (S12-2) that don't follow the practice.
abstract final class PlacePickerTexts {
  static const all = 'All';
  static const none = 'None';
  static const nearestFirst = 'Nearest first';
  static const forPractice = 'For this practice';
  static const otherPlaces = 'Other places';
  static const done = 'Done';

  /// "Worked Jan 3", for a day of the entry's year.
  static String worked(DateTime day) => 'Worked ${formatMonthDay(day)}';

  /// After [worked], when ticking the place again adds nothing (S13-2).
  static const countsOnce = 'counts once this year';
}

/// The entry a place list is for: whose places it ticks, and when.
final class PlacePick {
  const PlacePick({
    required this.propertyId,
    required this.practiceKey,
    required this.words,
    required this.date,
    this.entryId,
    this.createdAt,
    this.position,
    this.measures = true,
    this.added = const [],
    this.onAdded,
  });

  final String propertyId;

  /// The planned practice; null for unplanned work (S17-5).
  final String? practiceKey;

  /// What the practice picks, and what it is called.
  final PlaceWords words;

  /// The entry's start date: the places are those there that day.
  final DateTime date;

  /// The edited entry's id and when it was logged; null for new work.
  final String? entryId;
  final DateTime? createdAt;

  /// Where the phone is, for "Nearest first"; null when not known.
  final GeoPoint? position;

  /// Whether the entry's amount is its places' once one is ticked, and not a
  /// number typed in its form.
  final bool measures;

  /// The names of the places added from this form so far (S12-3), and what
  /// hears of one added here: they are on the map whatever becomes of the
  /// list and the entry.
  final List<String> added;
  final ValueChanged<MapFeatureInfo>? onAdded;
}

/// Opens "Choose boxes" for [pick], with [chosen] ticked (S12-2;
/// docs/design/map-work.md 4.1). Returns the new choice on "Done", or null
/// when it was closed without; the form writes it only on Save.
Future<Set<String>?> choosePlaces(
  BuildContext context,
  PlacePick pick, {
  required Set<String> chosen,
}) => Navigator.of(context).push<Set<String>>(
  MaterialPageRoute(
    builder: (_) => PlacePickerScreen(pick: pick, chosen: chosen),
  ),
);

/// The places a practice picks on the map, each with a checkbox (S12-2):
/// its own types first, by name with numbers in order, with "All" and
/// "None"; "Other places"; those not there on the entry's date; and deleted
/// ones the entry names. With places chosen for the practice (S15-10), those
/// are first as "For this practice", which "All" ticks, and the others of
/// its types are folded under "Other food plots". While nothing is ticked it
/// offers the last entry's places, which are never ticked unasked.
class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({
    super.key,
    required this.pick,
    required this.chosen,
  });

  final PlacePick pick;

  /// The features ticked when it opens.
  final Set<String> chosen;

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  late final Set<String> _chosen = {...widget.chosen};
  late final List<String> _added = [...widget.pick.added];
  var _nearestFirst = false;

  /// Whether "Other food plots" and "Other places" are open; null until
  /// tapped: then each is while one of its places was ticked as the list
  /// opened.
  bool? _restOpen;

  /// The places whose fold is open until it is tapped.
  late Set<String> _opensWith = widget.chosen;
  bool? _otherOpen;

  void _tick(Iterable<String> ids, {required bool on}) =>
      setState(() => on ? _chosen.addAll(ids) : _chosen.removeAll(ids));

  /// A place added from here is on the map, and ticked (S12-3).
  /// The last entry's places, ticked in view: a fold with one of them opens
  /// (D15-3).
  void _useThese(Iterable<String> ids) {
    _opensWith = {..._opensWith, ...ids};
    _restOpen = _otherOpen = null;
    _tick(ids, on: true);
  }

  void _placeAdded(MapFeatureInfo place) {
    widget.pick.onAdded?.call(place);
    setState(() {
      _added.add(place.name);
      _chosen.add(place.id);
      // It isn't chosen for the practice, so it is in the fold when there is
      // one: in view, as it is ticked (S15-10).
      _restOpen = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pick = widget.pick;
    final features = ref.watch(propertyMapFeaturesProvider(pick.propertyId));
    return Scaffold(
      appBar: AppBar(title: Text(pick.words.chooseTitle)),
      bottomNavigationBar: BottomActionBar(
        label: PlacePickerTexts.done,
        buttonKey: const ValueKey('places-done'),
        onPressed: () => Navigator.of(context).pop({..._chosen}),
      ),
      body: features.hasError
          ? const PickerMessage(LocationOnMapTexts.loadFailed)
          : features.hasValue
          ? _list(features.requireValue)
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _list(List<StoredMapFeature> features) {
    final pick = widget.pick;
    final groups = placeGroups(
      places: pick.words.places,
      used:
          ref
              .watch(placeUsesProvider(pick.propertyId))
              .value
              ?.placesOf(pick.practiceKey) ??
          const {},
      date: pick.date,
      live: [
        for (final f in features)
          if (f.deletedAt == null) f.info,
      ],
      // Listed only when the entry names it, until "Done".
      deletedLinked: [
        for (final f in features)
          if (f.deletedAt != null && widget.chosen.contains(f.id)) f.info,
      ],
    );
    final work = switch (pick.practiceKey) {
      final key? =>
        ref
                .watch(
                  placedWorkProvider((
                    propertyId: pick.propertyId,
                    practiceKey: key,
                  )),
                )
                .value ??
            const <PlacedWork>[],
      null => const <PlacedWork>[],
    };
    final worked = workedThatYear(work, date: pick.date, entryId: pick.entryId);
    final counted = ref
        .watch(
          countedYearProvider((
            propertyId: pick.propertyId,
            year: pick.date.year,
          )),
        )
        .value;
    final position = pick.position;
    List<MapFeatureInfo> sorted(List<MapFeatureInfo> places) =>
        position != null && _nearestFirst
        ? nearestFirst(places, position, pick.date)
        : places;
    // Those chosen for the practice, else every place of its types.
    final hasOwn = groups.forPractice.isNotEmpty;
    final offered = sorted(hasOwn ? groups.forPractice : groups.offered);
    final rest = hasOwn ? sorted(groups.offered) : const <MapFeatureInfo>[];
    bool opensWith(List<MapFeatureInfo> places) =>
        places.any((place) => _opensWith.contains(place.id));
    final restOpen = _restOpen ?? opensWith(rest);
    final otherOpen = _otherOpen ?? opensWith(groups.other);

    List<Widget> tiles(List<MapFeatureInfo> places, {bool deleted = false}) => [
      for (final place in places)
        PickerTile(
          propertyId: pick.propertyId,
          feature: place,
          deleted: deleted,
          chosen: _chosen.contains(place.id),
          onChanged: (on) => _tick([place.id], on: on ?? false),
          detail: _detail(
            place,
            worked[place.id],
            counted: counted,
            deleted: deleted,
          ),
        ),
    ];

    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        if (offered.isEmpty)
          Padding(
            key: const ValueKey('places-none'),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pick.words.chosenText(
                    chosen: 0,
                    offered: 0,
                    some: groups.notThere.any(pick.words.picks),
                  ),
                ),
              ],
            ),
          )
        else
          _choices(offered, canSort: position != null),
        if (_chosen.isEmpty)
          ?_lastTime(work, {
            for (final place in [
              ...groups.forPractice,
              ...groups.offered,
              ...groups.other,
            ])
              place.id,
          }),
        if (hasOwn)
          const PickerHeading(
            PlacePickerTexts.forPractice,
            key: ValueKey('places-for-practice'),
          ),
        ...tiles(offered),
        if (rest.isNotEmpty)
          _fold(
            'places-rest',
            pick.words.otherLabel,
            open: restOpen,
            onToggle: () => setState(() => _restOpen = !restOpen),
            tiles: tiles(rest),
          ),
        if (groups.other.isNotEmpty)
          _fold(
            'places-other',
            PlacePickerTexts.otherPlaces,
            open: otherOpen,
            onToggle: () => setState(() => _otherOpen = !otherOpen),
            tiles: tiles(groups.other),
          ),
        if (groups.notThere.isNotEmpty) ...[
          const PickerHeading(
            LocationOnMapTexts.notThere,
            key: ValueKey('picker-group-not-there'),
          ),
          ...tiles(groups.notThere),
        ],
        if (groups.deleted.isNotEmpty) ...[
          const PickerHeading(
            LocationOnMapTexts.deleted,
            key: ValueKey('picker-group-deleted'),
          ),
          ...tiles(groups.deleted, deleted: true),
        ],
        if (pick.words.canAdd)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: AddPlaceButton(
              propertyId: pick.propertyId,
              words: pick.words,
              onAdded: _placeAdded,
            ),
          ),
        if (_added.isNotEmpty)
          Padding(
            key: const ValueKey('places-added'),
            padding: const EdgeInsets.fromLTRB(20, 4, 16, 0),
            child: Text(
              PlaceWords.added(_added),
              style: Theme.of(context).secondaryText,
            ),
          ),
      ],
    );
  }

  /// Places a tap shows, under [label].
  Widget _fold(
    String key,
    String label, {
    required bool open,
    required VoidCallback onToggle,
    required List<Widget> tiles,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: MoreDetails(
      label: label,
      toggleKey: ValueKey(key),
      fieldsKey: ValueKey('$key-list'),
      open: open,
      onToggle: onToggle,
      children: tiles,
    ),
  );

  /// "All" ticks the practice's own places there that day; "None" unticks
  /// everything. "Nearest first" when the phone knows where it is.
  Widget _choices(List<MapFeatureInfo> offered, {required bool canSort}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Wrap(
          spacing: AppSpace.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _button(
              PlacePickerTexts.all,
              const ValueKey('places-all'),
              () => _tick([for (final place in offered) place.id], on: true),
            ),
            _button(
              PlacePickerTexts.none,
              const ValueKey('places-clear'),
              () => setState(_chosen.clear),
            ),
            if (canSort)
              FilterChip(
                key: const ValueKey('places-nearest'),
                label: const Text(PlacePickerTexts.nearestFirst),
                selected: _nearestFirst,
                onSelected: (on) => setState(() => _nearestFirst = on),
              ),
          ],
        ),
      );

  /// "Same 12 as Aug 9, 2025?" with "Use these", from the places [there].
  Widget? _lastTime(List<PlacedWork> work, Set<String> there) {
    final pick = widget.pick;
    final last = lastPlaces(
      work,
      there: there,
      date: pick.date,
      entryId: pick.entryId,
      createdAt: pick.createdAt,
    );
    if (last == null) return null;
    return Padding(
      key: const ValueKey('places-last-time'),
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s,
        children: [
          Text(last.text, style: Theme.of(context).secondaryText),
          _button(
            DetailQuestionTexts.useThese,
            const ValueKey('places-last-time-use'),
            () => _useThese(last.featureIds),
          ),
        ],
      ),
    );
  }

  /// Under a place's name: its size on the entry's date, and when it was
  /// worked on that year, with "counts once this year" when picking it
  /// again would add nothing to what is [counted] (S13-2). Null for neither.
  String? _detail(
    MapFeatureInfo place,
    DateTime? worked, {
    required CountedYear? counted,
    required bool deleted,
  }) {
    final pick = widget.pick;
    final named = (info: place, deleted: deleted);
    final practiceKey = pick.practiceKey;
    final again =
        pick.measures &&
        practiceKey != null &&
        (counted?.countsAlready(
              practiceKey,
              named,
              picks: pick.words.places,
              date: pick.date,
              entryId: pick.entryId,
            ) ??
            false);
    final parts = [
      ?placeSizeOn(named, pick.date),
      if (worked != null) PlacePickerTexts.worked(worked),
      if (worked != null && again) PlacePickerTexts.countsOnce,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static Widget _button(String text, Key key, VoidCallback onPressed) =>
      TextButton(
        key: key,
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
        ),
        onPressed: onPressed,
        child: Text(text),
      );
}
