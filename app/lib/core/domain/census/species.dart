/// The species file's types (S07-2; D59, design 6.2): what each class is
/// called for a kind of animal, the groups that say how a species is
/// counted and measured, and the species themselves, all by permanent key.
///
/// Pure Dart, so the census rules can use them; `core/catalog/species.dart`
/// reads `assets/catalog/species.json` into them. Names and plurals come
/// from the file and are never stored (D13): a count stores only its keys.
library;

import '../data_format.dart';

/// The five class keys a count line can hold (design 6.2). They don't
/// depend on the species; what a class is called does ([ClassLabels]).
abstract final class CountClasses {
  /// A buck, a gobbler, a boar, a male.
  static const adultMale = 'adultMale';

  /// A doe, a hen, a sow, a female.
  static const adultFemale = 'adultFemale';

  /// A fawn, a poult, a piglet, a young animal.
  static const young = 'young';

  /// An adult of either sex (`aged` label set).
  static const adult = 'adult';

  /// Not identified, or a plain count (`count` label set).
  static const unidentified = 'unidentified';

  /// The five, in the order a label set lists them.
  static const all = [adultMale, adultFemale, young, adult, unidentified];
}

/// Group keys the rules name (the file holds all ten).
abstract final class SpeciesGroups {
  /// White-tailed and the other deer: herd figures, antlers, lactation.
  static const deer = 'deer';

  /// Where an entry with an unknown group reads (D16, D17).
  static const other = 'other';
}

/// The form's boxes a group checks (S07-14; `formBox` in the file).
abstract final class FormBoxes {
  /// PWD-888's "Deer".
  static const deer = 'deer';

  /// PWD-888's "Game birds".
  static const gameBirds = 'gameBirds';
}

/// What a species key and a label set's key in the file look like (S07-2
/// AC5): lowercase letters, digits and underscores, starting with a
/// letter, so a catalog key never starts with `custom.` and has no dot.
final speciesFileKeyPattern = RegExp(r'^[a-z][a-z0-9_]*$');

/// The start of a property's own species' key (D59): `custom.` and a UUID.
const customSpeciesPrefix = 'custom.';

/// What a key the parser reads looks like: [speciesFileKeyPattern], with
/// capitals allowed after the first letter, because design 6.2's group keys
/// (`gameBird`, `smallGame`) and class keys (`adultMale`) are camel case.
/// Still no dot, so never `custom.`.
final speciesFileReadKeyPattern = RegExp(r'^[a-z][a-zA-Z0-9_]*$');

/// What a species key this build doesn't know reads as (design 6.2).
const unknownSpeciesLabel = 'Unknown species';

/// [unknownSpeciesLabel] inside a sentence ("3 unknown species").
const unknownSpeciesPlural = 'unknown species';

/// What a class key this build doesn't know (or the species' label set
/// doesn't name) reads as (design 6.2).
const otherClassLabel = 'Other';

/// [otherClassLabel] inside a sentence ("1 other", "2 other").
const otherClassPlural = 'other';

/// What a screen says when the species file can't be read (S07-2 AC6).
const speciesListLoadFailedMessage = "The species list couldn't be loaded.";

/// One class in a label set: "Buck", "buck" and "bucks".
final class ClassLabel {
  const ClassLabel({
    required this.key,
    required this.label,
    required this.singular,
    required this.plural,
  });

  /// One of [CountClasses.all].
  final String key;

  /// The label on a button or a column: "Buck".
  final String label;

  /// In a sentence with a number other than 1: "14 bucks".
  final String plural;

  /// In a sentence with the number 1: "1 buck".
  final String singular;

  /// "1 buck", "14 bucks", "0 does".
  String counted(int count) => '$count ${count == 1 ? singular : plural}';

  @override
  String toString() => 'ClassLabel($key, $label, $plural)';
}

/// A label set (`classLabels` in the file): what each class key is called
/// for a kind of animal, in the order shown.
final class ClassLabels {
  ClassLabels({required this.key, required List<ClassLabel> classes})
    : classes = List.unmodifiable(classes);

  /// `deer`, `turkey`, `hog`, `sexed`, `aged`, `count`, ...
  final String key;

  /// In display order.
  final List<ClassLabel> classes;

  /// The class [classKey]'s label, or null when this set doesn't name it.
  ClassLabel? labelFor(String classKey) {
    for (final label in classes) {
      if (label.key == classKey) return label;
    }
    return null;
  }

  /// The class keys this set names, in display order.
  List<String> get classKeys => [for (final c in classes) c.key];

