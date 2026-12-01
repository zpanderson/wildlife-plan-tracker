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
