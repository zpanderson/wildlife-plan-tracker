import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';

import '../../support/test_app.dart';

final url = Uri.parse(
  'https://tpwd.texas.gov/publications/pwdpubs/media/guide.pdf#page=14',
);

void main() {
  late FakeNetworkCheck network;
  late FakeUrlLauncher launcher;
  late BrowserLinkOpener opener;

  setUp(() {
    network = FakeNetworkCheck();
    launcher = FakeUrlLauncher();
    opener = BrowserLinkOpener(networkCheck: network, launch: launcher.call);
  });

  test('S02-4 AC4: offline, nothing is launched', () async {
    network.online = false;

    expect(await opener.open(url), LinkOpenResult.offline);
    expect(network.checked, [url]);
    expect(launcher.calls, isEmpty);
  });

  test(
    'S02-4 AC5: online, the link opens in an external app (the browser)',
    () async {
      expect(await opener.open(url), LinkOpenResult.opened);
      expect(launcher.calls, [
        (url: url, mode: LaunchMode.externalApplication),
      ]);
    },
  );

  test('S02-4 AC5: a link no app can launch gives noApp', () async {
    launcher.result = false;
    expect(await opener.open(url), LinkOpenResult.noApp);

    launcher.error = PlatformException(code: 'ACTIVITY_NOT_FOUND');
    expect(await opener.open(url), LinkOpenResult.noApp);
    expect(launcher.calls, hasLength(2));
  });

  test('S02-4: the app launches with url_launcher by default', () {
    final opener = BrowserLinkOpener(networkCheck: network);
    expect(opener.launch, isNotNull);
  });

  test('S02-4: no code calls canLaunchUrl, so http links need no extra package query', () {
    final callers = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsStringSync().contains('canLaunch'))
          file.path,
    ];
    expect(callers, isEmpty);
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:scheme="http"'));
    expect(manifest, contains('android:scheme="https"'));
  });

  test('S02-4 (QA observation): a tel: link opens without a network check, even offline', () async {
    network.online = false;
    final tel = Uri.parse('tel:+13252473065');
    expect(await opener.open(tel), LinkOpenResult.opened);
    expect(network.checked, isEmpty);
    expect(launcher.calls, [(url: tel, mode: LaunchMode.externalApplication)]);
  });
}
