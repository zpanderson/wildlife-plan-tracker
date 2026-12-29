import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/census_providers.dart';
import '../data/providers.dart';
import '../domain/census/species.dart';
import '../domain/census/species_list.dart';
import '../domain/write_refusal.dart';
import 'asked.dart';
import 'species_box.dart';
import 'species_group_heading.dart';
import 'system_bar.dart';

/// The forms' species picker, "Species" (S07-5 AC6, AC7; CEN-7; design
/// 6.1): the property's listed species, then "More species" (the
/// "Species" screen's "Not shown": the rest of the bundled list, then the
/// property's own unlisted species by name, S07-21; folded so the list
/// stays short in the field, and inside it each group under a heading
/// with its count that opens and closes, all closed at first, S07-30),
/// then "Add a species".
///
/// - A listed species returns as it is.
/// - A species from "More species" is listed for the property first, then
///   returned; a refused or failed write says "The species list couldn't
///   be saved." and the picker stays. A custom species is listed on its
///   own row, its key unchanged (S07-21 AC2).
/// - "Add a species" opens the box ([showSpeciesBox]) and returns the new
///   species, picked.
///
/// With [boxSpeciesFirst], for a nest box or a bat house (S17-2), the file's
/// box species come first ([PropertySpeciesList.boxSpecies]) and are left out
/// below. One returns as it is and isn't listed for the property: saying
/// what a box is for doesn't make it a species the property counts.
///
/// Shared by the census forms and the map's form (D10); Back returns null.
class SpeciesPicker extends ConsumerStatefulWidget {
  const SpeciesPicker({
    super.key,
    required this.propertyId,
    this.boxSpeciesFirst = false,
  });

  final String propertyId;
  final bool boxSpeciesFirst;

  /// Pushes the picker for [propertyId]'s species; the species picked, or
  /// null.
  static Future<SpeciesInfo?> open(
    BuildContext context, {
    required String propertyId,
    bool boxSpeciesFirst = false,
  }) => Navigator.of(context).push<SpeciesInfo>(
    MaterialPageRoute(
      builder: (_) => SpeciesPicker(
        propertyId: propertyId,
        boxSpeciesFirst: boxSpeciesFirst,
      ),
    ),
  );

  @override
  ConsumerState<SpeciesPicker> createState() => _SpeciesPickerState();
}

class _SpeciesPickerState extends ConsumerState<SpeciesPicker>
    with SheetAsking<SpeciesPicker> {
  /// Whether "More species" is open.
  var _more = false;

  /// The keys of the groups open in "More species" (S07-30).
  final _openGroups = <String>{};

  /// Whether a species from "More species" is being listed.
  var _listing = false;

  /// Lists [species] for the property, then returns it.
  Future<void> _pickMore(SpeciesInfo species) async {
    if (_listing) return;
    final asked = ask();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _listing = true);
    final listed = await writeSucceeded(
      () => ref
          .read(propertySpeciesRepositoryProvider)
          .setListed(widget.propertyId, species.key, listed: true),
    );
    if (!asked.still) {
      if (mounted) setState(() => _listing = false);
      return;
    }
    if (!listed) {
      setState(() => _listing = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(SpeciesTexts.saveFailed)));
      return;
    }
    navigator.pop(species);
  }

  /// "Add a species": the box, then the new species, picked.
  Future<void> _add(SpeciesCatalog catalog) async {
    final asked = ask();
    final navigator = Navigator.of(context);
    final added = await showSpeciesBox(context, propertyId: widget.propertyId);
    if (!asked.still || added == null) return;
    navigator.pop(
      resolveSpecies(added.key, catalog, custom: {added.key: added}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(propertySpeciesListProvider(widget.propertyId));
    final Widget body;
    if (list.hasError) {
      body = const _Message(SpeciesTexts.loadFailed);
    } else if (list.value case final ready?) {
      body = _list(ready);
    } else {
      body = const Center(child: CircularProgressIndicator());
    }
    return Scaffold(
      appBar: AppBar(title: const Text(SpeciesTexts.title)),
      body: body,
    );
  }

  Widget _list(PropertySpeciesList list) {
    final first = widget.boxSpeciesFirst
        ? list.boxSpecies
        : const <SpeciesInfo>[];
    final offered = {for (final species in first) species.key};
    bool isBelow(SpeciesInfo species) => !offered.contains(species.key);
    final sections = [
      for (final section in list.notShownByGroup)
        if (section.species.where(isBelow).toList() case final rest
            when rest.isNotEmpty)
          SpeciesSection(section.group, rest),
    ];
    return ListView(
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        for (final species in first)
          ListTile(
            key: ValueKey('species-box-first-${species.key}'),
            minTileHeight: 56,
            title: Text(species.name),
            enabled: !_listing,
            onTap: () => Navigator.of(context).pop(species),
          ),
        if (first.isNotEmpty) const Divider(),
        for (final species in list.shown.where(isBelow))
          ListTile(
            key: ValueKey('species-pick-${species.key}'),
            minTileHeight: 56,
            title: Text(species.name),
            subtitle: switch (list.kindNameOf(species)) {
              final kind? => Text(kind),
              null => null,
            },
            enabled: !_listing,
            onTap: () => Navigator.of(context).pop(species),
          ),
        if (sections.isNotEmpty)
          Semantics(
            expanded: _more,
            child: ListTile(
              key: const ValueKey('species-more'),
              minTileHeight: 56,
              title: const Text(SpeciesTexts.moreSpecies),
              trailing: Icon(_more ? Icons.expand_less : Icons.expand_more),
              onTap: () => setState(() => _more = !_more),
            ),
          ),
        if (_more)
          for (final section in sections) ...[
            SpeciesGroupHeading(
              key: ValueKey('species-more-group-${section.group.key}'),
              section: section,
              open: _openGroups.contains(section.group.key),
              indent: 32,
              onTap: () => setState(() {
                if (!_openGroups.remove(section.group.key)) {
                  _openGroups.add(section.group.key);
                }
              }),
            ),
            if (_openGroups.contains(section.group.key))
              for (final species in section.species)
                ListTile(
                  key: ValueKey('species-more-${species.key}'),
                  minTileHeight: 56,
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: 48,
                    end: 24,
                  ),
                  title: Text(species.name),
                  enabled: !_listing,
                  onTap: () => _pickMore(species),
                ),
          ],
        ListTile(
          key: const ValueKey('species-add'),
          minTileHeight: 56,
          leading: const Icon(Icons.add),
          title: const Text(SpeciesTexts.addSpecies),
          enabled: !_listing,
          onTap: () => _add(list.catalog),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
