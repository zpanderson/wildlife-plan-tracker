/// Map features: their types, default names and field checks (S03-6 AC8 to
/// AC10; M2, D17, O10, O18).
library;

import '../activity.dart';
import '../advice.dart';
import '../ids.dart';
import '../text_input.dart';
import 'geometry.dart';
import 'placement.dart';

/// The feature types (section 1's table, MAP-2). Stored by [name] as plain
/// text with no list CHECK, so the list can grow (D17); a name this version
/// doesn't know reads as its kind's "other" type ([fromName]).
enum MapFeatureType {
  feeder(GeometryKind.point, 'Feeder', 'Feeder', Activity.supplementalFood),
  waterSource(
    GeometryKind.point,
    'Water source',
    'Water source',
    Activity.supplementalWater,
  ),
  nestBox(
    GeometryKind.point,
    'Nest box or bird house',
    'Nest box',
    Activity.supplementalShelter,
  ),

  /// Bat house and Raptor pole (S13-2; map-work.md 4.4): the form counts
  /// them apart from nest boxes. Their stored names are permanent (D6).
  batHouse(
    GeometryKind.point,
    'Bat house',
    'Bat house',
    Activity.supplementalShelter,
  ),
  raptorPole(
    GeometryKind.point,
    'Raptor pole',
    'Raptor pole',
    Activity.supplementalShelter,
  ),
  blindOrStand(GeometryKind.point, 'Blind or stand', 'Stand', Activity.census),
  gameCamera(GeometryKind.point, 'Game camera', 'Camera', Activity.census),
  photoPoint(GeometryKind.point, 'Photo point', 'Photo point', null),
  gate(GeometryKind.point, 'Gate', 'Gate', null),

  /// Trap and Erosion structure (S04-8; design 4.4, O28). Their stored
  /// names are permanent (D6); a build without them reads each as "Other
  /// point" and keeps the name (D16, D17).
  trap(GeometryKind.point, 'Trap', 'Trap', Activity.predatorControl),
  erosionStructure(
    GeometryKind.point,
    'Erosion structure',
    'Erosion structure',
    Activity.erosionControl,
  ),
  otherPoint(GeometryKind.point, 'Other point', 'Point', null),
  spotlightRoute(
    GeometryKind.line,
    'Spotlight route',
    'Spotlight route',
    Activity.census,
  ),
  fence(GeometryKind.line, 'Fence', 'Fence', null),
  road(GeometryKind.line, 'Road', 'Road', null),
  otherLine(GeometryKind.line, 'Other line', 'Line', null),
  foodPlot(
    GeometryKind.area,
    'Food plot',
    'Food plot',
    Activity.supplementalFood,
  ),
  brushTreatment(
    GeometryKind.area,
    'Brush treatment',
    'Brush treatment',
    Activity.habitatControl,
  ),
  burnUnit(
    GeometryKind.area,
    'Burn unit',
    'Burn unit',
    Activity.habitatControl,
  ),
  pasture(GeometryKind.area, 'Pasture', 'Pasture', Activity.habitatControl),
  otherArea(GeometryKind.area, 'Other area', 'Area', null);

  const MapFeatureType(
    this.kind,
    this.label,
    this.defaultName,
    this.suggestedActivity,
  );

  /// Point, line or area.
  final GeometryKind kind;

  /// "Nest box or bird house".
  final String label;

  /// The start of a new feature's name: "Nest box" gives "Nest box 1".
  final String defaultName;

  /// The activity the form presets, or null for "No activity" (O10, Q100).
  final Activity? suggestedActivity;

  /// Every type by its stored name.
  static final _byName = values.asNameMap();

  /// The "other" type of [kind]: `otherPoint`, `otherLine` or `otherArea`.
  static MapFeatureType otherOf(GeometryKind kind) => switch (kind) {
    GeometryKind.point => otherPoint,
    GeometryKind.line => otherLine,
    GeometryKind.area => otherArea,
  };

