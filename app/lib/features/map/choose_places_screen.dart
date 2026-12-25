import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_theme.dart';
import '../../core/app/today.dart';
import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import '../../core/data/repositories/map_feature_repository.dart';
import '../../core/domain/form_changes.dart';
import '../../core/domain/map/map_feature.dart';
import '../../core/domain/map/picked_places.dart';
import '../../core/domain/map/places_offer.dart';
import '../../core/domain/practice_unit.dart';
import '../../core/map/add_place_button.dart';
import '../../core/map/map_providers.dart';
import '../../core/map/picker_tile.dart';
import '../../core/widgets/action_bar.dart';
import '../../core/widgets/discard_guard.dart';
import '../../core/widgets/more_details.dart';
import '../../core/widgets/system_bar.dart';

/// The texts of "Choose places" (S15-6).
abstract final class ChoosePlacesTexts {
  static String title(String practice) => 'Places for $practice';

  static const all = 'All';
  static const none = 'None';
  static const done = 'Done';
  static const stays = 'A place you draw or add here stays on the map.';
  static const loadFailed = "The places couldn't be loaded.";

  /// The fold, which says how many under it are ticked while it is closed
  /// too.
  static String otherPlaces(int chosen) =>
      chosen == 0 ? 'Other places' : 'Other places · $chosen chosen';

  /// "Discard changes?" once places were added here.
  static const discard = "What you ticked here won't be saved.";
}

/// "Choose places" (S15-6; docs/design/plan-places.md 2, 4.2): the
/// property's places with a checkbox each, for one practice of a plan. Its
/// catalog types come first, with "All" and "None", and the rest are under
/// "Other places"; a practice that names no types lists every place.
///
/// It writes nothing to the plan: "Done" pops with the ticked ids and its
/// caller writes them. A place added from here is saved by its own form.
class ChoosePlacesScreen extends ConsumerStatefulWidget {
  const ChoosePlacesScreen({
    super.key,
    required this.propertyId,
    required this.practice,
    required this.chosen,
    this.catalogKey,
    this.unit,
    this.target,
    this.planWords,
  });

  final String propertyId;

  /// The practice's words in the plan.
  final String practice;

  /// Its catalog entry; null for a practice in the plan's own words.
  final String? catalogKey;
  final PracticeUnit? unit;

  /// The plan's target in [unit], for "Your plan says 8 acres." (S15-7).
  final double? target;

  /// Where the plan says it is done: the first name of a place added here.
  final String? planWords;

  /// The ids ticked when it opens.
  final Set<String> chosen;

  @override
  ConsumerState<ChoosePlacesScreen> createState() => _ChoosePlacesScreenState();
}

class _ChoosePlacesScreenState extends ConsumerState<ChoosePlacesScreen> {
  late final Set<String> _chosen = {...widget.chosen};

  /// The places added from here, by id.
  final _added = <String, String>{};

  /// Whether "Other places" is open; null until tapped: then it is while one
  /// of them was ticked as the screen opened.
  bool? _otherOpen;

  late final _session = FormSession(
    inputs: () => {..._chosen},
    ask: () => askDiscardChanges(
      context,
      text: _added.isEmpty
          ? DiscardTexts.text
          : DiscardTexts.withPlaces(ChoosePlacesTexts.discard, [
              ..._added.values,
            ]),
    ),
  );

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  void _tick(Iterable<String> ids, {required bool on}) =>
      setState(() => on ? _chosen.addAll(ids) : _chosen.removeAll(ids));

  void _placeAdded(MapFeatureInfo place) => setState(() {
    _added[place.id] = place.name;
    _chosen.add(place.id);
  });

  /// Gives back the ticked ids: those of [live], since a place deleted on the
  /// Map tab is gone from the list, and those just added here.
  void _done(List<MapFeatureInfo> live) {
    final there = {for (final place in live) place.id, ..._added.keys};
    _session.leave();
    Navigator.of(context).pop(_chosen.intersection(there));
  }

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(propertyMapFeaturesProvider(widget.propertyId));
    final catalog = ref.watch(catalogProvider);
    final today = ref.watch(todayProvider);

