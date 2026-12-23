// QA round 8, S04-37 (v0.4.0 observation 14): an accuracy too large to
// show is shown as none.
//
// 1. The edges at every text that shows an accuracy in feet: exactly
//    100,000 m, the next double above and below it, -0.0, subnormal
//    values, and what isn't a number.
// 2. A second scan of lib/ beside the developer's, which names a caller by
//    its class or extension and its outermost member (so a member named
//    like a listed function, in the same file, is a new caller), and also
//    keeps every " ft" text, every feet-per-meter factor and every use of
//    lengthLabel where it is today. Probe snippets show what each check
//    catches; nothing is written to lib/.
import 'dart:io';
import 'dart:typed_data';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_form.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_location.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_metadata.dart';

/// The double next to [x], up ([step] 1) or down ([step] -1), for x > 0.
double nextDouble(double x, int step) {
  final bits = ByteData(8)..setFloat64(0, x);
  bits.setInt64(0, bits.getInt64(0) + step);
  return bits.getFloat64(0);
}

final at = GeoPoint(30.75, -98.67);

/// Every text that shows an accuracy in feet, given [meters], as the
/// whole text (null: no text).
final texts = <String, String? Function(double meters)>{
  'accuracyLabel': accuracyLabel,
  'roughPositionWarning': roughPositionWarning,
  'drawingRoughPositionWarning': drawingRoughPositionWarning,
  'moveRoughPositionWarning': moveRoughPositionWarning,
  'loggedSiteLine (on site)': (meters) => loggedSiteLine(
    LoggedSiteStatus.onSite,
    position: at,
    accuracyMeters: meters,
  ),
  'loggedSiteLine (too rough)': (meters) => loggedSiteLine(
    LoggedSiteStatus.tooRough,
    position: at,
    accuracyMeters: meters,
  ),
  // The other statuses' lines show no accuracy at all ("Logged outside
  // the property boundary, at …").
  'photoLocation': (meters) => photoLocation(
    PhotoPosition(at, PhotoValueSource.device, accuracyMeters: meters),
  ).label,
};

/// The feet each text shows, or null when it shows none.
String? feetIn(String? text) =>
    text == null ? null : RegExp(r'([\d,-]+) ft').firstMatch(text)?.group(1);

// ---------------------------------------------------------------------------
// The scan

/// What [scan] finds in a set of files, each as "path Owner.member" (the
/// class, mixin, enum or extension, if any, and the outermost function,
/// method, constructor or variable the node is in).
class ScanResult {
  final accuracyFeetCallers = <String>{};
  final feetTexts = <String>{};
  final feetFactors = <String>{};
  final lengthLabelCallers = <String>{};
}

/// Scans [files] (path from lib/, and its text) with a parse only.
ScanResult scan(Map<String, String> files) {
  final result = ScanResult();
  for (final MapEntry(key: path, value: content) in files.entries) {
    final unit = parseString(
      content: content,
      path: '/lib/$path',
      throwIfDiagnostics: false,
    ).unit;
    unit.accept(_Scanner(path, result));
  }
  return result;
}

/// Every .dart file in lib/ except generated ones, by its path from lib/.
Map<String, String> libFiles() => {
  for (final file in Directory('lib').listSync(recursive: true))
    if (file is File &&
        file.path.endsWith('.dart') &&
        !file.path.endsWith('.g.dart'))
      p.posix.joinAll(p.split(p.relative(file.path, from: 'lib'))): file
          .readAsStringSync(),
};

class _Scanner extends RecursiveAstVisitor<void> {
  _Scanner(this.path, this.result);

  final String path;
  final ScanResult result;

  static final _feetWord = RegExp(r'\b(ft|feet)\b');

  /// The first plain identifier of [declaration]: a class's, mixin's,
  /// enum's or extension's name.
  static String _nameOf(CompilationUnitMember declaration) {
    Token? token = declaration.firstTokenAfterCommentAndMetadata;
    while (token != null && token != declaration.endToken) {
      if (token.type == TokenType.IDENTIFIER) return token.lexeme;
      token = token.next;
    }
    return '?';
  }

  String _where(AstNode node) {
    String? member;
    String? owner;
    for (AstNode? at = node.parent; at != null; at = at.parent) {
      switch (at) {
        case FunctionDeclaration(:final name) || MethodDeclaration(:final name):
          member = name.lexeme;
        case ConstructorDeclaration(:final name):
          member = name?.lexeme ?? '(constructor)';
        case VariableDeclaration(:final name)
            when at.parent?.parent is TopLevelVariableDeclaration ||
                at.parent?.parent is FieldDeclaration:
          member = name.lexeme;
        case CompilationUnitMember()
            when at is! FunctionDeclaration &&
                at is! TopLevelVariableDeclaration:
          owner = _nameOf(at);
      }
    }
    final name = [?owner, member ?? '(top level)'].join('.');
    return '$path $name';
  }

