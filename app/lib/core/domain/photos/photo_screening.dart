/// Which picked photos are added, and the one message for those that
/// aren't (S03-14 AC9, Q61).
library;

import 'photo_type.dart';

/// The most photos on one entry or one map feature (Q61).
const maxPhotosPerTarget = 20;

/// The largest photo accepted, in bytes: 50 MB, MB being 1,000,000 bytes
/// (Q61, IMP-1's per-file limit).
const maxPhotoBytes = 50 * 1000 * 1000;

/// Section 1's "Photo types".
const photoTypesLabel = 'JPEG, PNG or HEIC';

/// What photos are being added to.
enum PhotoTarget {
  entry('this entry', 'An entry'),
  feature('this map feature', 'A map feature');

  const PhotoTarget(this.thisLabel, this.aLabel);

  /// "this entry", "this map feature".
  final String thisLabel;

  /// "An entry", "A map feature".
  final String aLabel;
}

/// A picked file, before it is added: its name as the picker gave it, its
/// size, its type from its content (S03-14 AC1; null when it isn't a
/// photo) and its SHA-256.
abstract interface class PhotoCandidate {
  String get name;
  int get sizeBytes;
  PhotoType? get type;
  String get contentHash;
}

/// A photo already on the target: its hash, and whether it is deleted.
/// Deleted photos are neither repeats nor counted toward the limit.
typedef ExistingPhoto = ({String contentHash, bool isDeleted});

/// Why a candidate wasn't added.
enum PhotoSkipReason { notAPhoto, tooLarge, repeat, overLimit }

/// The result of [screenPhotos]: the accepted candidates in their order,
/// the skipped ones with why, and the one message for them (null when none
/// was skipped).
final class PhotoScreening<T extends PhotoCandidate> {
  const PhotoScreening({
    required this.accepted,
    required this.skipped,
    required this.message,
  });

  final List<T> accepted;
  final List<(T, PhotoSkipReason)> skipped;
  final String? message;
}

/// Screens [candidates] for [target], which already has [existing] photos
/// and takes at most [limit] (S03-14 AC9).
///
/// [reserved] photos are on their way to the target, still being prepared
/// from an earlier pick: they count toward [limit] like the live ones
/// (D03-172), though they have no hash to screen repeats against yet.
///
/// A candidate is skipped when it isn't a JPEG, PNG or HEIC photo, when it
/// is over [maxPhotoBytes], or when its hash is a live photo's on the
/// target or an accepted candidate's. The rest are accepted in order while
/// there is room, and the others are over the limit. Only accepted photos
/// count as repeats, so a copy of a photo left out by the limit is over the
/// limit too, never "already on this entry" (S04-26 AC3).
PhotoScreening<T> screenPhotos<T extends PhotoCandidate>(
  List<T> candidates, {
  required Iterable<ExistingPhoto> existing,
  int limit = maxPhotosPerTarget,
  int reserved = 0,
  required PhotoTarget target,
}) {
  final live = [
    for (final photo in existing)
      if (!photo.isDeleted) photo.contentHash,
  ];
  final hashes = {...live};
  final room = limit - live.length - (reserved < 0 ? 0 : reserved);
  final accepted = <T>[];
  final skipped = <(T, PhotoSkipReason)>[];
  final overLimit = <T>[];
  for (final candidate in candidates) {
    final reason = candidate.type == null
        ? PhotoSkipReason.notAPhoto
        : candidate.sizeBytes > maxPhotoBytes
        ? PhotoSkipReason.tooLarge
        : hashes.contains(candidate.contentHash)
        ? PhotoSkipReason.repeat
        : null;
    if (reason != null) {
      skipped.add((candidate, reason));
    } else if (accepted.length >= room) {
      overLimit.add(candidate);
    } else {
      hashes.add(candidate.contentHash);
      accepted.add(candidate);
    }
  }
  // The checks' skips in order, then those over the limit, as before.
  final checks = [
    for (final (candidate, reason) in skipped) (candidate.name, reason),
  ];
  for (final candidate in overLimit) {
    skipped.add((candidate, PhotoSkipReason.overLimit));
  }
  return PhotoScreening(
    accepted: accepted,
    skipped: skipped,
    message: _message(
      checks,
      overLimit: overLimit.length,
      limit: limit,
      target: target,
    ),
  );
}

String? _message(
  List<(String, PhotoSkipReason)> checks, {
  required int overLimit,
  required int limit,
  required PhotoTarget target,
}) {
  final parts = [
    ?_checksMessage(checks, target),
    if (overLimit > 0) overLimitMessage(target, overLimit, limit: limit),
  ];
  return parts.isEmpty ? null : parts.join(' ');
}

/// S03-14 AC9's message for [count] photos left out because [target] is
/// full: "A map feature can have up to 20 photos, so 2 weren't added."
String overLimitMessage(
  PhotoTarget target,
  int count, {
  int limit = maxPhotosPerTarget,
}) =>
    '${target.aLabel} can have up to $limit photos, so $count '
    '${count == 1 ? "wasn't" : "weren't"} added.';

String? _checksMessage(
  List<(String, PhotoSkipReason)> checks,
  PhotoTarget target,
) {
  if (checks.isEmpty) return null;
  if (checks.length == 1) {
    final (name, reason) = checks.single;
    return switch (reason) {
      PhotoSkipReason.notAPhoto =>
        "$name wasn't added. Choose $photoTypesLabel photos.",
      PhotoSkipReason.tooLarge =>
        "$name wasn't added because it's larger than 50 MB.",
      _ => "$name is already on ${target.thisLabel}, so it wasn't added again.",
    };
  }
  final count = checks.length;
  final reasons = {for (final (_, reason) in checks) reason};
  if (reasons.length > 1) {
    return "$count photos weren't added. Check that each is a JPEG, PNG or "
        "HEIC photo of up to 50 MB that isn't already on ${target.thisLabel}.";
  }
  return switch (reasons.single) {
    PhotoSkipReason.notAPhoto =>
      "$count photos weren't added. Choose $photoTypesLabel photos.",
    PhotoSkipReason.tooLarge =>
      "$count photos weren't added because they're larger than 50 MB.",
    _ =>
      '$count photos are already on ${target.thisLabel}, so they '
          "weren't added again.",
  };
}
