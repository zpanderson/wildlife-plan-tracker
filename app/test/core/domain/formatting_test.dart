import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';

void main() {
  test('formatNumber uses the shared number format', () {
    expect(formatNumber(40), '40');
    expect(formatNumber(12.75), '12.75');
    expect(formatNumber(1250), '1,250');
    expect(formatNumber(1250.5), '1,250.5');
    expect(formatNumber(0), '0');
  });

  test('entryCountLabel gives "No entries", "1 entry" and "<n> entries"', () {
    expect(entryCountLabel(0), 'No entries');
    expect(entryCountLabel(1), '1 entry');
    expect(entryCountLabel(2), '2 entries');
    expect(entryCountLabel(12), '12 entries');
  });

  test('formatPlanYears gives "2026 onward", "2024–2028" and "2026"', () {
    expect(formatPlanYears(2026, null), '2026 onward');
    expect(formatPlanYears(2024, 2028), '2024–2028');
    expect(formatPlanYears(2026, 2026), '2026');
    expect(formatPlanYears(2024, 2028).contains('–'), isTrue);
  });
}
