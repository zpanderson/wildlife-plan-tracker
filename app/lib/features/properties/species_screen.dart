import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/census_providers.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/census/species.dart';
import '../../core/domain/census/species_list.dart';
import '../../core/domain/write_refusal.dart';
import '../../core/widgets/asked.dart';
import '../../core/widgets/species_box.dart';
import '../../core/widgets/species_group_heading.dart';
import '../../core/widgets/system_bar.dart';
import 'property_texts.dart';

/// "Species" for property [propertyId] (S07-5 AC2, AC3; CEN-7, D59;
/// design 6.1), reached from Property details' "Species" row.
///
/// "Shown in pickers" lists the species the forms' picker shows (the
/// file's order, then the property's own by name), then "Add a species";
/// "Not shown" lists the rest of the bundled list and the property's own
/// species that aren't listed, each group under a heading with its count
/// that opens and closes, all closed at first (S07-30). Each has a switch, and the property's own
/// show their kind. Turning a switch writes the property's row (S07-4
/// AC10) and the species moves to the other part; nothing is ever
/// deleted. Tapping one of the property's own species opens "Edit
/// species"; a species from the file can't be renamed.
class SpeciesScreen extends ConsumerStatefulWidget {
  const SpeciesScreen({super.key, required this.propertyId});

  final String propertyId;

  @override
  ConsumerState<SpeciesScreen> createState() => _SpeciesScreenState();
}

class _SpeciesScreenState extends ConsumerState<SpeciesScreen>
    with SheetAsking<SpeciesScreen> {
  /// The keys of the groups open in "Not shown" (S07-30). A species
  /// turned off opens its group, so it stays in sight.
  final _openGroups = <String>{};

  /// Shows species [key] in pickers or not; a refused or failed write
  /// says "The species list couldn't be saved." (D45).
  Future<void> _setListed(String key, bool listed) async {
    final asked = ask();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await writeSucceeded(
      () => ref
          .read(propertySpeciesRepositoryProvider)
          .setListed(widget.propertyId, key, listed: listed),
    );
    if (!asked.still || saved) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(SpeciesTexts.saveFailed)));
  }

  void _add() =>
      unawaited(showSpeciesBox(context, propertyId: widget.propertyId));

  void _edit(PropertySpeciesChoice row) => unawaited(
    showSpeciesBox(context, propertyId: widget.propertyId, editing: row),
  );

  @override
  Widget build(BuildContext context) {
    final property = ref.watch(propertyProvider(widget.propertyId));
    final list = ref.watch(propertySpeciesListProvider(widget.propertyId));
    final Widget body;
    if (property.hasValue && property.value == null) {
      body = const _Message(propertyMissingMessage);
    } else if (list.hasError) {
      body = const _Message(SpeciesTexts.loadFailed);
    } else if (!property.hasValue || !list.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _list(list.requireValue);
    }
    return Scaffold(
      appBar: AppBar(title: const Text(SpeciesTexts.title)),
      body: body,
    );
  }

  Widget _list(PropertySpeciesList list) {
    return ListView(
      key: const ValueKey('species-list'),
      padding: padAboveSystemBar(context, const EdgeInsets.only(bottom: 24)),
      children: [
        const _Heading(
          SpeciesTexts.shownInPickers,
          key: ValueKey('species-shown'),
        ),
        for (final species in list.shown) _row(list, species, listed: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('species-add-button'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text(SpeciesTexts.addSpecies),
            ),
          ),
        ),
        const _Heading(
          SpeciesTexts.notShown,
          key: ValueKey('species-not-shown'),
        ),
        for (final section in list.notShownByGroup) ...[
          SpeciesGroupHeading(
            key: ValueKey('species-group-${section.group.key}'),
            section: section,
            open: _openGroups.contains(section.group.key),
            onTap: () => setState(() {
              if (!_openGroups.remove(section.group.key)) {
                _openGroups.add(section.group.key);
              }
            }),
          ),
          if (_openGroups.contains(section.group.key))
            for (final species in section.species)
              _row(list, species, listed: false),
        ],
      ],
    );
  }

  Widget _row(
    PropertySpeciesList list,
    SpeciesInfo species, {
    required bool listed,
  }) {
    final key = ValueKey('species-${species.key}');
    void toggle(bool value) {
      if (!value) {
        setState(
          () => _openGroups.add(
            list.catalog.groupOrOther(species.group?.key).key,
          ),
        );
      }
      unawaited(_setListed(species.key, value));
    }

    final row = list.rows[species.key];
    if (!list.isOwn(species) || row == null) {
      return SwitchListTile(
        key: key,
        minTileHeight: 56,
        title: Text(species.name),
        value: listed,
        onChanged: toggle,
        // The switch itself is a 48 dp target too, as the property's own
        // species' switches are (AC8).
        materialTapTargetSize: MaterialTapTargetSize.padded,
      );
    }
    final kind = list.kindNameOf(species);
    return ListTile(
      key: key,
      minTileHeight: 56,
      title: Text(species.name),
      subtitle: kind == null ? null : Text(kind),
      trailing: Semantics(
        label: species.name,
        child: Switch(
          key: ValueKey('species-switch-${species.key}'),
          value: listed,
          onChanged: toggle,
        ),
      ),
      onTap: () => _edit(row),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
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