  bool _isReference(SimpleIdentifier node) =>
      node.parent is! Combinator &&
      node.thisOrAncestorOfType<Comment>() == null;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_isReference(node)) {
      // Calls and tear-offs alike, with or without an import prefix.
      if (node.name == 'accuracyFeet') {
        result.accuracyFeetCallers.add(_where(node));
      }
      if (node.name == 'lengthLabel') {
        result.lengthLabelCallers.add(_where(node));
      }
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (_feetWord.hasMatch(node.value)) result.feetTexts.add(_where(node));
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitInterpolationString(InterpolationString node) {
    if (_feetWord.hasMatch(node.value)) result.feetTexts.add(_where(node));
    super.visitInterpolationString(node);
  }

  @override
  void visitDoubleLiteral(DoubleLiteral node) {
    // Feet in a meter, or meters in a foot, however rounded.
    final value = node.value;
    if ((value - 3.28084).abs() < 1e-3 || (value - 0.3048).abs() < 1e-4) {
      result.feetFactors.add(_where(node));
    }
    super.visitDoubleLiteral(node);
  }
}

/// The six texts that show an accuracy in feet, each guarded by
/// shownAccuracyMeters (S04-37's handoff).
const accuracyTexts = {
  'core/domain/map/feature_form.dart accuracyLabel',
  'core/domain/map/feature_form.dart roughPositionWarning',
  'core/domain/map/feature_form.dart drawingRoughPositionWarning',
  'core/domain/map/feature_details.dart moveRoughPositionWarning',
  'core/domain/map/logged_site.dart loggedSiteLine',
  'core/domain/photos/photo_location.dart photoLocation',
};