    List<MapFeatureInfo>? live;
    PlacesOffer? offer;
    final failed = stored.hasError || catalog.hasError;
    if (!failed && stored.hasValue && catalog.hasValue) {
      live = [
        for (final StoredMapFeature(:info, :deletedAt) in stored.requireValue)
          if (deletedAt == null) info,
      ];
      final entry = switch (widget.catalogKey) {
        final key? => catalog.requireValue.byKey(key),
        null => null,
      };
      offer = PlacesOffer(
        placesFor(entry, widget.unit),
        ownTypes: entry != null,
        unit: widget.unit,
        countWord: entry?.countWord,
        target: widget.target,
      );
    }
    return DiscardGuard(
      session: _session,
      child: Scaffold(
        appBar: _appBar(context),
        bottomNavigationBar: BottomActionBar(
          label: ChoosePlacesTexts.done,
          buttonKey: const ValueKey('places-done'),
          onPressed: live == null ? null : () => _done(live!),
          note: offer == null
              ? null
              : Semantics(
                  liveRegion: true,
                  child: Text(
                    offer.chosenText([
                      for (final place in live!)
                        if (_chosen.contains(place.id)) place,
                    ], today),
                    key: const ValueKey('places-chosen-text'),
                  ),
                ),
        ),
        body: failed
            ? const PickerMessage(ChoosePlacesTexts.loadFailed)
            : offer == null
            ? const Center(child: CircularProgressIndicator())
            : _list(offer, live!, today),
      ),
    );
  }

  /// The practice's words over two lines, since most don't fit beside the
  /// back arrow on one.
  PreferredSizeWidget _appBar(BuildContext context) {
    final style = Theme.of(context).screenTitleText;
    final line = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxTitleScale)
        .scale((style?.fontSize ?? 22) * (style?.height ?? 1.3));
    return AppBar(
      toolbarHeight: line * 2 + AppSpace.s,
      title: Text(
        ChoosePlacesTexts.title(widget.practice),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// The most an app bar grows its title (Material's own limit).
  static const _maxTitleScale = 1.34;

  Widget _list(PlacesOffer offer, List<MapFeatureInfo> live, DateTime today) {
    final places = offer.list(live, today);
    final otherOpen =
        _otherOpen ??
        places.other.any((place) => widget.chosen.contains(place.id));

    List<Widget> tiles(List<MapFeatureInfo> group) => [
      for (final place in group)
        PickerTile(
          propertyId: widget.propertyId,
          feature: place,
          chosen: _chosen.contains(place.id),
          onChanged: (on) => _tick([place.id], on: on ?? false),
          detail: PlacesOffer.detail(
            place,
            today,
            notThere: places.notThere.contains(place.id),
          ),
        ),
    ];

    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        if (live.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Wrap(
              spacing: AppSpace.s,
              children: [
                // The practice's own places, never the other ones.
                if (offer.ownTypes && places.first.isNotEmpty)
                  _button(
                    ChoosePlacesTexts.all,
                    const ValueKey('places-all'),
                    () => _tick([
                      for (final place in places.first) place.id,
                    ], on: true),
                  ),
                _button(
                  ChoosePlacesTexts.none,
                  const ValueKey('places-clear'),
                  () => setState(_chosen.clear),
                ),
              ],
            ),
          ),
        if (places.first.isEmpty)
          const Padding(
            key: ValueKey('places-none'),
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(PlaceWords.noneOnMap),
          ),
        ...tiles(places.first),
        for (final words in offer.adds)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: AddPlaceButton(
              key: ValueKey('places-add-${words.addedType.name}'),
              propertyId: widget.propertyId,
              words: words,
              mapToo: true,
              planWords: widget.planWords,
              onAdded: _placeAdded,
            ),
          ),
        if (places.other.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: MoreDetails(
              label: ChoosePlacesTexts.otherPlaces(
                places.other.where((p) => _chosen.contains(p.id)).length,
              ),
              toggleKey: const ValueKey('places-other'),
              fieldsKey: const ValueKey('places-other-list'),
              open: otherOpen,
              onToggle: () => setState(() => _otherOpen = !otherOpen),
              children: tiles(places.other),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            ChoosePlacesTexts.stays,
            style: Theme.of(context).secondaryText,
          ),
        ),
      ],
    );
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
