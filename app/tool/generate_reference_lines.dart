// Writes assets/map/reference_lines.json from the Census Bureau cut-out,
// docs/design/data/texas-counties-census-500k.json (S04-17 AC1; overview
// design 10.5): the outline of Texas and the county lines, each border
// once, with each county's name, code, label point and label radius.
//
// It reshapes and copies. It doesn't simplify, round or work out label
// points: the cut-out already carries them. `maxZoom`, `retrieved` and
// `license` are the cut-out's (D39); `source.name` is About's row text and
// `source.url` the Bureau's directory for the 2023 files (overview design
// 10.9), set here, in the asset's one place.
//
// Run it from app/ after changing the cut-out, and commit both files:
//
//   dart run tool/generate_reference_lines.dart
//
// A unit test fails when the committed asset isn't what this writes.
import 'dart:convert';
import 'dart:io';

import 'package:wildlife_plan_tracker/core/map/reference_lines.dart';

/// The cut-out, relative to app/.
const referenceLinesCutOut =
    '../docs/design/data/texas-counties-census-500k.json';

/// The asset, relative to app/.
const referenceLinesTarget = 'assets/map/reference_lines.json';

/// About's row for the file (S04-17 AC9; "Texts and labels").
const referenceSourceName =
    'State outline and county lines: U.S. Census Bureau, 2023 cartographic '
    'boundary files';

/// The Bureau's directory for the 2023 cartographic boundary files
/// (overview design 10.9).
const referenceSourceUrl = 'https://www2.census.gov/geo/tiger/GENZ2023/shp/';

void main() {
  final source = File.fromUri(
    Platform.script.resolve('../$referenceLinesCutOut'),
  );
  final target = File.fromUri(
    Platform.script.resolve('../$referenceLinesTarget'),
  );
  final json = generateReferenceLines(source.readAsStringSync());
  // What the app reads must pass its own parser.
  final parsed = parseReferenceLines(json);
  target.writeAsStringSync(json);
  stdout.writeln(
    'Wrote ${target.path}: ${parsed.counties.length} counties, '
    '${parsed.lines.length} lines, ${utf8.encode(json).length} bytes',
  );
}

/// The asset's JSON for the cut-out [cutOut]: one county or line to a row,
/// with no other spaces.
String generateReferenceLines(String cutOut) {
  final data = jsonDecode(cutOut) as Map<String, Object?>;
  final counties = data['counties']! as List<Object?>;
  final lines = data['lines']! as List<Object?>;
  final out = StringBuffer()
    ..write('{"format":1,"version":1,\n')
    ..write('"source":')
    ..write(
      jsonEncode({
        'name': referenceSourceName,
        'url': referenceSourceUrl,
        'retrieved': data['retrieved']! as String,
        'license': data['license']! as String,
      }),
    )
    ..write(',\n')
    ..write('"maxZoom":${jsonEncode(data['maxZoom']! as num)},\n')
    ..write('"counties":[\n');
  for (var i = 0; i < counties.length; i++) {
    final county = counties[i]! as Map<String, Object?>;
    out.write(
      jsonEncode({
        'fips': county['fips'],
        'name': county['name'],
        'labelPoint': county['labelPoint'],
        'labelRadiusM': county['labelRadiusM'],
      }),
    );
    out.write(i == counties.length - 1 ? '\n' : ',\n');
  }
  out.write('],\n"lines":[\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i]! as Map<String, Object?>;
    out.write(
      jsonEncode({'counties': line['counties'], 'points': line['points']}),
    );
    out.write(i == lines.length - 1 ? '\n' : ',\n');
  }
  out.write(']}\n');
  return out.toString();
}
