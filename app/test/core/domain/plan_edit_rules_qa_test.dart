// QA, Sprint 2 round 7: S02-12 AC7's planTimeline (D7, F4) probed for
// input order, ties on effective_from and what the rows say about
// themselves.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_edit_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';

TimelineVersion _v(String id, DateTime from, DateTime created) =>
    TimelineVersion(id: id, effectiveFrom: from, createdAt: created);

/// Every ordering of [items].
List<List<T>> _permutations<T>(List<T> items) {
  if (items.length <= 1) return [items];
  return [
    for (var i = 0; i < items.length; i++)
      for (final rest in _permutations([
        ...items.sublist(0, i),
        ...items.sublist(i + 1),
      ]))
        [items[i], ...rest],
  ];
}

void main() {
  group('QA S02-12 AC7: planTimeline', () {
    test('QA S02-12 AC7: all 120 orderings of five versions, two of them '
        'tied on the day, give the same timeline', () {
      final versions = [
        _v('a', DateTime.utc(2025), DateTime.utc(2025, 1, 1, 8)),
        _v('b', DateTime.utc(2025, 7, 1), DateTime.utc(2025, 6, 1, 8)),
        _v('c', DateTime.utc(2025, 7, 1), DateTime.utc(2025, 6, 1, 9)),
        _v('d', DateTime.utc(2026), DateTime.utc(2025, 12, 1)),
        _v('e', DateTime.utc(2027, 3, 1), DateTime.utc(2025, 12, 2)),
      ];
      final expected = planTimeline(versions);
      expect(
        expected.map((p) => (p.id, p.versionNumber, p.status, p.effectiveTo)),
        [
          ('a', 1, PlanVersionStatus.superseded, DateTime.utc(2025, 6, 30)),
          // b ties with c on 2025-07-01 and was made first, so it ends the
          // day before it began.
          ('b', 2, PlanVersionStatus.superseded, DateTime.utc(2025, 6, 30)),
          ('c', 3, PlanVersionStatus.superseded, DateTime.utc(2025, 12, 31)),
          ('d', 4, PlanVersionStatus.superseded, DateTime.utc(2027, 2, 28)),
          ('e', 5, PlanVersionStatus.active, null),
        ],
      );
      final orderings = _permutations(versions);
      expect(orderings, hasLength(120));
      for (final order in orderings) {
        expect(
          planTimeline(order),
          expected,
          reason: order.map((v) => v.id).join(),
        );
      }
    });

    test('QA S02-12 AC7: a tie is on the calendar day, not the time of day; '
        'created_at breaks it, then id', () {
      // a's effective_from is later in the day but a was made first.
      final timeline = planTimeline([
        _v('b', DateTime.utc(2026, 7, 1, 1), DateTime.utc(2026, 6, 2)),
        _v('a', DateTime.utc(2026, 7, 1, 23), DateTime.utc(2026, 6, 1)),
      ]);
      expect(timeline.map((p) => p.id), ['a', 'b']);

      // Same day and same created_at: id decides, whatever the input order.
      final created = DateTime.utc(2026, 6, 1);
      for (final ids in [
        ['m', 'k'],
        ['k', 'm'],
      ]) {
        expect(
          planTimeline([
            for (final id in ids) _v(id, DateTime.utc(2026, 7, 1), created),
          ]).map((p) => (p.id, p.versionNumber, p.status)),
          [
            ('k', 1, PlanVersionStatus.superseded),
            ('m', 2, PlanVersionStatus.active),
          ],
        );
      }
    });

    test('QA S02-12 AC7: the earlier of two versions tied on the day is '
        'never in effect, so versionInEffectOn never returns it', () {
      final places = planTimeline([
        _v('v1', DateTime.utc(2026), DateTime.utc(2026, 1, 1)),
        _v('x', DateTime.utc(2026, 7, 1), DateTime.utc(2026, 6, 1)),
        _v('y', DateTime.utc(2026, 7, 1), DateTime.utc(2026, 6, 2)),
      ]);
      final from = {
        'v1': DateTime.utc(2026),
        'x': DateTime.utc(2026, 7, 1),
        'y': DateTime.utc(2026, 7, 1),
      };
      final infos = [
        for (final p in places)
          PlanVersionInfo(
            id: p.id,
            versionNumber: p.versionNumber,
            status: p.status,
            effectiveFrom: from[p.id],
            effectiveTo: p.effectiveTo,
          ),
      ];
      expect(versionInEffectOn(infos, DateTime.utc(2026, 6, 30))!.id, 'v1');
      expect(versionInEffectOn(infos, DateTime.utc(2026, 7, 1))!.id, 'y');
      expect(versionInEffectOn(infos, DateTime.utc(2030, 1, 1))!.id, 'y');
      for (
        var day = DateTime.utc(2026);
        day.isBefore(DateTime.utc(2027));
        day = DateTime.utc(day.year, day.month, day.day + 1)
      ) {
        expect(versionInEffectOn(infos, day)!.id, isNot('x'), reason: '$day');
      }
    });

    test('QA S02-12 AC7: effective_to across the year end and Mar 1 of a '
        'leap year is a date-only UTC value', () {
      final timeline = planTimeline([
        _v('a', DateTime.utc(2027, 1, 1), DateTime.utc(2026, 1, 1)),
        _v('b', DateTime.utc(2028, 3, 1), DateTime.utc(2026, 1, 2)),
        _v('c', DateTime(2029, 1, 1), DateTime.utc(2026, 1, 3)),
      ]);
      expect(timeline[0].effectiveTo, DateTime.utc(2028, 2, 29));
      expect(timeline[1].effectiveTo, DateTime.utc(2028, 12, 31));
      for (final p in timeline.take(2)) {
        expect(p.effectiveTo!.isUtc, isTrue);
        expect(p.effectiveTo, dateOnly(p.effectiveTo!));
      }
      // A local effective_from is read by its own calendar fields.
      expect(timeline.last.id, 'c');
    });
  });
}
