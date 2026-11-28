/// The seven wildlife management activities, in their fixed order.
///
/// Persist by [name], never by index.
enum Activity {
  habitatControl('Habitat control'),
  erosionControl('Erosion control'),
  predatorControl('Predator control'),
  supplementalWater('Supplemental water'),
  supplementalFood('Supplemental food'),
  supplementalShelter('Supplemental shelter'),
  census('Census counts');

  const Activity(this.label);

  /// User-facing label, e.g. "Habitat control".
  final String label;

  /// The activity whose [name] is [name].
  ///
  /// Throws a [FormatException] for an unknown name.
  static Activity fromName(String name) {
    final activity = values.asNameMap()[name];
    if (activity == null) {
      throw FormatException('Unknown activity "$name"', name);
    }
    return activity;
  }
}
