// The pages the emulator reads as scans (S14-8), the most needed first: the
// test stops at its time limit and says what it left out.
//
// Their answers are ones the scan reader's numbers were neither set on nor
// checked on. Those, seeds 801 to 804, are recorded in
// `test/core/domain/plan_reading/fixtures/` (scan_fixtures.dart). Seeds 805
// and 806 passed the bar here first (2026-12-24); 807 and 808 are for the
// turned pages.
import 'scan_recording.dart';

/// Answers that mostly fit their lines, on the form's own ten pages.
const _plain = (seed: 805, filled: 0.4, wrapping: 0.2, long: false);

/// Long ones, which push the form down and onto more pages.
const _pushed = (seed: 806, filled: 0.3, wrapping: 0.4, long: true);

/// The same two, for the turned pages.
const _turned = (seed: 807, filled: 0.4, wrapping: 0.2, long: false);
const _turnedPushed = (seed: 808, filled: 0.3, wrapping: 0.4, long: true);

final scanRecordingPages = [
  // Flat: every page of the form.
  for (var number = 1; number <= 10; number++) ScanPage(_plain, number),
  // Turned, as a phone held flat over the page or a scanner can save it: on
  // its side both ways, upside down, and nearly so.
  ScanPage(_turned, 6, tilt: 90),
  ScanPage(_turned, 3, tilt: 180),
  ScanPage(_turnedPushed, 4, tilt: 270),
  ScanPage(_turnedPushed, 6, tilt: 176),
  // Tilted, both ways and by different amounts.
  ScanPage(_plain, 4, tilt: 3.5),
  ScanPage(_plain, 5, tilt: -5),
  ScanPage(_plain, 7, tilt: 2.5),
  ScanPage(_pushed, 1, tilt: 2),
  ScanPage(_pushed, 3, tilt: -4.5),
  ScanPage(_pushed, 6, tilt: 5),
  // Blurred past reading.
  ScanPage(_plain, 5, blur: 1),
  ScanPage(_pushed, 2, blur: 1.4),
  // As a phone's photo has them: tilted, in a shadow and a little soft.
  ScanPage(_plain, 3, tilt: -2, shade: 0.4, blur: 0.4),
  ScanPage(_plain, 6, tilt: 3, shade: 0.3, blur: 0.3),
  ScanPage(_pushed, 5, tilt: -2.5, shade: 0.35, blur: 0.4),
  // Flat, pushed down.
  ScanPage(_pushed, 2),
  ScanPage(_pushed, 4),
  ScanPage(_pushed, 7),
  // Small, as from far away.
  ScanPage(_plain, 9, dpi: 130),
  ScanPage(_pushed, 8, dpi: 110),
];
