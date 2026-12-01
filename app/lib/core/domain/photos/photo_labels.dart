/// Photo labels and the caption rule (S03-14 AC12; PHO-4, PHO-10, Q61).
library;

import '../formatting.dart';
import '../text_input.dart';

/// How a photo was added (PHO-10): `photos.origin`. Set once.
enum PhotoOrigin {
  /// Taken with the app's camera.
  camera('Taken in app'),

  /// Picked from the phone's gallery.
  gallery('Imported from gallery');

  const PhotoOrigin(this.label);

  /// Section 1's "Photo origin".
  final String label;

  /// The origin stored as [name], or null for one this version doesn't
  /// know.
  static PhotoOrigin? fromName(String name) {
    for (final origin in values) {
      if (origin.name == name) return origin;
    }
    return null;
  }
}

/// "1 photo", "3 photos".
String photoCountLabel(int count) =>
    '${formatNumber(count)} ${count == 1 ? 'photo' : 'photos'}';

/// Section 1's "Date taken (S03-14)" without a date.
const dateTakenUnknownLabel = 'Date taken unknown';

/// "Taken Mar 14, 2026 at 3:42 PM" for [localTakenAt], a local time
/// (`toLocal()`), or "Date taken unknown" without one.
String takenLabel(DateTime? localTakenAt) => localTakenAt == null
    ? dateTakenUnknownLabel
    : 'Taken ${formatDateTime(localTakenAt)}';

/// PHO-10's label for [origin]: "Taken in app" or "Imported from gallery".
String photoOriginLabel(PhotoOrigin origin) => origin.label;

/// The longest caption, in characters as the user sees them (Q61).
const maxCaptionLength = 200;

/// "Use 200 characters or fewer" when trimmed [caption] is too long,
/// else null. A blank caption is valid.
String? validateCaption(String caption) =>
    maxLengthError(caption, maxCaptionLength);

/// [caption] as saved: trimmed, and none when only spaces are left.
String? cleanCaption(String? caption) =>
    caption == null ? null : trimToNull(caption);
