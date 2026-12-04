/// The saved imagery's labels (section 1, "Saved imagery"; S03-8 AC13).
library;

import 'package:intl/intl.dart';

import '../plan_document.dart' show formatFileSize;

final _gigabytesFormat = NumberFormat('#,##0.0', 'en_US');

/// A size as in S01-8: "<0.1 MB", "38.2 MB", and from 1,000 MB, gigabytes
/// with one decimal, "1.2 GB" (MB is 1,000,000 bytes).
String formatStorageSize(int bytes) {
  // From 999.95 MB, one decimal would read "1,000.0 MB".
  if (bytes >= 999950000) {
    return '${_gigabytesFormat.format(bytes / 1000000000)} GB';
  }
  return formatFileSize(bytes);
}

/// "Saved imagery: 38.2 MB".
String savedImageryLabel(int bytes) =>
    'Saved imagery: ${formatStorageSize(bytes)}';

/// The section's title on Property details.
const savedImageryTitle = 'Saved imagery';

/// The line under the size: the store is shared by every property.
const savedImageryScope = 'Imagery for all properties on this phone.';

const clearSavedImageryButton = 'Clear saved imagery';
const clearSavedImageryTitle = 'Clear saved imagery?';
const clearSavedImageryMessage =
    "Map imagery will load again when you're online. Your map features "
    "aren't affected.";

final _countFormat = NumberFormat('#,##0', 'en_US');

/// Saving a property's imagery for use with no signal (S03-28 AC4).
const saveImageryButton = 'Save imagery for offline use';
const saveImageryNeedsBoundary =
    'Draw the property boundary on the map to save its imagery.';
const saveImageryOfflineMessage = "You're offline. Connect to save imagery.";
const saveImageryTitle = "Save this property's imagery?";

/// "About 1,700 map tiles. Saving uses your connection, so Wi-Fi is best."
String saveImageryMessage(int tiles) =>
    'About ${_countFormat.format(tiles)} map '
    '${tiles == 1 ? 'tile' : 'tiles'}. Saving uses your connection, so '
    'Wi-Fi is best.';

/// Added to [saveImageryMessage] when the plan dropped its deepest levels.
const saveImageryDroppedLevels =
    "This property is large, so the most detailed imagery won't be saved.";

/// Shown when even the shallowest level is over the limit, so the plan is
/// empty. No property's boundary is that large (thousands of kilometers
/// across), but the rule allows it.
const saveImageryTooLarge = 'This property is too large to save its imagery.';

/// "Saving imagery: 420 of 1,700".
String savingImageryLabel(int done, int total) =>
    'Saving imagery: ${_countFormat.format(done)} of '
    '${_countFormat.format(total)}';
const stopSavingImageryButton = 'Stop';
const imagerySavedMessage = 'Imagery saved for offline use';

/// "Imagery saved, except 12 tiles that couldn't be loaded. Try again
/// later."
String imagerySavedExceptMessage(int failed) =>
    'Imagery saved, except ${_countFormat.format(failed)} '
    "${failed == 1 ? 'tile' : 'tiles'} that couldn't be loaded. Try again "
    'later.';

/// The section while "Stop" waits for the open requests to end (S04-24
/// AC3).
const stoppingImageryLabel = 'Stopping…';

/// The section after a save stopped because a tile couldn't be written
/// (S04-24 AC1).
const imageryStoppedStorageMessage =
    "Saving stopped: imagery couldn't be stored on this phone. Free some "
    'space and try again.';

/// The section after a save stopped because requests kept failing (S04-24
/// AC2).
const imageryStoppedConnectionMessage =
    'Saving stopped: the connection was lost. Try again later.';
