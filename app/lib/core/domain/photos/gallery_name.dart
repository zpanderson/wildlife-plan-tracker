/// The gallery copy's album and file name (S03-15 AC15; Q69, Q73).
library;

/// The album, and the folder `Pictures/Wildlife Plan Tracker`, that camera
/// photos are copied to.
const galleryAlbum = 'Wildlife Plan Tracker';

String _two(int value) => value.toString().padLeft(2, '0');

/// The gallery file name for a photo taken at [localTakenAt] (a local time)
/// with [extension]: `WPT_20260314_154207.jpg`, then `WPT_20260314_154207_2.jpg`,
/// `_3` … when the name is in [taken].
String galleryFileName(
  DateTime localTakenAt,
  String extension, {
  Set<String> taken = const {},
}) {
  final t = localTakenAt;
  final base =
      'WPT_${t.year.toString().padLeft(4, '0')}${_two(t.month)}${_two(t.day)}'
      '_${_two(t.hour)}${_two(t.minute)}${_two(t.second)}';
  var name = '$base.$extension';
  for (var n = 2; taken.contains(name); n++) {
    name = '${base}_$n.$extension';
  }
  return name;
}