  /// The type stored as [name] for a feature of [kind], or [kind]'s "other"
  /// type for a name this version doesn't know (D17). A known name of
  /// another kind also gives the "other" type, so a feature's type always
  /// matches its geometry. Never throws.
  ///
  /// [known] is the names this build reads, every type's by default; a
  /// test hands in fewer to read as an older build does (S04-8 AC2).
  static MapFeatureType fromName(
    String name,
    GeometryKind kind, {
    Map<String, MapFeatureType>? known,
  }) {
    final type = (known ?? _byName)[name];
    return type != null && type.kind == kind ? type : otherOf(kind);
  }
}

/// The type name to store when a feature stored as [storedName], which
/// this build reads as [readAs], is saved as [saved] (D16): the stored name
/// while the user keeps the type it reads as, so a newer build's type
/// ("trap" under v0.3.0) survives an edit of another field; else [saved]'s.
String typeNameToStore({
  required String storedName,
  required MapFeatureType readAs,
  required MapFeatureType saved,
}) => readAs == saved ? storedName : saved.name;

/// A feature as the map's rules see it: what the repository maps a row to
/// (S03-7). [geometry] is null when this version can't read the stored
/// shape, with [unreadableReason] saying why (D16); such a feature is listed
/// but not drawn.
final class MapFeatureInfo {
  /// [placements] defaults to one placement from the beginning holding
  /// [geometry] (S05-1 AC8), so code that builds a feature without its
  /// history doesn't change.
  const MapFeatureInfo({
    required this.id,
    required this.type,
    required this.name,
    required this.geometry,
    this.activity,
    this.practiceKey,
    this.notes,
    this.unreadableReason,
    this._placements,
    this.addedOn,
  });

  final String id;
  final MapFeatureType type;
  final String name;

  /// The shape on today's map, or where the feature last stood
  /// (`map_features.geometry`, D36), or null when it can't be read.
  final Geometry? geometry;

  final List<Placement>? _placements;

  /// Where the feature was over time (S05-1, D35): its live placements in
  /// date order, "from the beginning" first, as the repository hands them
  /// out. A row with no date and no shape isn't among them. When none were
  /// given, one placement from the beginning holding [geometry], with the
  /// feature's first placement's id ([firstPlacementId]).
  List<Placement> get placements =>
      _placements ??
      [
        Placement(
          id: firstPlacementId(id),
          geometry: geometry,
          unreadableReason: unreadableReason,
        ),
      ];

  /// One of the 7 activities, or null for "No activity" (O10).
  final Activity? activity;

  /// The linked practice, carried across plan versions (PLN-8, Q54).
  final String? practiceKey;

  final String? notes;

  /// Why [geometry] couldn't be read, or null.
  final String? unreadableReason;

  /// The local calendar date the feature was added (its `created_at` on
  /// this phone's calendar, D2), for the plain case: on that day a change
  /// of place is a fix with nothing asked (S05-13 AC4, S05-4 AC4). Null
  /// when not known (a feature built without its row).
  final DateTime? addedOn;

  /// The kind: the geometry's, or the type's when the shape can't be read.
  GeometryKind get kind => geometry?.kind ?? type.kind;

  @override
  String toString() => 'MapFeatureInfo($id, ${type.name}, "$name")';
}

/// Throws an [ArgumentError] when [type]'s kind doesn't match [geometry]'s,
/// e.g. a feeder with a polygon (S03-6 AC8).
void validateFeature({
  required MapFeatureType type,
  required Geometry geometry,
}) {
  if (type.kind != geometry.kind) {
    throw ArgumentError.value(
      type.name,
      'type',
      'A ${type.kind.label.toLowerCase()} type can\'t have a '
          '${geometry.kind.label.toLowerCase()} shape',
    );
  }
}

/// A new feature's name: the type's default name and one more than the
/// highest number already used with it, ignoring case ("Feeder 1" and
/// "feeder 3" give "Feeder 4"). Only names that are exactly the default name,
/// a space and a number count, so "Feeder 2b" and "Old feeder 7" don't
/// (S03-6 AC9).
String defaultFeatureName(
  MapFeatureType type,
  Iterable<String> existingNames,
) => nextNumberedName(type.defaultName, existingNames);

