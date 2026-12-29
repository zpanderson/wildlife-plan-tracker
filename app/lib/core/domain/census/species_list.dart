/// A property's species list as the "Species" screen and the forms'
/// species picker show it (S07-5; CEN-7, D59, O81; design 6.1, 6.2):
/// which species are shown in pickers, which aren't, and the advice when
/// two species share a name.
///
/// Pure Dart: the screen (`features/properties/`), the picker and the
/// "Add a species" box (`core/widgets/`) read it through one provider
/// (`core/app/census_providers.dart`).
library;

import '../advice.dart';
import 'species.dart';

/// The texts of the species list, its box and its picker (S07-5; the
/// sprint's "Texts and labels", "Species").
abstract final class SpeciesTexts {
  /// Property details' row, the screen's title and the picker's title.
  static const title = 'Species';

  /// The row's summary: "6 listed", "1 listed".
  static String listed(int count) => '$count listed';

  /// The screen's two parts. Plain words (S08-8 R4, 2026-12-21); were
  /// "Shown in pickers" and "Not shown".
  static const shownInPickers = 'Species you count';
  static const notShown = 'Other species';

  /// The screen's button, the picker's last row and the box's title.
  static const addSpecies = 'Add a species';

  /// The box's title when it edits a property's own species.
  static const editSpecies = 'Edit species';

  /// The box's fields and buttons.
  static const name = 'Name';
  static const kind = 'Kind';
  static const cancel = 'Cancel';
  static const add = 'Add';
  static const save = 'Save';

  /// The picker's fold for the species not shown in pickers (S07-21).
  static const moreSpecies = 'More species';

  /// A group heading's count for a screen reader (S07-30): "16 species".
  static String speciesCount(int count) => '$count species';

  /// A refused or failed write.
  static const saveFailed = "The species list couldn't be saved.";

  /// The species file can't be read (S07-2 AC6).
  static const loadFailed = speciesListLoadFailedMessage;

  /// S07-5 AC4's advice: [name] is the other species' name as shown.
  static String sameName(String name) =>
      'Another species is already called $name.';
}

/// A property's species list (S07-5): the species file with the
/// property's rows applied.
///
/// - [shown]: the species shown in pickers ([listedSpecies]): the file's,
///   in file order, listed by the row's `listed`, else by the file's
///   default; then the property's own species, by name, listed unless the
///   row says not.
/// - [notShown]: the rest of the bundled list, in file order, then the
///   property's own species that aren't listed, by name.
/// - [moreSpecies]: the picker's "More species", which is [notShown]
///   (S07-21): a custom species turned off is one tap away in a form, so
///   it isn't added again under a new key.
///
/// A row whose key is neither in the file nor a named species of the
/// property's own (a key from a newer file, say) is in neither part: it
/// reads as "Unknown species" wherever it is counted (design 6.2).
final class PropertySpeciesList {
  PropertySpeciesList._(this.catalog, this._rows, this.shown, this.notShown);

  /// The list from [catalog] and the property's [rows].
  factory PropertySpeciesList.of(
    SpeciesCatalog catalog,
    Iterable<PropertySpeciesChoice> rows,
  ) {
    final byKey = {for (final row in rows) row.key: row};
    final shown = listedSpecies(catalog, byKey.values);
    final shownKeys = {for (final s in shown) s.key};
    final ownUnlisted =
        [
          for (final row in byKey.values)
            if (catalog.speciesByKey(row.key) == null &&
                row.name != null &&
                !shownKeys.contains(row.key))
              row,
        ]..sort((a, b) {
          final byName = a.name!.toLowerCase().compareTo(b.name!.toLowerCase());
          return byName != 0 ? byName : a.key.compareTo(b.key);
        });
    final notShown = [
      for (final species in catalog.species)
        if (!shownKeys.contains(species.key))
          resolveSpecies(species.key, catalog),
      for (final row in ownUnlisted)
        resolveSpecies(row.key, catalog, custom: byKey),
    ];
    return PropertySpeciesList._(
      catalog,
      Map.unmodifiable(byKey),
      List.unmodifiable(shown),
      List.unmodifiable(notShown),
    );
  }

