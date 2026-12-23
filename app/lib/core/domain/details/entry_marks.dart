/// What `entry_details` says about the entry itself, not about the job
/// (S12-2; D90; docs/design/map-work.md 4.2): the reserved set `entry`. No
/// question can have it, and no screen, report or export lists it under
/// "Details". Its names are stored and never change (D6).
library;

/// The set name no questions file can use.
const entryMarkSet = 'entry';

/// Whether [detailKey] is a mark and not an answer: every `entry.` key,
/// this build's or a newer one's.
bool isEntryMark(String detailKey) => detailKey.startsWith('$entryMarkSet.');

/// Where the entry's amount comes from. Only [amountFromPlaces] is written;
/// no row, or null, is a number the person typed.
const amountFromKey = '$entryMarkSet.amount_from';

/// The amount is what the map measured of the entry's places when it was
/// saved.
const amountFromPlaces = 'places';
