/// An entry's census line on its tile (S07-3 AC16; design 6.1; the
/// backlog's "Texts and labels", "The entry tile's census line"). Computed
/// from the survey's totals or the harvest's fields and the species file;
/// never stored.
library;

import '../formatting.dart';
import 'census_records.dart';
import 'count_lines.dart';
import 'species.dart';

/// A survey with no counts, or only zeros.
const nothingCountedText = 'Nothing counted';

/// A survey's census line: the species most counted first (ties by name),
/// the first with its classes, the others as totals: "90 white-tailed
/// deer: 14 bucks, 36 does, 22 fawns, 18 unidentified; 2 feral hogs; 1
/// coyote" (Q252: the species' plural from the file). A class of 0 is left
/// out; classes the species' labels don't name add ", 2 other"; a species
/// with one class (a plain count) or an unknown one shows its total alone.
/// Species this build doesn't know are added up into one part, "5 unknown
/// species" (S07-7, QA round 1's observation 3). "Nothing counted" when
/// nothing was.
String surveyCensusLine(
  SurveyTotals totals,
  SpeciesCatalog catalog, {
  Map<String, PropertySpeciesChoice> custom = const {},
}) {
  final counted = _countedSpecies(totals, catalog, custom);
  if (counted.isEmpty) return nothingCountedText;
  final first = counted.first;
  final firstText = first.species.counted(first.total);
  final classes = _classesText(first.species, first.classes);
  return [
    classes == null ? firstText : '$firstText: $classes',
    for (final other in counted.skip(1)) other.species.counted(other.total),
  ].join('; ');
}

/// A survey's counts on the Entry screen (S07-7 AC8), one line a species,
/// most counted first (ties by name): "White-tailed deer: 14 bucks, 36
/// does, 22 fawns, 18 unidentified (90)"; a species with one class,
/// "Songbirds: 12"; the species this build doesn't know, added up, "Unknown
/// species: 3"; a class its labels don't name adds ", 2 other". Empty when
/// nothing was counted ("Nothing counted" is the screen's).
List<String> surveyCountLines(
  SurveyTotals totals,
  SpeciesCatalog catalog, {
  Map<String, PropertySpeciesChoice> custom = const {},
}) => [
  for (final counted in _countedSpecies(totals, catalog, custom))
    switch (_classesText(counted.species, counted.classes)) {
      final classes? => '${counted.species.name}: $classes (${counted.total})',
      null => '${counted.species.name}: ${counted.total}',
    },
];

typedef _Counted = ({SpeciesInfo species, int total, Map<String, int> classes});

/// [totals]' species with a count above 0, most counted first, with the
/// species this build doesn't know added up into one.
List<_Counted> _countedSpecies(
  SurveyTotals totals,
  SpeciesCatalog catalog,
  Map<String, PropertySpeciesChoice> custom,
) {
  final counted = <_Counted>[];
  SpeciesInfo? unknown;
  var unknownTotal = 0;
  for (final key in totals.speciesKeys) {
    final total = totals.speciesTotal(key);
    if (total <= 0) continue;
    final species = resolveSpecies(key, catalog, custom: custom);
    if (!species.known) {
      unknown ??= species;
      unknownTotal += total;
      continue;
    }
    counted.add((
      species: species,
      total: total,
      classes: totals.classesOf(key),
    ));
  }
  if (unknown != null) {
    counted.add((species: unknown, total: unknownTotal, classes: const {}));
  }
  return counted..sort(_mostCountedFirst);
}

int _mostCountedFirst(_Counted a, _Counted b) {
  final byTotal = b.total.compareTo(a.total);
  if (byTotal != 0) return byTotal;
  final byName = a.species.name.toLowerCase().compareTo(
    b.species.name.toLowerCase(),
  );
  if (byName != 0) return byName;
  return a.species.key.compareTo(b.species.key);
}

/// "14 bucks, 36 does, 22 fawns, 18 unidentified, 2 other", or null when
/// the species has one class or none ([SpeciesInfo.labels]).
String? _classesText(SpeciesInfo species, Map<String, int> classes) {
  final labels = species.labels;
  if (labels == null || labels.classes.length < 2) return null;
  final parts = <String>[];
  for (final label in labels.classes) {
    final count = classes[label.key] ?? 0;
    if (count > 0) parts.add(label.counted(count));
  }
  var other = 0;
  for (final MapEntry(key: classKey, value: count) in classes.entries) {
    if (labels.labelFor(classKey) == null) other += count;
  }
  if (other > 0) parts.add(species.classLabel('').counted(other));
  return parts.join(', ');
}

/// What a harvested animal's sex is called for [species]: its label set's
/// adult male or female ("Buck", "Gobbler", "Boar"), else "Male" or
/// "Female"; null when [sex] isn't recorded (or isn't a word this build
/// knows).
String? harvestSexLabel(SpeciesInfo species, String? sex) {
  final (classKey, fallback) = switch (sex) {
    HarvestSexes.male => (CensusClassKeys.adultMale, 'Male'),
    HarvestSexes.female => (CensusClassKeys.adultFemale, 'Female'),
    _ => (null, null),
  };
  if (classKey == null) return null;
  return species.labels?.labelFor(classKey)?.label ?? fallback;
}

/// A harvest record's census line: "White-tailed deer · Buck · 3.5 years ·
/// 142 lb"; more than one animal, "12 mourning doves"; a part not recorded
/// is left out with its " · ".
String harvestCensusLine({
  required String speciesKey,
  required int quantity,
  String? sex,
  double? ageYears,
  double? weightLb,
  required SpeciesCatalog catalog,
  Map<String, PropertySpeciesChoice> custom = const {},
}) {
  final species = resolveSpecies(speciesKey, catalog, custom: custom);
  return [
    quantity > 1 ? species.counted(quantity) : species.name,
    ?harvestSexLabel(species, sex),
    if (ageYears != null)
      '${formatNumber(ageYears)} ${ageYears == 1 ? 'year' : 'years'}',
    if (weightLb != null) '${formatNumber(weightLb)} lb',
  ].join(' · ');
}
