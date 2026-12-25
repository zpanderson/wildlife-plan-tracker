/// The words of the report map's key (S13-4; map-work.md 1.2, 4.6): a
/// place's size, what it is used for and the year's work there. Pure.
library;

import 'package:characters/characters.dart';

import '../details/entry_answers.dart';
import '../details/work_details.dart';
import '../formatting.dart';
import '../map/feature_details.dart' show featureMeasure;
import '../map/geometry.dart';
import '../map/map_feature.dart';
import 'report_map.dart';
import 'year_report.dart';

/// How much of a place's work its key says: this many kinds of work, each
/// with this many dates. Work by activity has every entry.
const keyWorkMaxKinds = 3;
const keyWorkMaxDates = 4;

/// The longest answer the key repeats, in characters.
const keyAnswerMaxLength = 60;

/// How much of what a place is used for its key says (S15-11): this many
/// practices, fewer when their names are longer than this together.
const keyUsesMax = 3;
const keyUsesMaxLength = 80;

/// The most characters the uses and the work have beside its place's name; longer, it is
/// a paragraph under the row (D53).
const keyCellMaxLength = 120;

/// Under the key when it leaves entries out.
const keyMoreWorkText = 'Work by activity lists every entry.';

/// A place's size in the key, "2.0 acres" or "3.18 miles"; null for a
/// point, and for a shape that can't be read or measured.
String? keySizeText(MapFeatureInfo place) {
  if (place.geometry == null || place.geometry is PointGeometry) return null;
  final measure = featureMeasure(place);
  return measure.text == cantBeMeasuredLabel ? null : measure.text;
}

/// What was done at a place in the year, in words, and whether some of its
/// entries were left out.
typedef KeyWork = ({String text, bool isCut});

/// What a place is used for: "For warm-season food plots, cool-season food
/// plots and 2 more"; null for nothing, and when its [worked] practices,
/// which the key names with their dates, are all it is used for.
String? keyUsesText(
  List<ReportPlaceUse> uses, {
  Set<String> worked = const {},
}) {
  if (uses.every((use) => worked.contains(use.practiceKey))) return null;
  final names = {for (final use in uses) use.name}.toList();
  var shown = keyUsesMax;
  while (shown > 1 &&
      cappedList(names, max: shown).characters.length > keyUsesMaxLength) {
    shown--;
  }
  return 'For ${cappedList(names, max: shown)}';
}

/// The year's [entries] at one place: "Food plots (Milo, cowpeas): Apr 12,
/// Oct 3". Each practice in its own words with the answer Log work asked
/// for first, when it is short, and the dates; null with no entry.
///
/// At most [keyWorkMaxKinds] of these, by their first dates, each with its
/// first [keyWorkMaxDates] dates and "and 48 more"; the entries of any
/// others are counted: "6 more entries".
KeyWork? keyWork(
  Iterable<ReportWorkEntry> entries, {
  WorkDetails? details,
  Map<String, Map<String, String>> answers = const {},
}) {
  final kinds = <String, List<ReportWorkEntry>>{};
  for (final entry in entries.toList()..sort(_byDate)) {
    final what = entry.exported.practice?.trim() ?? '';
    final answer = _firstAnswer(details, answers[entry.entry.id]);
    kinds
        .putIfAbsent(
          '${what.isEmpty ? entry.exported.activity.label : what}'
          '${answer == null ? '' : ' ($answer)'}',
          () => [],
        )
        .add(entry);
  }
  if (kinds.isEmpty) return null;
  var isCut = false;
  final parts = <String>[];
  for (final MapEntry(key: what, value: work) in kinds.entries.take(
    keyWorkMaxKinds,
  )) {
    final dates = <String>[];
    var shown = 0;
    for (final entry in work) {
      final date = _dateText(entry);
      if (!dates.contains(date)) {
        if (dates.length == keyWorkMaxDates) break;
        dates.add(date);
      }
      shown++;
    }
    final more = work.length - shown;
    if (more > 0) isCut = true;
    parts.add(
      '$what: ${dates.join(', ')}'
      '${more == 0 ? '' : ' and ${formatNumber(more)} more'}',
    );
  }
  final others = kinds.values
      .skip(keyWorkMaxKinds)
      .fold(0, (sum, work) => sum + work.length);
  if (others > 0) {
    isCut = true;
    parts.add(
      others == 1 ? '1 more entry' : '${formatNumber(others)} more entries',
    );
  }
  return (text: parts.join('; '), isCut: isCut);
}

/// "Apr 12", or "Apr 12 – Apr 14": the year is the map's.
String _dateText(ReportWorkEntry entry) {
  final start = formatMonthDay(entry.exported.startDate);
  final end = formatMonthDay(entry.exported.endDate);
  return start == end ? start : '$start – $end';
}

int _byDate(ReportWorkEntry a, ReportWorkEntry b) {
  final byStart = a.exported.startDate.compareTo(b.exported.startDate);
  if (byStart != 0) return byStart;
  final byLogged = a.exported.createdAt.compareTo(b.exported.createdAt);
  return byLogged != 0 ? byLogged : a.entry.id.compareTo(b.entry.id);
}

/// The first answer in words to a question asked under the amount. A "Yes"
/// or a number says nothing without its question.
String? _firstAnswer(WorkDetails? details, Map<String, String>? answers) {
  if (details == null || answers == null) return null;
  for (final answer in readAnswers(details, answers)) {
    if (!answer.question.isAskedFirst) continue;
    if (answer.question.kind
        case DetailKind.text || DetailKind.choice || DetailKind.choices) {
      final text = answer.text.trim();
      return text.isEmpty || text.characters.length > keyAnswerMaxLength
          ? null
          : text;
    }
  }
  return null;
}

/// Before the places that share a marker: "4 to 7: one marker on the map;
/// see close-up 1".
String keySharedText(MapMarker marker, MapCloseUp? closeUp) =>
    '${marker.number}: one marker on the map'
    '${closeUp == null ? '' : '; see close-up ${closeUp.number}'}';

/// A close-up page's title: "Close-up 1: places 4 to 7".
String closeUpTitle(MapCloseUp closeUp) =>
    'Close-up ${closeUp.number}: places ${closeUp.numbers}';

/// Under a close-up, every place on it by number: "4 Box 2".
List<String> closeUpPlaceNames(MapCloseUp closeUp) {
  final places = [for (final m in closeUp.view.markers) ...m.places]
    ..sort((a, b) => a.number! - b.number!);
  return [for (final place in places) '${place.number} ${place.feature.name}'];
}
