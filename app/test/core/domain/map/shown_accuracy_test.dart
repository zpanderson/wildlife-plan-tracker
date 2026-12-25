// S04-37: an accuracy too large to show is shown as none (v0.4.0
// observation 14). One function beside maxReadAccuracyMeters (AC1), used
// by every text that shows an accuracy in feet: the Entry screen's line
// (AC2), a photo's location (AC3), and the drawing bar's, Move's, the
// feature form's and the map point row's texts (AC4). Nothing stored
// changes; a status worked out from the stored value stays as it was.
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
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

/// Android's largest possible accuracy: a 32-bit float.
const floatMax = 3.4028234663852886e38;

/// Accuracies AC1 to AC4 show as none: over the limit (including the
/// story's 1e308, 1e300 and 3.4e38), NaN, the infinities and negatives.
const notShown = <double>[
  100000.001,
  100000.00000000003, // A double just over 100,000.
  1e6,
  2.8e18,
  1e21,
  floatMax,
  1e300,
  5.5e307,
  1e308,
  double.maxFinite,
  double.infinity,
  double.negativeInfinity,
  double.nan,
  -1,
  -1e308,
  -0.001,
];

final at = GeoPoint(30.751024, -98.675413);

/// A boundary around [at] (a readable one, so the line has a status).
final aroundAt = AreaGeometry.ring([
  GeoPoint(30.75, -98.68),
  GeoPoint(30.75, -98.67),
  GeoPoint(30.76, -98.67),
  GeoPoint(30.76, -98.68),
]);

/// Every function in lib/ that turns an accuracy into feet, by the file it
/// is in and its name, as the scan below finds them. Each gets [meters]
/// and gives its text, or null.
final feetTexts = <String, String? Function(double meters)>{
  'core/domain/map/feature_form.dart accuracyLabel': accuracyLabel,
  'core/domain/map/feature_form.dart roughPositionWarning':
      roughPositionWarning,
  'core/domain/map/feature_form.dart drawingRoughPositionWarning':
      drawingRoughPositionWarning,
  'core/domain/map/feature_details.dart moveRoughPositionWarning':
      moveRoughPositionWarning,
  'core/domain/map/logged_site.dart loggedSiteLine': (meters) => [
    for (final status in LoggedSiteStatus.values)
      loggedSiteLine(status, position: at, accuracyMeters: meters),
  ].join('\n'),
  'core/domain/photos/photo_location.dart photoLocation': (meters) =>
      photoLocation(
        PhotoPosition(at, PhotoValueSource.device, accuracyMeters: meters),
      ).label,
};

/// The function or method each call of [callee] in lib/ is in, as
/// "path/from/lib.dart name" (a parse, no resolving).
Set<String> callersOf(String callee) {
  final found = <String>{};
  final lib = Directory('lib');
  for (final file in lib.listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart') || file.path.endsWith('.g.dart')) {
      continue;
    }
    final unit = parseString(
      content: file.readAsStringSync(),
      path: file.absolute.path,
      throwIfDiagnostics: false,
    ).unit;
    final visitor = _CallFinder(callee);
    unit.accept(visitor);
    final path = p.posix.joinAll(p.split(p.relative(file.path, from: 'lib')));
    for (final name in visitor.enclosing) {
      found.add('$path $name');
    }
  }
  return found;
}

class _CallFinder extends RecursiveAstVisitor<void> {
  _CallFinder(this.callee);

  final String callee;
  final enclosing = <String>[];

  void _found(AstNode node) {
    AstNode? at = node.parent;
    while (at != null) {
      if (at is FunctionDeclaration) {
        enclosing.add(at.name.lexeme);
        return;
      }
      if (at is MethodDeclaration) {
        enclosing.add(at.name.lexeme);
        return;
      }
      at = at.parent;
    }
    enclosing.add('(top level)');
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == callee) _found(node);
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    // A tear-off, or a constant read (feetPerMeter).
    final parent = node.parent;
    final isCall = parent is MethodInvocation && parent.methodName == node;
    // Not an import's `show` list or a doc comment's [reference].
    final named =
        parent is Combinator || node.thisOrAncestorOfType<Comment>() != null;
    if (node.name == callee && !isCall && !named) _found(node);
    super.visitSimpleIdentifier(node);
  }
}

