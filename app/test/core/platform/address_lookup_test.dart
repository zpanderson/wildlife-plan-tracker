// S04-1 AC4 to AC6: where the address lookup lives, the real adapter with
// no plugin behind it, and the fake that widget tests use.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/address_lookup.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';

import '../../support/import_rules.dart';
import '../../support/test_app.dart';

/// The lookup's packages: `geocoding` and its federated parts.
final _lookupPackage = RegExp(r'^package:geocoding(_[a-z_]+)?/');

/// The one file that may import them.
const _adapterPath = 'core/platform/address_lookup.dart';

/// The rule (S04-1 AC4): only [_adapterPath] imports `package:geocoding`
/// or `package:geocoding_android`.
List<String> lookupPackageViolations(String path, String source) => [
  if (path != _adapterPath)
    for (final uri in directiveUris(source))
      if (_lookupPackage.hasMatch(uri)) '$path imports $uri',
];

void main() {
  group('S04-1 AC4: where the address lookup lives', () {
    test('S04-1 AC4: package:geocoding and package:geocoding_android are '
        'imported nowhere in lib/ but core/platform/address_lookup.dart', () {
      final sources = libSources('');
      final violations = [
        for (final MapEntry(key: path, value: source) in sources.entries)
          ...lookupPackageViolations(path, source),
      ];
      expect(violations, isEmpty);
      // The adapter does import it, so the check is looking.
      expect(
        directiveUris(sources[_adapterPath]!).where(_lookupPackage.hasMatch),
        isNotEmpty,
      );
    });

    test('S04-1 AC4: the check fails on either package outside the '
        'adapter', () {
      for (final path in [
        'core/domain/address_lookup.dart',
        'features/properties/property_form_screen.dart',
        'core/platform/location_service.dart',
        'features/settings/address_lookup_check_screen.dart',
      ]) {
        expect(
          lookupPackageViolations(
            path,
            "import 'package:geocoding/geocoding.dart';\n"
            "import 'package:geocoding_android/geocoder.dart' as android;\n",
          ),
          hasLength(2),
          reason: path,
        );
      }
      expect(
        lookupPackageViolations(
          _adapterPath,
          "import 'package:geocoding_android/geocoder.dart';\n",
        ),
        isEmpty,
      );
      // Another package whose name only starts the same isn't the lookup's.
      expect(
        lookupPackageViolations(
          'core/platform/x.dart',
          "import 'package:geolocator/geolocator.dart';\n",
        ),
        isEmpty,
      );
    });

    test('S04-1 AC4: the interface, its results, the adapter and the '
        'provider are in core/platform; the rules are in core/domain', () {
      final platform = libSources('core/platform')[_adapterPath]!;
      for (final name in [
        'abstract interface class AddressLookup ',
        'final class AddressLookupFound ',
        'final class AddressLookupUnavailable ',
        'class GeocoderAddressLookup implements AddressLookup',
        'final addressLookupProvider = ',
      ]) {
        expect(platform, contains(name), reason: name);
      }
      final domain = libSources(
        'core/domain',
      )['core/domain/address_lookup.dart']!;
      for (final name in [
        'final class LookupPlace ',
        'String? lookupQuery(',
        'List<AddressSuggestion> suggestionsFrom(',
        'String? usStateCode(',
        'const lookupPause = ',
        'const lookupTimeout = ',
        'const minLookupLength = ',
        'const maxSuggestions = ',
        'const lookupResultsAsked = ',
        'final texasLookupBounds = ',
      ]) {
        expect(domain, contains(name), reason: name);
      }
      // The interface's methods (design 4.1).
      expect(platform, contains('Future<bool> isAvailable();'));
      expect(
        platform,
        contains(
          'Future<AddressLookupResult> find(String query, {GeoBounds? within});',
        ),
      );
    });

    test('S04-1 AC4: the new domain file is pure and is covered by the '
        "domain's checks", () {
      final sources = libSources('core/domain');
      expect(sources.keys, contains('core/domain/address_lookup.dart'));
      expect(
        domainViolations(
          'core/domain/address_lookup.dart',
          sources['core/domain/address_lookup.dart']!,
        ),
        isEmpty,
      );
      expect(
        coreImportViolations(_adapterPath, libSources('core')[_adapterPath]!),
        isEmpty,
      );
    });
  });

  group('S04-1 AC5: the real adapter with no plugin behind it', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('S04-1 AC5: isAvailable() is false, within 2 seconds, and doesn\'t '
        'throw', () async {
      final lookup = GeocoderAddressLookup();
      final watch = Stopwatch()..start();
      expect(
        await lookup.isAvailable().timeout(const Duration(seconds: 2)),
        isFalse,
      );
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('S04-1 AC5: find returns AddressLookupUnavailable within 2 '
        'seconds, and doesn\'t throw, with or without the Texas box', () async {
      for (final within in [null, texasLookupBounds]) {
        final lookup = GeocoderAddressLookup();
        final watch = Stopwatch()..start();
        final result = await lookup
            .find('1234 County Road 102, Llano, TX 78643', within: within)
            .timeout(const Duration(seconds: 2));
        expect(result, isA<AddressLookupUnavailable>());
        expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      }
    });

    test('S04-1 AC5: the provider gives the Geocoder adapter, and the '
        'Android version reads as unknown, without throwing', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        container.read(addressLookupProvider),
        isA<GeocoderAddressLookup>(),
      );
      expect(
        await container
            .read(androidSdkVersionProvider.future)
            .timeout(const Duration(seconds: 2)),
        isNull,
      );
    });

    test('S04-1: the adapter asks for 5 places, waits 6 seconds at most and '
        'needs Android 13 (API 33)', () {
      expect(GeocoderAddressLookup().timeout, lookupTimeout);
      expect(GeocoderAddressLookup.minSdkVersion, 33);
      final source = libSources('core/platform')[_adapterPath]!;
      expect(source, contains('lookupResultsAsked,'));
    });
  });

  group('S04-1 AC6: FakeAddressLookup', () {
    const query = '1234 County Road 102, Llano, TX 78643';
    const place = LookupPlace(
      streetNumber: '1234',
      streetName: 'County Road 102',
      countryCode: 'US',
    );

    test('S04-1 AC6: canned results per query; another query finds '
        'nothing', () async {
      final fake = FakeAddressLookup()..answer(query, [place]);
      final found = await fake.find(query);
      expect(found, isA<AddressLookupFound>());
      expect((found as AddressLookupFound).places, [place]);
      final other = await fake.find('12 Elm, TX');
      expect((other as AddressLookupFound).places, isEmpty);
      fake.fail(query);
      expect(await fake.find(query), isA<AddressLookupUnavailable>());
    });

    test('S04-1 AC6: records each query and its within box', () async {
      final fake = FakeAddressLookup();
      await fake.find(query, within: texasLookupBounds);
      await fake.find('12 Elm, TX');
      expect(fake.requests, [
        (query: query, within: texasLookupBounds),
        (query: '12 Elm, TX', within: null as GeoBounds?),
      ]);
    });

    test('S04-1 AC6: can be unavailable', () async {
      final fake = FakeAddressLookup(available: false)..answer(query, [place]);
      expect(await fake.isAvailable(), isFalse);
      expect(await fake.find(query), isA<AddressLookupUnavailable>());
      fake.available = true;
      expect(await fake.isAvailable(), isTrue);
      expect(await fake.find(query), isA<AddressLookupFound>());
      expect(fake.availabilityChecks, 2);
    });

    test('S04-1 AC6: holds results until the test releases them, in any '
        'order', () async {
      final fake = FakeAddressLookup()
        ..holding = true
        ..answer('first', [place])
        ..answer('second', const []);
      final answers = <String>[];
      unawaited(fake.find('first').then((_) => answers.add('first')));
      unawaited(fake.find('second').then((_) => answers.add('second')));
      await Future<void>.delayed(Duration.zero);
      expect(answers, isEmpty);
      expect(fake.heldQueries, ['first', 'second']);

      fake.release('second');
      await Future<void>.delayed(Duration.zero);
      expect(answers, ['second']);
      expect(fake.heldQueries, ['first']);

      fake.releaseAll();
      await Future<void>.delayed(Duration.zero);
      expect(answers, ['second', 'first']);
      expect(() => fake.release('first'), throwsStateError);
    });

    test("S04-1 AC6: TestApp's default overrides make the lookup "
        'unavailable', () async {
      final app = TestApp();
      final container = ProviderContainer(overrides: app.overrides);
      addTearDown(container.dispose);
      final lookup = container.read(addressLookupProvider);
      expect(lookup, same(app.addressLookup));
      expect(await lookup.isAvailable(), isFalse);
      expect(await lookup.find(query), isA<AddressLookupUnavailable>());
      expect(await container.read(androidSdkVersionProvider.future), isNull);
    });
  });
}