  /// Whether it names bucks, does, fawns and unidentified, which the
  /// ratios and the tally's four buttons need (S07-2 AC5).
  bool get namesHerdClasses => const [
    CountClasses.adultMale,
    CountClasses.adultFemale,
    CountClasses.young,
    CountClasses.unidentified,
  ].every(classKeys.contains);

  @override
  String toString() => 'ClassLabels($key)';
}

/// A group of species (`groups` in the file): how its species are counted
/// and measured. Each fact is a named field, so a new fact is a new field.
final class SpeciesGroup {
  const SpeciesGroup({
    required this.key,
    required this.name,
    required this.labels,
    this.herdFigures = false,
    this.antlers = false,
    this.lactation = false,
    this.formBox,
  });

  /// A permanent key: `deer`, `hoofed`, ...
  final String key;

  /// Its name in "Add a species"'s "Kind": "Other hoofed animals".
  final String name;

  /// The key of its label set.
  final String labels;

  /// Whether acres per deer and the ratios are worked out for it.
  final bool herdFigures;

  /// Whether a harvest record takes antler measures.
  final bool antlers;

  /// Whether a harvest record takes "Lactating".
  final bool lactation;

  /// The PWD-888 box it checks ([FormBoxes]), or null.
  final String? formBox;

  @override
  String toString() => 'SpeciesGroup($key)';
}

/// A species in the file.
final class CatalogSpecies {
  const CatalogSpecies({
    required this.key,
    required this.name,
    required this.singular,
    required this.plural,
    required this.group,
    this.listed = false,
  });

  /// A permanent key: `white_tailed_deer`.
  final String key;

  /// "White-tailed deer".
  final String name;

  /// After a count of 1: "white-tailed deer", "duck", "Rio Grande turkey".
  final String singular;

  /// "white-tailed deer", "feral hogs", "Rio Grande turkeys".
  final String plural;

  /// Its group's key.
  final String group;

  /// Whether a new property's pickers show it (O81).
  final bool listed;

  @override
  String toString() => 'CatalogSpecies($key)';
}

/// The species file, read (S07-2).
final class SpeciesCatalog {
  SpeciesCatalog({
    this.format = supportedDataFormat,
    required this.version,
    required this.updated,
    required this.sourceName,
    required this.sourceUrl,
    required this.retrievedOn,
    required List<ClassLabels> classLabels,
    required List<SpeciesGroup> groups,
    required List<CatalogSpecies> species,
  }) : classLabels = List.unmodifiable(classLabels),
       groups = List.unmodifiable(groups),
       species = List.unmodifiable(species),
       _labels = {for (final l in classLabels) l.key: l},
       _groups = {for (final g in groups) g.key: g},
       _species = {for (final s in species) s.key: s};

  /// The file's format (D13).
  final int format;

  /// The file's data revision (D13), which only goes up.
  final int version;

  /// The day the file was last changed (date-only UTC).
  final DateTime updated;

  /// What the list is (`source.name`).
  final String sourceName;

  /// Where it was checked (`source.url`).
  final String sourceUrl;

  /// The day the names were checked against TPWD (`source.retrievedOn`,
  /// date-only UTC).
  final DateTime retrievedOn;

  /// In file order.
  final List<ClassLabels> classLabels;

  /// In file order.
  final List<SpeciesGroup> groups;

  /// In file order.
  final List<CatalogSpecies> species;

  final Map<String, ClassLabels> _labels;
  final Map<String, SpeciesGroup> _groups;
  final Map<String, CatalogSpecies> _species;

  /// The species [key], or null when the file has none.
  CatalogSpecies? speciesByKey(String key) => _species[key];

  /// The group [key], or null when the file has none.
  SpeciesGroup? groupByKey(String key) => _groups[key];

  /// The label set [key], or null when the file has none.
  ClassLabels? labelsByKey(String key) => _labels[key];

  /// The group [key], or the `other` group when the file has none.
  SpeciesGroup groupOrOther(String? key) =>
      (key == null ? null : _groups[key]) ?? _groups[SpeciesGroups.other]!;

  /// The species a new property's pickers show (O81), in file order.
  List<CatalogSpecies> get listedByDefault => [
    for (final s in species)
      if (s.listed) s,
  ];
}

/// A `property_species` row, read (CEN-7; design 6.2): a catalog
/// species' choice to be listed or not, or a property's own species
/// (a `custom.` key) with the name typed and the kind chosen.
final class PropertySpecies {
  const PropertySpecies({
    required this.key,
    this.name,
    this.group,
    this.listed,
  });

  /// A catalog key, or `custom.` and a UUID.
  final String key;

  /// A custom species' name; null for a catalog species (never stored).
  final String? name;

  /// A custom species' kind (a group key of the file); null reads as
  /// `other`.
  final String? group;

