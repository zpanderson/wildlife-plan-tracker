/// The year's entries that aren't tied to a place on the map though the map
/// measures their work (S13-5; map-work.md 4.1; D92, Q295): what the review
/// says before a build. The map is offered first and never required, so it
/// is only ever advice. Pure.
library;

import '../activity.dart';
import '../advice.dart';
import '../entry_rules.dart';
import '../map/picked_places.dart' show PlaceWords;
import '../map/practice_places.dart';
import '../plan_rules.dart';
import 'report_review.dart' show entryText;
import 'year_report.dart';

/// An entry with no place, and what its practice picks.
final class EntryOffMap {
  const EntryOffMap({
    required this.entry,
    required this.practice,
    required this.places,
  });

  final EntryInfo entry;
  final PlannedPracticeInfo practice;
  final PracticePlaces places;

  /// "Apr 12 · Warm-season food plots · 2 acres".
  String get text => entryText(entry, practice);

  /// What Log work's list of places is called: "Choose food plots".
  String get toChoose => PlaceWords(
    places,
    unit: practice.unit,
    countWord: practice.countWord,
  ).chooseTitle;
}

/// [report]'s entries for a practice whose places are worth asking for
/// ([PracticePlaces.isWorthAsking]) that are linked to none, by date.
/// [placesOf] is what a practice picks (`placesFor`, from the catalog).
///
/// A place linked as "where" ties an entry to the map too. Census work is
/// left out, as Log work asks for its route or place in its own form.
List<EntryOffMap> entriesOffMap(
  YearReport report,
  PracticePlaces? Function(PlannedPracticeInfo practice) placesOf,
) =>
    [
      for (final work in report.workEntries)
        if (work.practice case final practice?
            when practice.activity != Activity.census &&
                work.entry.featureIds.isEmpty)
          if (placesOf(practice) case final places? when places.isWorthAsking)
            EntryOffMap(
              entry: work.entry.info,
              practice: practice,
              places: places,
            ),
    ]..sort((a, b) {
      final byDate = a.entry.startDate.compareTo(b.entry.startDate);
      return byDate != 0 ? byDate : a.entry.id.compareTo(b.entry.id);
    });

/// "4 entries aren't tied to places on the map."; null with none.
Advice? entriesOffMapAdvice(int count) => switch (count) {
  0 => null,
  1 => const Advice.note("1 entry isn't tied to a place on the map."),
  _ => Advice.note("$count entries aren't tied to places on the map."),
};

/// The advice's button, and the title of the page it opens.
const choosePlacesLabel = 'Choose places';

/// The page: what a tap does, and what it says once no entry is left.
const entriesOffMapLine =
    'Open an entry to choose where the work was. You can build the report '
    'without this.';
const noEntriesOffMapText = 'No entries are left to tie to the map.';
