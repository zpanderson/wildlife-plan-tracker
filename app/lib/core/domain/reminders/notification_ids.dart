/// Notification ids (S03-5 AC2): Android names a scheduled notification by
/// a 32-bit int, so each planned notification's key gets a stable one.
library;

import 'dart:convert' show utf8;

/// FNV-1a's 32-bit offset basis and prime.
const _fnvOffsetBasis = 0x811c9dc5;
const _fnvPrime = 0x01000193;

/// The largest id: ids are masked to 31 bits, so they are never negative.
const maxNotificationId = 0x7fffffff;

/// The notification id of [key]: the 32-bit FNV-1a hash of its UTF-8
/// bytes, masked to 31 bits (0 to 2,147,483,647).
///
/// The same key gives the same id in every release and on every phone, so
/// a chore's notification (`<choreId>|<date>`) keeps its id, and a change
/// to the hash would orphan every notification already scheduled. Never
/// change it.
int notificationId(String key) {
  var hash = _fnvOffsetBasis;
  for (final byte in utf8.encode(key)) {
    hash ^= byte;
    // Kept to 32 bits after each step (multiplication modulo 2^32); the
    // product stays well inside a 64-bit int.
    hash = (hash * _fnvPrime) & 0xffffffff;
  }
  return hash & maxNotificationId;
}
