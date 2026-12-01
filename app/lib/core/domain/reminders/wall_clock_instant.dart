/// Turning a reminder's wall-clock time into the instant it fires (S03-5
/// AC7), with the rule for the hours daylight saving skips or repeats
/// (observation 89).
///
/// Pure: the phone's time zone comes in as [UtcOffsetAt], so the rule is
/// tested in any host zone. The notification scheduler passes the phone's
/// own offsets, which gives the same as building the local
/// `DateTime(y, m, d, h, min)` and taking `.toUtc()`, with the two DST
/// cases settled here rather than left to the platform.
library;

/// The time zone's offset from UTC at the instant [utc].
typedef UtcOffsetAt = Duration Function(DateTime utc);

/// The UTC instant at which a phone whose zone has [offsetAt] reads the
/// wall-clock time [wallClock] (its fields, as in `planned_notification.dart`).
///
/// - A time that happens once gives that instant: 08:00 on 2027-03-15 in
///   Central time is 13:00Z.
/// - A time the clocks skip moves forward by the length of the gap: 2:30 AM
///   on 2027-03-14 in Central time fires at 3:30 AM CDT (08:30Z), the
///   offset in force before the change.
/// - A time that comes twice fires once, at its first occurrence: 1:30 AM
///   on 2027-11-07 in Central time fires at 1:30 AM CDT (06:30Z).
DateTime instantOfWallClock(DateTime wallClock, UtcOffsetAt offsetAt) {
  final asUtc = DateTime.utc(
    wallClock.year,
    wallClock.month,
    wallClock.day,
    wallClock.hour,
    wallClock.minute,
  );
  // The offsets in force around that time: a day either side covers any
  // zone's change (offsets are under 15 hours, and zones change at most
  // once in a day).
  final before = offsetAt(asUtc.subtract(const Duration(days: 1)));
  final after = offsetAt(asUtc.add(const Duration(days: 1)));
  final offsets = {before, offsetAt(asUtc), after};
  DateTime? first;
  for (final offset in offsets) {
    final instant = asUtc.subtract(offset);
    // The instant reads as the wall-clock time only when the zone's offset
    // at that instant is the one assumed.
    if (offsetAt(instant) != offset) continue;
    if (first == null || instant.isBefore(first)) first = instant;
  }
  // In the gap no offset fits: the offset before the change carries the
  // time past the gap.
  return first ?? asUtc.subtract(before);
}