void main() {
  group('S04-37 AC1: shownAccuracyMeters', () {
    test('S04-37 AC1: a finite accuracy from 0 to the limit is given back; '
        '100,000 m is kept and 100,000.001 m is not', () {
      for (final meters in <double>[0, -0.0, 1e-300, 8, 30.48, 99999.999]) {
        expect(shownAccuracyMeters(meters), meters, reason: '$meters');
      }
      expect(shownAccuracyMeters(100000), 100000);
      expect(shownAccuracyMeters(maxReadAccuracyMeters), maxReadAccuracyMeters);
      expect(shownAccuracyMeters(100000.001), isNull);
    });

    test('S04-37 AC1: over the limit, NaN, an infinity or negative is null, '
        'and so is none', () {
      for (final meters in notShown) {
        expect(shownAccuracyMeters(meters), isNull, reason: '$meters');
      }
      expect(shownAccuracyMeters(null), isNull);
    });

    test('S04-37 AC1: readAccuracyMeters gives what shownAccuracyMeters '
        'gives for the parsed text', () {
      for (final text in [
        '0',
        '8',
        '100000',
        '1e5',
        '100000.001',
        '1e300',
        '1e308',
        '3.4e38',
        'NaN',
        'Infinity',
        '-Infinity',
        '-1',
        'abc',
        '',
      ]) {
        expect(
          readAccuracyMeters(text),
          shownAccuracyMeters(double.tryParse(text)),
          reason: text,
        );
      }
      expect(readAccuracyMeters(null), isNull);
    });
  });

  group('S04-37 AC2: the Entry screen\'s line', () {
    for (final meters in [1e308, 1e300, 3.4e38]) {
      test('S04-37 AC2: a stored $meters m inside the boundary is too rough, '
          'with no "accurate to about"', () {
        // The status is worked out from the stored value, as today.
        final status = loggedSiteStatus(at, meters, aroundAt);
        expect(status, LoggedSiteStatus.tooRough);
        expect(
          loggedSiteLine(status, position: at, accuracyMeters: meters),
          "Logged at 30.75102, -98.67541. That's too rough to show it was on "
          'site.',
        );
      });
    }

    test('S04-37 AC2: an accuracy up to the limit shows as today', () {
      expect(
        loggedSiteLine(
          LoggedSiteStatus.tooRough,
          position: at,
          accuracyMeters: 100000,
        ),
        'Logged at 30.75102, -98.67541, accurate to about 328,084 ft. '
        "That's too rough to show it was on site.",
      );
      expect(
        loggedSiteLine(
          LoggedSiteStatus.onSite,
          position: at,
          accuracyMeters: 8,
        ),
        'Logged at 30.75102, -98.67541, accurate to about 26 ft',
      );
    });
  });

  group("S04-37 AC3: a photo's location line", () {
    for (final meters in [1e308, 1e300, 3.4e38, double.nan, -1.0]) {
      test('S04-37 AC3: a stored $meters m reads "From the phone\'s GPS"', () {
        final location = photoLocation(
          PhotoPosition(at, PhotoValueSource.device, accuracyMeters: meters),
        );
        expect(location.source, "From the phone's GPS");
        expect(location.label, "30.75102, -98.67541 · From the phone's GPS");
      });
    }

    test('S04-37 AC3: an accuracy up to the limit shows as today', () {
      expect(
        photoLocation(
          PhotoPosition(at, PhotoValueSource.device, accuracyMeters: 100000),
        ).source,
        "From the phone's GPS, accurate to about 328,084 ft",
      );
    });
  });

  group('S04-37 AC4: the accuracy line and the rough-position warnings', () {
    test('S04-37 AC4: over the limit, no accuracy line and no warning, as '
        'for no accuracy, and nothing throws', () {
      for (final meters in notShown) {
        expect(accuracyLabel(meters), isNull, reason: '$meters');
        expect(roughPositionWarning(meters), isNull, reason: '$meters');
        expect(drawingRoughPositionWarning(meters), isNull, reason: '$meters');
        expect(moveRoughPositionWarning(meters), isNull, reason: '$meters');
      }
      expect(accuracyLabel(null), isNull);
      expect(roughPositionWarning(null), isNull);
      expect(drawingRoughPositionWarning(null), isNull);
      expect(moveRoughPositionWarning(null), isNull);
    });

    test('S04-37 AC4: up to the limit each shows as today, with its warning '
        'beyond 100 ft', () {
      expect(accuracyLabel(8), 'Accurate to about 26 ft');
      expect(accuracyLabel(100000), 'Accurate to about 328,084 ft');
      for (final warning in [
        roughPositionWarning,
        drawingRoughPositionWarning,
        moveRoughPositionWarning,
      ]) {
        expect(warning(30.48), isNull);
        expect(
          warning(48.77),
          startsWith('Your position is only accurate to about 160 ft. '),
        );
        expect(
          warning(100000),
          startsWith('Your position is only accurate to about 328,084 ft. '),
        );
      }
    });
  });

  group('S04-37: every function that shows an accuracy in feet', () {
    test('S04-37: the functions that call accuracyFeet are the ones listed '
        'here, and only accuracyFeet turns an accuracy into feet', () {
      expect(callersOf('accuracyFeet'), feetTexts.keys.toSet());
      // feetPerMeter also gives a line's length (lengthLabel; since S15-8,
      // 2026-12-25, the shortest one shown in miles, planPlacesAmount),
      // which is not an accuracy.
      expect(callersOf('feetPerMeter'), {
        'core/domain/map/feature_form.dart accuracyFeet',
        'core/domain/map/geometry.dart lengthLabel',
        'core/domain/map/target_suggestion.dart planPlacesAmount',
      });
      // QA round 8 (2026-12-04): two parses of lib/ take about 5 s on an
      // idle machine; room for a loaded one, as the write-path scans have.
    }, timeout: const Timeout(Duration(minutes: 5)));

    for (final MapEntry(key: name, value: text) in feetTexts.entries) {
      test('S04-37: $name shows no feet for an accuracy it doesn\'t show, '
          'and never throws', () {
        for (final meters in notShown) {
          final shown = text(meters) ?? '';
          expect(shown, isNot(contains(' ft')), reason: '$meters');
          expect(shown, isNot(contains('NaN')), reason: '$meters');
          expect(shown, isNot(contains('Infinity')), reason: '$meters');
        }
        // At the limit, the feet show (the list is of real feet texts).
        final atLimit = text(maxReadAccuracyMeters) ?? '';
        expect(atLimit, contains('328,084 ft'));
      });
    }
  });
}
