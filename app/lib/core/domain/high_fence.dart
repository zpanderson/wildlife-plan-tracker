/// Whether a property has a high fence, as TPWD's wildlife management plan
/// form asks (PWD-885 Part II; O16, S03-7 AC18). Stored by [name], a wire
/// name that never changes (D6). The list can't grow, so the column keeps
/// its CHECK (D17).
enum HighFence {
  yes('Yes'),
  no('No'),
  partial('Partial');

  const HighFence(this.label);

  /// "Yes", "No" or "Partial".
  final String label;
}
