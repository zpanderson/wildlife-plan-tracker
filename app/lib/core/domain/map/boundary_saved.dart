/// What drawing the boundary outside the Map tab gives back.
library;

/// The boundary was drawn and saved (S15-1; D106). It measures [acres],
/// which are written nowhere: total acres is the caller's to offer (F6).
/// Null when it can't be measured.
final class BoundarySaved {
  const BoundarySaved(this.acres);

  final double? acres;
}