void main() {
  group('QA S04-37 AC1 to AC4 (round 8): the edges, at every text that '
      'shows feet', () {
    final above = nextDouble(maxReadAccuracyMeters, 1);
    final below = nextDouble(maxReadAccuracyMeters, -1);

    test('QA S04-37 AC1: exactly 100,000 m and the double just below it '
        'are kept; the next double above 100,000 is not', () {
      expect(above, greaterThan(maxReadAccuracyMeters));
      expect(above - maxReadAccuracyMeters, lessThan(1e-10));
      expect(shownAccuracyMeters(maxReadAccuracyMeters), 100000);
      expect(shownAccuracyMeters(below), below);
      expect(shownAccuracyMeters(above), isNull);
    });

    test('QA S04-37 AC1: -0.0, the smallest subnormal, the largest '
        'subnormal and the smallest normal double are kept as 0 or more', () {
      const largestSubnormal = 2.225073858507201e-308;
      const smallestNormal = 2.2250738585072014e-308;
      for (final meters in [
        -0.0,
        double.minPositive,
        largestSubnormal,
        smallestNormal,
      ]) {
        expect(shownAccuracyMeters(meters), meters, reason: '$meters');
      }
      // -0.0 is given back as it is (-0.0 == 0, and not < 0).
      expect(shownAccuracyMeters(-0.0)!.isNegative, isTrue);
    });

    test('QA S04-37 AC2 to AC4: exactly 100,000 m and the double below it '
        'show 328,084 ft in every text; the next double above shows no feet '
        'in any', () {
      for (final MapEntry(key: name, value: text) in texts.entries) {
        expect(feetIn(text(maxReadAccuracyMeters)), '328,084', reason: name);
        expect(feetIn(text(below)), '328,084', reason: name);
        final over = text(above);
        expect(feetIn(over), isNull, reason: name);
        expect(over ?? '', isNot(contains('accurate')), reason: name);
      }
    });

    test('QA S04-37 AC2 to AC4: -0.0 and subnormal values show as 0 ft, '
        'never "-0 ft", in the texts that show a good fix; the warnings '
        'stay off', () {
      for (final meters in [
        -0.0,
        double.minPositive,
        2.225073858507201e-308,
        2.2250738585072014e-308,
        1e-300,
      ]) {
        expect(accuracyLabel(meters), 'Accurate to about 0 ft');
        expect(roughPositionWarning(meters), isNull);
        expect(drawingRoughPositionWarning(meters), isNull);
        expect(moveRoughPositionWarning(meters), isNull);
        expect(
          loggedSiteLine(
            LoggedSiteStatus.onSite,
            position: at,
            accuracyMeters: meters,
          ),
          'Logged at 30.75000, -98.67000, accurate to about 0 ft',
        );
        expect(
          photoLocation(
            PhotoPosition(at, PhotoValueSource.device, accuracyMeters: meters),
          ).source,
          "From the phone's GPS, accurate to about 0 ft",
        );
        for (final text in texts.values) {
          expect(text(meters) ?? '', isNot(contains('-0')), reason: '$meters');
        }
      }
    });

    test('QA S04-37 AC2 to AC4: NaN, the infinities, -1e-300 and the next '
        'double above 100,000 show no feet and nothing throws, in every '
        'text', () {
      for (final meters in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
        -double.minPositive,
        -1e-300,
        above,
        double.maxFinite,
      ]) {
        for (final MapEntry(key: name, value: text) in texts.entries) {
          final shown = text(meters) ?? '';
          expect(shown, isNot(contains(' ft')), reason: '$name $meters');
          expect(shown, isNot(contains('NaN')), reason: '$name $meters');
          expect(shown, isNot(contains('Infinity')), reason: '$name $meters');
        }
      }
    });

    test('QA S04-37 AC2: the status is still worked out from the stored '
        'value: over the limit or infinite is too rough, -0.0 and subnormal '
        'are on site', () {
      final boundary = AreaGeometry.ring([
        GeoPoint(30.74, -98.68),
        GeoPoint(30.74, -98.66),
        GeoPoint(30.76, -98.66),
        GeoPoint(30.76, -98.68),
      ]);
      for (final meters in [above, 1e308, double.infinity]) {
        expect(
          loggedSiteStatus(at, meters, boundary),
          LoggedSiteStatus.tooRough,
          reason: '$meters',
        );
      }
      for (final meters in [-0.0, double.minPositive]) {
        expect(
          loggedSiteStatus(at, meters, boundary),
          LoggedSiteStatus.onSite,
          reason: '$meters',
        );
      }
    });
  });

  group('QA S04-37 (round 8): a second scan of lib/', () {
    late ScanResult lib;

    setUpAll(() => lib = scan(libFiles()));

    test('QA S04-37: accuracyFeet is called only by the six guarded texts, '
        'each a top-level function (no class or extension member of the '
        'same name)', () {
      expect(lib.accuracyFeetCallers, accuracyTexts);
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('QA S04-37: every " ft" or "feet" text in lib/ is in one of the six '
        'guarded texts or in lengthLabel (a length)', () {
      expect(lib.feetTexts, {
        ...accuracyTexts,
        'core/domain/map/geometry.dart lengthLabel',
        // S13-3 (2026-12-23): the report map's scale bar, a length too.
        'core/domain/map/map_fit.dart scaleBarLabel',
      });
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('QA S04-37: the only feet-per-meter factor in lib/ is feetPerMeter, '
        'and lengthLabel is given lengths only (the places it is used '
        'today)', () {
      expect(lib.feetFactors, {'core/domain/map/geometry.dart feetPerMeter'});
      expect(lib.lengthLabelCallers, {
        'core/domain/map/feature_details.dart featureMeasure',
        'features/map/drawing/drawing_bar.dart DrawingBar.build',
        'features/map/drawing/drawing_bar.dart ShapeEditBar.build',
        // Changed on 2026-12-05 (S04-33 AC2): the feature form's "Size" is
        // worked out once per shape, in shapeSizeLabel, no longer in build.
        // It is still given a line's length (lengthMeters) only.
        'features/map/feature_form_screen.dart shapeSizeLabel',
      });
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('QA S04-37: the scan catches each way round the list (probe '
        'snippets, not lib/)', () {
      final probes = scan({
        'probe/a.dart': '''
import 'feature_form.dart';
String probeA(double m) => accuracyFeet(m);
final probeTearOff = accuracyFeet;
class ProbeCtor { ProbeCtor(double m) : text = accuracyFeet(m); final String text; }
''',
        'probe/b.dart': '''
import 'feature_form.dart' as ff;
class ProbeLocal {
  String build(double m) {
    String inner() => '\${ff.accuracyFeet(m)} ft';
    return inner();
  }
}
''',
        // A member named like a listed function, in the listed file: the
        // developer's scan (which names the member only) sees no change.
        'core/domain/map/feature_form.dart': '''
String? accuracyLabel(double? m) => null;
extension ProbeSameName on double {
  String get accuracyLabel => accuracyFeet(this);
}
''',
        // Feet without accuracyFeet: a literal factor, and lengthLabel.
        'probe/c.dart': '''
String probeFactor(double accuracy) =>
    '\${formatNumber((accuracy * 3.28084).round())} ft';
String probeLength(double accuracy) => lengthLabel(accuracy);
const metersPerFoot = 0.3048;
''',
      });
      expect(probes.accuracyFeetCallers, {
        'probe/a.dart probeA',
        'probe/a.dart probeTearOff',
        'probe/a.dart ProbeCtor.(constructor)',
        'probe/b.dart ProbeLocal.build',
        'core/domain/map/feature_form.dart ProbeSameName.accuracyLabel',
      });
      expect(probes.feetTexts, {
        'probe/b.dart ProbeLocal.build',
        'probe/c.dart probeFactor',
      });
      expect(probes.feetFactors, {
        'probe/c.dart probeFactor',
        'probe/c.dart metersPerFoot',
      });
      expect(probes.lengthLabelCallers, {'probe/c.dart probeLength'});
    });
  });
}
