// S04-1 AC9 (Q171): the developer's address lookup check. Shown only in
// debug builds, reached from About; it shows the phone's Android version,
// isAvailable(), and for each lookup the query, the time taken and every
// place as received. A release build never reaches it.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/property_details_input.dart';
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';
import 'package:wildlife_plan_tracker/features/settings/about_screen.dart';
import 'package:wildlife_plan_tracker/features/settings/address_lookup_check_screen.dart';

import '../../support/fake_map_surface.dart' show diskBaseLayers;
import '../../support/test_app.dart';

const _query = '1234 County Road 102, Llano, TX 78643';

const _llano = LookupPlace(
  streetNumber: '1234',
  streetName: 'County Road 102',
  city: 'Llano',
  county: 'Llano County',
  state: 'Texas',
  postalCode: '78643',
  countryCode: 'US',
  latitude: 30.751024,
  longitude: -98.675413,
  addressLine: '1234 County Rd 102, Llano, TX 78643, USA',
);

/// The app with the debug checks as [debug] says, Android [sdk] and the
/// fake lookup [available].
Future<TestApp> _pump(
  WidgetTester tester, {
  bool debug = true,
  int? sdk = 34,
  bool available = true,
}) async {
  final app = TestApp()
    ..debugChecks = debug
    ..androidSdkVersion = sdk;
  app.addressLookup.available = available;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        // About's imagery credit, so it settles.
        baseLayersProvider.overrideWith((ref) => diskBaseLayers()),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

Future<void> _openAbout(WidgetTester tester) async {
  unawaited(_router(tester).push(AppRoutes.about));
  await tester.pumpAndSettle();
}

Future<void> _openCheck(WidgetTester tester) async {
  await _openAbout(tester);
  await tester.tap(find.byTooltip(addressLookupCheckLabel));
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextField, label);

Future<void> _type(
  WidgetTester tester, {
  required String street,
  String city = '',
  String zip = '',
}) async {
  await tester.enterText(_field(LookupCheckTexts.street), street);
  await tester.enterText(_field(LookupCheckTexts.city), city);
  await tester.enterText(_field(LookupCheckTexts.zip), zip);
  await tester.pumpAndSettle();
}

Future<void> _lookUp(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, LookupCheckTexts.lookUp);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

String _shown(WidgetTester tester, int number) => tester
    .widget<SelectableText>(
      find.descendant(
        of: find.byKey(ValueKey('lookup-check-$number')),
        matching: find.byType(SelectableText),
      ),
    )
    .data!;

void main() {
  group('S04-1 AC9 (Q171): the check screen in a debug build', () {
    testWidgets('S04-1 AC9: About\'s app bar has a 48 dp "Address lookup '
        'check (debug builds only)" button, which opens the check', (
      tester,
    ) async {
      await _pump(tester);
      await _openAbout(tester);
      final button = find.descendant(
        of: find.byType(AppBar),
        matching: find.byKey(const ValueKey('about-address-lookup-check')),
      );
      expect(find.byTooltip(addressLookupCheckLabel), findsOneWidget);
      expect(button, findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
      await _openCheck(tester);
      expect(find.byType(AddressLookupCheckScreen), findsOneWidget);
      expect(appBarText(LookupCheckTexts.title), findsOneWidget);
    });

    testWidgets("S04-1 AC9: it shows the phone's Android version and "
        'isAvailable(), and the four address fields with State as TX', (
      tester,
    ) async {
      final app = await _pump(tester);
      await _openCheck(tester);
      expect(find.text('Android version: 14 (API 34)'), findsOneWidget);
      expect(find.text('isAvailable(): true'), findsOneWidget);
      expect(app.addressLookup.availabilityChecks, greaterThan(0));
      for (final label in [
        LookupCheckTexts.street,
        LookupCheckTexts.city,
        LookupCheckTexts.state,
        LookupCheckTexts.zip,
      ]) {
        expect(_field(label), findsOneWidget, reason: label);
      }
      expect(
        tester
            .widget<TextField>(_field(LookupCheckTexts.state))
            .controller!
            .text,
        'TX',
      );
      expect(
        find.widgetWithText(FilledButton, LookupCheckTexts.lookUp),
        findsOneWidget,
      );
    });

    testWidgets('S04-1 AC9: an unknown version and an unavailable lookup are '
        'shown as such', (tester) async {
      await _pump(tester, sdk: null, available: false);
      await _openCheck(tester);
      expect(find.text('Android version: unknown'), findsOneWidget);
      expect(find.text('isAvailable(): false'), findsOneWidget);
    });

    testWidgets('S04-1 AC9: "Look up" asks for the query within the Texas '
        'box, and shows the query, the time taken and each place\'s parts '
        'and point as received', (tester) async {
      final app = await _pump(tester);
      app.addressLookup.answer(_query, [
        _llano,
        const LookupPlace(city: 'Llano', state: 'TX', countryCode: 'US'),
      ]);
      await _openCheck(tester);
      await _type(
        tester,
        street: '1234 County Road 102',
        city: 'Llano',
        zip: '78643',
      );
      await _lookUp(tester);

      expect(app.addressLookup.requests, [
        (query: _query, within: texasLookupBounds),
      ]);
      final shown = _shown(tester, 1);
      expect(shown, contains('Query: "$_query"'));
      expect(shown, contains('Within: the Texas box'));
      expect(shown, matches(RegExp(r'Took: \d+ ms')));
      expect(shown, contains('Result: 2 places'));
      // As received: "Texas", not TX; the county; the point.
      for (final line in [
        'Place 1:',
        'number (getSubThouroughfare): "1234"',
        'street (getThouroughfare): "County Road 102"',
        'city (getLocality): "Llano"',
        'county (getSubAdminArea): "Llano County"',
        'state (getAdminArea): "Texas"',
        'ZIP (getPostalCode): "78643"',
        'country (getCountryCode): "US"',
        'latitude: 30.751024',
        'longitude: -98.675413',
        'address line 0: "1234 County Rd 102, Llano, TX 78643, USA"',
        'state as a code (usStateCode): "TX"',
        'Place 2:',
        'street (getThouroughfare): (none)',
        'latitude: (none)',
      ]) {
        expect(shown, contains(line), reason: line);
      }
      // After what was received, what the rules would suggest.
      expect(
        shown.indexOf('Place 2:'),
        lessThan(shown.indexOf('Suggestions by the rules')),
      );
      expect(
        shown,
        contains(
          '1234 County Road 102, Llano, TX 78643, point 30.751024, '
          '-98.675413',
        ),
      );
    });

    testWidgets('S04-1 AC9: with the Texas box off (a mailing address), no '
        'box is sent', (tester) async {
      final app = await _pump(tester);
      await _openCheck(tester);
      await _type(tester, street: 'PO Box 12', city: 'Llano', zip: '78643');
      await tester.tap(find.text(LookupCheckTexts.texasBox));
      await tester.pumpAndSettle();
      await _lookUp(tester);
      expect(app.addressLookup.requests, [
        (query: 'PO Box 12, Llano, TX 78643', within: null),
      ]);
      expect(_shown(tester, 1), contains('Within: no box'));
      expect(_shown(tester, 1), contains('Result: 0 places'));
    });

    testWidgets('S04-1 AC9: an unavailable lookup (airplane mode) shows no '
        'result and no error, and the screen still works', (tester) async {
      final app = await _pump(tester);
      app.addressLookup.fail(_query);
      await _openCheck(tester);
      await _type(
        tester,
        street: '1234 County Road 102',
        city: 'Llano',
        zip: '78643',
      );
      await _lookUp(tester);
      expect(
        _shown(tester, 1),
        contains('Result: unavailable (an error, no signal or a timeout)'),
      );
      expect(tester.takeException(), isNull);
      // A second lookup goes on top.
      await _lookUp(tester);
      expect(find.byKey(const ValueKey('lookup-check-2')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('lookup-check-2'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('lookup-check-1'))).dy,
        ),
      );
    });

    testWidgets('S04-1 AC9: a street lookupQuery gives no query for (5 '
        'characters) asks nothing and says why', (tester) async {
      final app = await _pump(tester);
      await _openCheck(tester);
      await _type(tester, street: 'CR 10', city: 'Llano');
      await _lookUp(tester);
      expect(app.addressLookup.requests, isEmpty);
      expect(_shown(tester, 1), contains(LookupCheckTexts.noQuery));
    });

    testWidgets('S04-1 AC9: while a lookup runs, "Look up" is off and a '
        'progress bar shows', (tester) async {
      final app = await _pump(tester);
      app.addressLookup.holding = true;
      await _openCheck(tester);
      await _type(tester, street: '1234 County Road 102', city: 'Llano');
      final button = find.widgetWithText(FilledButton, LookupCheckTexts.lookUp);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      app.addressLookup.releaseAll();
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byKey(const ValueKey('lookup-check-1')), findsOneWidget);
    });

    testWidgets('S04-1 AC9: "Copy all" copies the version, isAvailable() '
        'and every lookup, oldest first', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final app = await _pump(tester);
      app.addressLookup.answer(_query, [_llano]);
      await _openCheck(tester);
      await _type(
        tester,
        street: '1234 County Road 102',
        city: 'Llano',
        zip: '78643',
      );
      await _lookUp(tester);
      await _type(tester, street: 'CR 10');
      await _lookUp(tester);
      await tester.tap(find.byTooltip(LookupCheckTexts.copy));
      await tester.pumpAndSettle();
      final text = copied.single;
      expect(
        text,
        startsWith(
          'Android version: 14 (API 34)\nisAvailable(): '
          'true\n',
        ),
      );
      expect(text.indexOf('Lookup 1'), lessThan(text.indexOf('Lookup 2')));
      expect(text, contains('state (getAdminArea): "Texas"'));
      expect(text, contains(LookupCheckTexts.noQuery));
      expect(find.text(LookupCheckTexts.copied), findsOneWidget);
    });
  });

  group('S04-1 AC9 (Q171): never in a release build', () {
    testWidgets('S04-1 AC9: with the debug checks off, as in a release '
        'build, About has no check button and the route goes to "Page not '
        'found"', (tester) async {
      await _pump(tester, debug: false);
      await _openAbout(tester);
      expect(find.byType(AboutScreen), findsOneWidget);
      expect(find.byTooltip(addressLookupCheckLabel), findsNothing);
      expect(find.byIcon(Icons.bug_report_outlined), findsNothing);
      expect(
        find.byKey(const ValueKey('about-address-lookup-check')),
        findsNothing,
      );

      _router(tester).go(AppRoutes.addressLookupCheck);
      await tester.pumpAndSettle();
      expect(find.byType(AddressLookupCheckScreen), findsNothing);
      expect(find.byType(NotFoundScreen), findsOneWidget);
    });

    test('S04-1 AC9: the router has the check\'s route only when asked '
        'for, and not by default', () {
      List<String> paths(GoRouter router) => [
        for (final route in router.configuration.routes)
          if (route is GoRoute) route.path,
      ];
      final release = buildRouter();
      final releaseExplicit = buildRouter(debugChecks: false);
      final debug = buildRouter(debugChecks: true);
      addTearDown(release.dispose);
      addTearDown(releaseExplicit.dispose);
      addTearDown(debug.dispose);
      expect(paths(release), isNot(contains(AppRoutes.addressLookupCheck)));
      expect(
        paths(releaseExplicit),
        isNot(contains(AppRoutes.addressLookupCheck)),
      );
      expect(paths(debug), contains(AppRoutes.addressLookupCheck));
    });

    test('S04-1 AC9: the switch is kDebugMode, a constant that is false in '
        'a release build, and the router and About both read it', () {
      final provider = File('lib/core/app/debug_checks.dart')
          .readAsStringSync();
      expect(
        provider,
        contains(
          'final debugChecksProvider = Provider<bool>((ref) => kDebugMode);',
        ),
      );
      final app = File('lib/app.dart').readAsStringSync();
      expect(app, contains('debugChecks: ref.read(debugChecksProvider),'));
      expect(app, contains('bool debugChecks = false,'));
      // The screen is built only under the switch.
      expect(
        RegExp(r'AddressLookupCheckScreen\(').allMatches(app),
        hasLength(1),
      );
      expect(
        app,
        contains(
          '    if (debugChecks)\n'
          '      GoRoute(\n'
          '        path: AppRoutes.addressLookupCheck,\n'
          '        builder: (_, _) => const AddressLookupCheckScreen(),',
        ),
      );
      final about = File('lib/features/settings/about_screen.dart')
          .readAsStringSync();
      expect(about, contains('if (ref.watch(debugChecksProvider))\n'));
      expect(
        RegExp(r'AppRoutes\.addressLookupCheck').allMatches(about),
        hasLength(1),
      );
      // Nothing else in lib/ opens the check.
      final openers = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              file.readAsStringSync().contains('AppRoutes.addressLookupCheck'))
            file.path.replaceAll(r'\', '/'),
      ]..sort();
      expect(openers, [
        'lib/app.dart',
        'lib/features/settings/about_screen.dart',
      ]);
    });
  });

  group('S04-1 AC9: describeLookupCheck', () {
    test('S04-1 AC9: the typed address, the query, the time and an '
        'unavailable result', () {
      final lines = describeLookupCheck(
        const LookupCheck(
          typed: Address(street: '1234 County Road 102', state: 'TX'),
          query: '1234 County Road 102, TX',
          withinTexas: true,
          available: true,
          elapsed: Duration(milliseconds: 812),
          result: AddressLookupUnavailable(),
        ),
      );
      expect(lines, [
        'Typed: street "1234 County Road 102", city (none), state "TX", '
            'ZIP (none)',
        'isAvailable(): true',
        'Query: "1234 County Road 102, TX"',
        'Within: the Texas box',
        'Took: 812 ms',
        'Result: unavailable (an error, no signal or a timeout)',
      ]);
    });

    test('S04-1 AC9: Android API levels read as their versions', () {
      expect(androidRelease(33), '13');
      expect(androidRelease(34), '14');
      expect(androidRelease(35), '15');
      expect(androidRelease(36), '16');
      expect(androidRelease(32), '12L');
      expect(androidRelease(24), '7.0');
      expect(
        LookupCheckTexts.androidVersion(33),
        'Android version: 13 (API 33)',
      );
    });
  });
}