  /// Shown in pickers (true) or not (false); null means the file's
  /// default (a custom species is listed by default).
  final bool? listed;

  /// Whether it is the property's own species.
  bool get isCustom => key.startsWith(customSpeciesPrefix);
}

/// A species key read for showing: from the file, from the property's own
/// rows, or unknown (design 6.2, "Reading tolerantly").
final class SpeciesInfo {
  const SpeciesInfo._({
    required this.key,
    required this.name,
    required this.plural,
    required this.singular,
    required this.group,
    required this.labels,
    required this.known,
  });

  /// The key as stored.
  final String key;

  /// "White-tailed deer"; [unknownSpeciesLabel] when unknown.
  final String name;

  /// In a sentence with a number other than 1: "white-tailed deer".
  final String plural;

  /// In a sentence with the number 1: "coyote", "Rio Grande turkey".
  final String singular;

  /// Its group, or null when the species is unknown.
  final SpeciesGroup? group;

  /// Its group's label set, or null when unknown.
  final ClassLabels? labels;

  /// Whether the file or the property's rows name it.
  final bool known;

  /// "1 coyote", "2 feral hogs", "90 white-tailed deer".
  String counted(int count) => '$count ${count == 1 ? singular : plural}';

  /// What class [classKey] is called for this species: the label set's
  /// class, or "Other" for a class it doesn't name (design 6.2).
  ClassLabel classLabel(String classKey) =>
      labels?.labelFor(classKey) ??
      ClassLabel(
        key: classKey,
        label: otherClassLabel,
        singular: otherClassPlural,
        plural: otherClassPlural,
      );
}

/// The species [key] as [catalog] and the property's rows ([custom], by
/// key) name it, or "Unknown species" (design 6.2). A custom species'
/// name stands as typed for both its singular and its plural (Q252).
SpeciesInfo resolveSpecies(
  String key,
  SpeciesCatalog catalog, {
  Map<String, PropertySpecies> custom = const {},
}) {
  final fromFile = catalog.speciesByKey(key);
  if (fromFile != null) {
    final group = catalog.groupOrOther(fromFile.group);
    return SpeciesInfo._(
      key: key,
      name: fromFile.name,
      plural: fromFile.plural,
      singular: fromFile.singular,
      group: group,
      labels: catalog.labelsByKey(group.labels),
      known: true,
    );
  }
  final own = custom[key];
  final ownName = own?.name;
  if (own != null && ownName != null) {
    final group = catalog.groupOrOther(own.group);
    return SpeciesInfo._(
      key: key,
      name: ownName,
      plural: ownName,
      singular: ownName,
      group: group,
      labels: catalog.labelsByKey(group.labels),
      known: true,
    );
  }
  return SpeciesInfo._(
    key: key,
    name: unknownSpeciesLabel,
    plural: unknownSpeciesPlural,
    singular: unknownSpeciesPlural,
    group: null,
    labels: null,
    known: false,
  );
}

/// The property's listed species in the picker's order (CEN-7): the
/// file's, in file order, then the property's own by name; each listed by
/// its row's `listed`, else by the file's default (a custom species by
/// default is listed). [rows] are the property's `property_species` rows.
List<SpeciesInfo> listedSpecies(
  SpeciesCatalog catalog,
  Iterable<PropertySpecies> rows,
) {
  final byKey = {for (final row in rows) row.key: row};
  final own =
      [
        for (final row in byKey.values)
          if (catalog.speciesByKey(row.key) == null && row.name != null) row,
      ]..sort((a, b) {
        final byName = a.name!.toLowerCase().compareTo(b.name!.toLowerCase());
        return byName != 0 ? byName : a.key.compareTo(b.key);
      });
  return [
    for (final species in catalog.species)
      if (byKey[species.key]?.listed ?? species.listed)
        resolveSpecies(species.key, catalog),
    for (final row in own)
      if (row.listed ?? true) resolveSpecies(row.key, catalog, custom: byKey),
  ];
}

/// The main species (S07-3 AC19; Q255): the first listed species, in the
/// picker's order, whose group has herd figures; with none listed, the
/// file's first species of such a group (white-tailed deer). The tally's
/// four buttons count it, and S07-12 shows its figures first. Null only
/// when the file has no such species.
String? mainSpeciesKey(SpeciesCatalog catalog, Iterable<PropertySpecies> rows) {
  for (final species in listedSpecies(catalog, rows)) {
    if (species.group?.herdFigures ?? false) return species.key;
  }
  for (final species in catalog.species) {
    if (catalog.groupOrOther(species.group).herdFigures) return species.key;
  }
  return null;
}
