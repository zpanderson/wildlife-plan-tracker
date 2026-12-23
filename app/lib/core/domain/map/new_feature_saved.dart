/// What the feature form gives back once a new feature is saved.
library;

import 'map_feature.dart';

/// What the form returns once a new feature is saved: the feature as
/// stored, so the map can say whether its filters hide it (S03-13 AC5) and
/// a "Log work" list can tick it (S12-3). An edit returns the saved name.
final class NewFeatureSaved {
  const NewFeatureSaved(this.feature, {this.year});

  final MapFeatureInfo feature;

  /// The past year whose map it was added to (S05-11 AC5); null for
  /// today's "Add".
  final int? year;

  String get name => feature.name;
}
