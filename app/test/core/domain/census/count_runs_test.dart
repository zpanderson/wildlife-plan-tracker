// S07-8: a property's spotlight counts (count_runs.dart): the last count a
// new count proposes from, each count's route, and a route chosen among the
// entry's features (D41, D61).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/census/count_runs.dart';
import 'package:wildlife_plan_tracker/core/domain/census/route_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';

LoggedRun _run(
  String entryId, {
  int second = 0,
  Set<String> featureIds = const {},
  String? observers,
}) => LoggedRun(
  entryId: entryId,
  date: DateTime.utc(2026, 8, 12),
  createdAt: DateTime.utc(2026, 8, 13, 4, 0, second),
  observers: observers,
  featureIds: featureIds,
);

const _kinds = {
  'north': GeometryKind.line,
  'creek': GeometryKind.line,
  'feeder': GeometryKind.point,
  'plot': GeometryKind.area,
};

void main() {
  group('S07-8 AC2: the last count', () {
    test('S07-8 AC2: the latest by when its survey was made, not by its '
        'date; ties by entry id; none without counts', () {
      expect(lastLoggedRun(const []), isNull);
      final runs = [
        _run('b', second: 1, observers: 'Ana'),
        _run('a', second: 3, observers: 'Ben'),
        _run('c', second: 2),
      ];
      expect(lastLoggedRun(runs)?.entryId, 'a');
      expect(lastLoggedRun([_run('a'), _run('b')])?.entryId, 'b');
      expect(lastLoggedRun([_run('b'), _run('a')])?.entryId, 'b');
    });
  });

  group('S07-8 AC3, AC6: a count\'s route', () {
    test('S07-8 AC6: each count\'s route from its features\' kinds (rule '
        '1): one line, none, or several; points, areas and unknown ids '
        'ignored', () {
      final routes = runsOnRoutes([
        _run('one', featureIds: {'north', 'feeder'}),
        _run('none', featureIds: {'feeder', 'plot', 'gone'}),
        _run('two', featureIds: {'north', 'creek'}),
      ], _kinds);
      expect(
        [for (final r in routes) r.route],
        [
          const OneRoute('north'),
          const NoRoute(),
          SeveralRoutes(['north', 'creek']),
        ],
      );
    });

    test('S07-8 AC3: choosing a route replaces the lines only: points, areas '
        'and ids of no known kind stay (D41)', () {
      expect(
        withRoute(
          {'north', 'creek', 'feeder', 'plot', 'gone'},
          'creek',
          _kinds,
        ),
        {'feeder', 'plot', 'gone', 'creek'},
      );
      expect(withRoute({'north', 'feeder'}, null, _kinds), {'feeder'});
      expect(withRoute(const {}, 'north', _kinds), {'north'});
    });
  });
}
