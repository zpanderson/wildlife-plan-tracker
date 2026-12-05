import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the developer's checks are shown: the address lookup check's
/// icon in About's app bar and the checks' routes, such as the address
/// lookup check (S04-1 AC9, Q171).
///
/// It is [kDebugMode], a constant, so a release build never shows a check
/// and its routes don't exist there. Tests override it to see what a
/// release build shows.
final debugChecksProvider = Provider<bool>((ref) => kDebugMode);
