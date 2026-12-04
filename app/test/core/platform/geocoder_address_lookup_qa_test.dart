// QA (round 8) for S04-3 AC11: what `GeocoderAddressLookup.isAvailable()`
// keeps, through the plugin's test hooks (`PigeonOverrides`), as in
// `geocoder_address_lookup_test.dart`: calls during a check that fails share
// it and the next call asks again; a timed-out check whose answer comes
// late is still not kept.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
// The plugin's test hooks are only in its generated source.
// ignore: implementation_imports
import 'package:geocoding_android/src/geocoder/geocoder.g.dart'
    show PigeonOverrides;
import 'package:wildlife_plan_tracker/core/platform/address_lookup.dart';

void main() {
  var sdkChecks = 0;
  var presenceChecks = 0;

  setUp(() {
    sdkChecks = 0;
    presenceChecks = 0;
    PigeonOverrides.geocoder_isPresent = () async {
      presenceChecks++;
      return true;
    };
  });
  tearDown(PigeonOverrides.pigeon_reset);

  test('QA S04-3 AC11: calls made while a check runs share it even when it '
      'throws: each gets false, the phone is asked once, and the next call '
      'asks again', () async {
    final answer = Completer<int>();
    PigeonOverrides.build_getSdkVersion = () {
      sdkChecks++;
      return sdkChecks == 1 ? answer.future : Future.value(34);
    };
    final lookup = GeocoderAddressLookup();
    final calls = [for (var i = 0; i < 3; i++) lookup.isAvailable()];
    answer.completeError(StateError('busy'));
    expect(await Future.wait(calls), [false, false, false]);
    expect(sdkChecks, 1);

    expect(await lookup.isAvailable(), isTrue);
    expect(sdkChecks, 2);
    expect(await lookup.isAvailable(), isTrue);
    expect(sdkChecks, 2);
    expect(presenceChecks, 1);
  });

  test('QA S04-3 AC11: calls made while a check times out share it; a late '
      'true answer from the timed-out check is not kept, and the next call '
      'asks again', () async {
    final late = Completer<int>();
    PigeonOverrides.build_getSdkVersion = () {
      sdkChecks++;
      return sdkChecks == 1 ? late.future : Future.value(32);
    };
    final lookup = GeocoderAddressLookup(
      timeout: const Duration(milliseconds: 30),
    );
    final first = lookup.isAvailable();
    final second = lookup.isAvailable();
    expect(await first, isFalse);
    expect(await second, isFalse);
    expect(sdkChecks, 1);
    // The timed-out check answers "Android 14" after all.
    late.complete(34);
    await Future<void>.delayed(Duration.zero);
    // Not kept: the next call asks the phone again, which now says 12L.
    expect(await lookup.isAvailable(), isFalse);
    expect(sdkChecks, 2);
    // That false came from a completed check, so it is kept.
    expect(await lookup.isAvailable(), isFalse);
    expect(sdkChecks, 2);
    // The abandoned check ran on to ask for the Geocoder (it asks nothing
    // online); its answer went nowhere.
    expect(presenceChecks, 1);
  });
}