  /// The species file.
  final SpeciesCatalog catalog;

  /// The property's rows, by species key.
  final Map<String, PropertySpeciesChoice> _rows;

  /// The species shown in pickers, in the picker's order.
  final List<SpeciesInfo> shown;

  /// The rest: the bundled list's, then the property's own unlisted.
  final List<SpeciesInfo> notShown;

  /// The picker's "More species": the "Species" screen's "Not shown", the
  /// rest of the bundled list in file order, then the property's own
  /// unlisted species by name (S07-21; design 6.1's "the rest of the
  /// bundled list", widened by the sprint's gap 23).
  List<SpeciesInfo> get moreSpecies => notShown;

  /// [notShown] (so the picker's "More species") under its groups'
  /// headings (S07-30 AC2): the file's groups in file order, each with its
  /// species in [notShown]'s order; a group with none is left out. A
  /// property's own species is under its kind, read as
  /// [SpeciesCatalog.groupOrOther] reads it.
  List<SpeciesSection> get notShownByGroup {
    final byGroup = <String, List<SpeciesInfo>>{};
    for (final species in notShown) {
      final key = catalog.groupOrOther(species.group?.key).key;
      (byGroup[key] ??= []).add(species);
    }
    return [
      for (final group in catalog.groups)
        if (byGroup[group.key] case final species?)
          SpeciesSection(group, List.unmodifiable(species)),
    ];
  }

  /// The file's species TPWD names for a box or a house (`nestBox`, D82), in
  /// file order, listed or not: what a box's picker offers first (S17-2).
  List<SpeciesInfo> get boxSpecies => [
    for (final species in catalog.species)
      if (species.nestBox) info(species.key),
  ];

  /// How many species pickers show: the row's "6 listed".
  int get listedCount => shown.length;

  /// The property's rows, by species key.
  Map<String, PropertySpeciesChoice> get rows => _rows;

  /// Species [key] as this list names it, or "Unknown species".
  SpeciesInfo info(String key) => resolveSpecies(key, catalog, custom: _rows);

  /// Whether [species] is the property's own (not the file's).
  bool isOwn(SpeciesInfo species) => catalog.speciesByKey(species.key) == null;

  /// A property's own species' kind, shown under its name ("Predators");
  /// null for the file's species.
  String? kindNameOf(SpeciesInfo species) =>
      isOwn(species) ? species.group?.name : null;

  /// The kinds "Add a species" offers: the file's groups, in file order.
  List<SpeciesGroup> get kinds => catalog.groups;

  /// The kind a new species starts with: "Other".
  String get defaultKind => SpeciesGroups.other;

  /// S07-5 AC4: the advice when [name] (trimmed, compared without case)
  /// is already the name of another of the property's species, from the
  /// file or its own, shown or not; [except] is the species being edited.
  /// A Recommendation, never a block (O18). Null when no other species has
  /// it, or [name] is blank (the field's own error says so).
  Advice? sameNameAdvice(String name, {String? except}) {
    final wanted = name.trim().toLowerCase();
    if (wanted.isEmpty) return null;
    final other = _sameNamed(wanted, except: except);
    if (other == null) return null;
    return Advice.recommendation(SpeciesTexts.sameName(other));
  }

  /// The name of another species called [wanted] (trimmed and lower
  /// case), as it is shown, or null.
  String? _sameNamed(String wanted, {String? except}) {
    for (final species in catalog.species) {
      if (species.key == except) continue;
      if (species.name.trim().toLowerCase() == wanted) return species.name;
    }
    for (final row in _rows.values) {
      final rowName = row.name;
      if (row.key == except || rowName == null) continue;
      if (catalog.speciesByKey(row.key) != null) continue;
      if (rowName.trim().toLowerCase() == wanted) return rowName;
    }
    return null;
  }
}

/// One group's heading and its species (S07-30): "Nongame" and the
/// nongame species not shown in pickers.
final class SpeciesSection {
  const SpeciesSection(this.group, this.species);

  /// The group, whose name is the heading.
  final SpeciesGroup group;

  /// Its species, never empty.
  final List<SpeciesInfo> species;
}
