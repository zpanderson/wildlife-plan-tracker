// S17-7: the season on a nest box round's Entry screen (NestBoxSeasonView;
// D81; nest box design 5.7), from plain checks. Every box is invented.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_theme.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/catalog/species.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species_list.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/features/log/census/nest_box_season_view.dart';

import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;

const _bluebird = 'eastern_bluebird';
const _ranch = 'ranch';

final _species = PropertySpeciesList.of(
  parseSpeciesCatalog(File('assets/catalog/species.json').readAsStringSync()),
  const [],
);

BoxCheck _check(
  DateTime date,
  String box,
  String status, {
  String? species,
  int? eggs,
  int? young,
}) => BoxCheck(
  id: '$box-$date',
  entryId: '$date',
  featureId: box,
  date: date,
  createdAt: date,
  finding: BoxFinding(
    status: status,
    speciesKey: species,
    eggs: eggs,
    young: young,
  ),
);

final _thisYear = [
  _check(
    DateTime.utc(2026, 3, 14),
    'Box 1',
    BoxStatuses.eggs,
    species: _bluebird,
    eggs: 4,
  ),
  _check(
    DateTime.utc(2026, 4, 2),
    'Box 1',
    BoxStatuses.young,
    species: _bluebird,
    eggs: 1,
    young: 3,
  ),
  _check(
    DateTime.utc(2026, 4, 20),
    'Box 1',
    BoxStatuses.fledged,
    species: _bluebird,
  ),
  _check(
    DateTime.utc(2026, 3, 14),
    'Box 2',
    BoxStatuses.nest,
    species: 'house_sparrow',
  ),
  _check(DateTime.utc(2026, 4, 2), 'Box 2', BoxStatuses.nest),
];

final _lastYear = _check(DateTime.utc(2025, 5, 1), 'Box 1', BoxStatuses.empty);

Future<void> _pump(WidgetTester tester, List<BoxCheck> checks) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        boxChecksProvider(_ranch).overrideWith((ref) => Stream.value(checks)),
        livePlacesProvider(_ranch).overrideWith(
          (ref) => Stream.value([
            for (final name in ['Box 1', 'Box 2', 'Box 3'])
              MapFeatureInfo(
                id: name,
                type: MapFeatureType.nestBox,
                name: name,
                geometry: PointGeometry(GeoPoint(30, -98)),
              ),
          ]),
        ),
        targetSpeciesProvider(_ranch).overrideWith(
          (ref) => Stream.value({'Box 1': _bluebird, 'Box 2': _bluebird}),
        ),
        propertySpeciesListProvider(_ranch)
            .overrideWithValue(AsyncData(_species)),
      ],
      child: MaterialApp(
        theme: lightTheme,
        darkTheme: darkTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: NestBoxSeasonView(
              propertyId: _ranch,
              date: DateTime.utc(2026, 4, 2),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String? _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data;

void main() {
  testWidgets("S17-7: the year's figures, last year's beside them, and a line "
      'for each species; eggs seen again are counted once', (tester) async {
    await _pump(tester, [..._thisYear, _lastYear]);
    expect(find.text('2026 season'), findsOneWidget);
    String? row(String label) => _text(tester, 'nest-box-$label');
    String? before(String label) => _text(tester, 'nest-box-before-$label');
    expect((row('Boxes'), before('Boxes')), ('3', '3'));
    expect((row('Boxes checked'), before('Boxes checked')), ('2', '1'));
    expect((row('Checks'), before('Checks')), ('5', '1'));
    expect((row('Boxes used'), before('Boxes used')), ('2', '0'));
    expect(row('Boxes used by the species they are for'), '1 of 2');
    expect(row('Boxes with house sparrows or starlings'), '1');
    expect(
      _text(tester, 'nest-box-species-$_bluebird'),
      '1 box · 1 nest · 4 eggs · 3 young · about 3 fledged',
    );
    expect(_text(tester, 'nest-box-species-house_sparrow'), '1 box · 1 nest');
  });

  testWidgets('S17-7: no column for a year with no check', (tester) async {
    await _pump(tester, _thisYear);
    expect(find.text('2025'), findsNothing);
    expect(find.text('2026'), findsOneWidget);
  });

  testWidgets('S17-7: nothing shows with no check in the year', (tester) async {
    await _pump(tester, [_lastYear]);
    expect(find.byKey(const ValueKey('nest-box-season')), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S17-7: fits 320 dp at 200% text, ${brightness.name}', (
      tester,
    ) async {
      await useNarrowLargeText(tester, brightness);
      await _pump(tester, [..._thisYear, _lastYear]);
      expect(tester.takeException(), isNull);
      expectNoClippedText(tester, find.byType(NestBoxSeasonView));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
