/// A nest box check: what one entry found in one box (S17-1, S17-3; D78,
/// D79; nest box design 5.2 and 5.3). A "box" is a nest box or a bat house.
library;

import '../map/map_feature.dart' show MapFeatureType;

/// The kinds of place that are checked as boxes.
const boxTypes = {MapFeatureType.nestBox, MapFeatureType.batHouse};

/// `feature_facts.fact_key`: a place's own facts. A list that grows (D17),
/// with permanent words (D6, D109).
abstract final class FeatureFactKeys {
  /// What a box is for: a catalog or custom species key.
  static const targetSpecies = 'nest_box.target_species';
}

/// The species a place of [type] is for: [stored], its
/// [FeatureFactKeys.targetSpecies]; else `bats` for a bat house, and null
/// for a nest box that doesn't say. Null for any other place, whatever is
/// stored (it may have been a box).
String? boxTargetSpecies(MapFeatureType type, String? stored) => switch (type) {
  MapFeatureType.batHouse => stored ?? 'bats',
  MapFeatureType.nestBox => stored,
  _ => null,
};

/// What a box says it is for: "For Eastern bluebird".
String boxForLine(String speciesName) => 'For $speciesName';

/// The most a check takes (nest box design 5.3, 5.6): a number past it, or
/// below zero, and a note over its length block a save.
const maxBoxAdults = 99999;
const maxBoxEggsOrYoung = 999;
const maxBoxNotesLength = 500;

/// `nest_box_checks.status`: what is in the box. A list that grows (D17),
/// with permanent words (D6).
abstract final class BoxStatuses {
  static const empty = 'empty';
  static const nest = 'nest';
  static const eggs = 'eggs';
  static const young = 'young';
  static const fledged = 'fledged';
  static const failed = 'failed';

  /// Adults or signs with no nest: bats, or an owl in winter.
  static const roost = 'roost';

  /// Every status this build knows, in the order the screen offers them.
  static const all = [empty, nest, eggs, young, fledged, failed, roost];
}

/// `nest_box_checks.actions`: what was done at the box. A list that grows
/// (D17), with permanent words (D6).
abstract final class BoxActions {
  static const cleaned = 'cleaned';
  static const removedNest = 'removedNest';
  static const repaired = 'repaired';
  static const removedPests = 'removedPests';

  /// Every action this build knows, in the order the screen offers them.
  static const all = [cleaned, removedNest, repaired, removedPests];
}

/// What was found in a box, as the screen saves it and as it is stored. A
/// word this build doesn't know is kept (D16).
final class BoxFinding {
  /// [actions] are kept sorted, each once: the one stored form.
  BoxFinding({
    required this.status,
    this.speciesKey,
    this.adults,
    this.eggs,
    this.young,
    Iterable<String> actions = const [],
    this.notes,
  }) : actions = List.unmodifiable(actions.toSet().toList()..sort());

  /// One of [BoxStatuses], or a newer build's word.
  final String status;

  /// A catalog or custom species key; null for "Not sure" and an empty box.
  final String? speciesKey;

  /// Null is not counted, never zero.
  final int? adults;
  final int? eggs;
  final int? young;

  /// [BoxActions], or a newer build's words.
  final List<String> actions;

  final String? notes;

  bool get isEmpty => status == BoxStatuses.empty;

  @override
  bool operator ==(Object other) =>
      other is BoxFinding &&
      other.status == status &&
      other.speciesKey == speciesKey &&
      other.adults == adults &&
      other.eggs == eggs &&
      other.young == young &&
      other.actions.join('\n') == actions.join('\n') &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(
    status,
    speciesKey,
    adults,
    eggs,
    young,
    Object.hashAll(actions),
    notes,
  );
}

/// One live check of a live entry, as the rules read it.
final class BoxCheck {
  const BoxCheck({
    required this.id,
    required this.entryId,
    required this.featureId,
    required this.date,
    required this.createdAt,
    this.updatedAt,
    required this.finding,
  });

  final String id;

  /// The round.
  final String entryId;

  /// The box.
  final String featureId;

  /// The round's date, as entries have it.
  final DateTime date;

  /// When the box was checked: orders two checks of one date.
  final DateTime createdAt;

  /// When it was last changed, for the CSV (S17-8); null when not read.
  final DateTime? updatedAt;

  final BoxFinding finding;
}
