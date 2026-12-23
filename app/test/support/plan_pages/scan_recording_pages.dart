// The pages the emulator records for the scan reader (S14-8), the most
// needed first: the test stops at its time limit and says what it left out.
import 'scan_recording.dart';

/// Answers that mostly fit their lines, on the form's own ten pages.
const _plain = (seed: 801, filled: 0.35, wrapping: 0.2, long: false);

/// Long ones, which push the form down and onto more pages.
const _pushed = (seed: 802, filled: 0.35, wrapping: 0.4, long: true);

final scanRecordingPages = [
  // Flat: every page of the form.
  for (var number = 1; number <= 10; number++) ScanPage(_plain, number),
  // Tilted, both ways and by different amounts.
  ScanPage(_plain, 1, tilt: 2),
  ScanPage(_plain, 3, tilt: -2),
  ScanPage(_plain, 6, tilt: 4),
  ScanPage(_plain, 8, tilt: -4),
  ScanPage(_pushed, 2, tilt: 1),
  ScanPage(_pushed, 4, tilt: -3),
  ScanPage(_pushed, 7, tilt: 3),
  ScanPage(_pushed, 9, tilt: 6),
  // Blurred, from a little soft to past reading.
  ScanPage(_plain, 1, blur: 2),
  ScanPage(_plain, 1, blur: 1.2),
  ScanPage(_plain, 1, blur: 0.8),
  ScanPage(_plain, 3, blur: 1),
  ScanPage(_plain, 6, blur: 0.5),
  // In a shadow.
  ScanPage(_plain, 2, shade: 0.3),
  ScanPage(_plain, 5, shade: 0.5),
  ScanPage(_pushed, 8, shade: 0.4),
  // As a phone's photo has them, all three at once.
  ScanPage(_plain, 4, tilt: 2, shade: 0.3, blur: 0.3),
  ScanPage(_plain, 7, tilt: -3, shade: 0.4, blur: 0.3),
  ScanPage(_pushed, 1, tilt: 1.5, shade: 0.3, blur: 0.4),
  // Flat, pushed down.
  ScanPage(_pushed, 1),
  ScanPage(_pushed, 3),
  ScanPage(_pushed, 5),
  ScanPage(_pushed, 6),
  ScanPage(_pushed, 10),
  // Small, as from far away.
  ScanPage(_plain, 1, dpi: 130),
  ScanPage(_plain, 6, dpi: 100),
  ScanPage(_pushed, 6, blur: 1.6),
];