/// [start] and one more than the highest number already used with it, by
/// [defaultFeatureName]'s rule.
String nextNumberedName(String start, Iterable<String> existingNames) =>
    '$start ${highestNumberOf(start, existingNames) + 1}';

/// The highest number [existingNames] use after [start]; 0 for none.
int highestNumberOf(String start, Iterable<String> existingNames) {
  final prefix = '${start.toLowerCase()} ';
  final number = RegExp(r'^[0-9]+$');
  var highest = 0;
  for (final name in existingNames) {
    final lower = name.trim().toLowerCase();
    if (!lower.startsWith(prefix)) continue;
    final digits = lower.substring(prefix.length);
    if (!number.hasMatch(digits)) continue;
    final value = int.tryParse(digits);
    if (value != null && value > highest) highest = value;
  }
  return highest;
}

/// The longest feature name, in characters as the user sees them.
const maxFeatureNameLength = 100;

/// The longest feature notes, in characters as the user sees them.
const maxFeatureNotesLength = 2000;

/// Section 1's Type message.
const chooseTypeMessage = 'Choose a type';

/// Section 1's Name message for a blank name.
const enterNameMessage = 'Enter a name';

/// Section 1's Practice message when there is no activity (M2).
const practiceNeedsActivityMessage =
    'A practice needs an activity. Choose one, or no practice.';

/// The feature form's errors, one per field; null where the field is valid.
final class MapFeatureFieldErrors {
  const MapFeatureFieldErrors({
    this.type,
    this.name,
    this.practice,
    this.notes,
  });

  final String? type;
  final String? name;
  final String? practice;
  final String? notes;

  bool get isValid =>
      type == null && name == null && practice == null && notes == null;

  @override
  bool operator ==(Object other) =>
      other is MapFeatureFieldErrors &&
      other.type == type &&
      other.name == name &&
      other.practice == practice &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(type, name, practice, notes);

  @override
  String toString() =>
      'MapFeatureFieldErrors(type: $type, name: $name, '
      'practice: $practice, notes: $notes)';
}

/// The feature form's checks (S03-6 AC10, section 1): a type is required; a
/// name is required, up to [maxFeatureNameLength] characters; a practice
/// needs an activity; notes up to [maxFeatureNotesLength]. No activity is
/// valid (O10). A practice outside the activity's choices isn't an error
/// (O18): see [featurePracticeAdvice].
MapFeatureFieldErrors validateFeatureFields({
  required MapFeatureType? type,
  required String name,
  required Activity? activity,
  required String? practiceKey,
  String notes = '',
}) => MapFeatureFieldErrors(
  type: type == null ? chooseTypeMessage : null,
  name: name.trim().isEmpty
      ? enterNameMessage
      : maxLengthError(name, maxFeatureNameLength),
  practice: practiceKey != null && activity == null
      ? practiceNeedsActivityMessage
      : null,
  notes: maxLengthError(notes, maxFeatureNotesLength),
);

/// Advice when a feature's stored practice isn't among [choices], the
/// practices S03-9 AC5 lists for [activity] (O18, S03-6 AC10): a caution
/// Recommendation with no link, e.g. "Prescribed burning isn't in this
/// year's plan under Habitat control. The feature keeps it until you choose
/// another practice, or none." Null with no practice, no activity (the
/// field check's case), or a practice in [choices].
///
/// [description] is the practice's description from the latest version
/// that has it (S03-10 AC3); [activityLabel] defaults to [activity]'s label.
/// Never blocks, and the repository doesn't call it (D11).
Advice? featurePracticeAdvice({
  required String? practiceKey,
  required Activity? activity,
  required Iterable<String> choices,
  required String description,
  String? activityLabel,
}) {
  if (practiceKey == null || activity == null) return null;
  if (choices.contains(practiceKey)) return null;
  return Advice.recommendation(
    "$description isn't in this year's plan under "
    '${activityLabel ?? activity.label}. The feature keeps it until you '
    'choose another practice, or none.',
  );
}
