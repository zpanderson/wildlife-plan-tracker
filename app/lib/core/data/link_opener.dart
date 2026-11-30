import 'package:flutter/services.dart' show PlatformException;
import 'package:url_launcher/url_launcher.dart';

import 'network_check.dart';

/// What happened when a web link was opened.
enum LinkOpenResult {
  opened,

  /// The link's host couldn't be reached, so nothing was launched.
  offline,

  /// No app on the phone can open web links.
  noApp,
}

/// Opens web links, such as a catalog practice's TPWD references (IMP-10),
/// in the phone's browser. Widget tests use a fake.
abstract interface class LinkOpener {
  Future<LinkOpenResult> open(Uri url);
}

/// Launches [url] in [mode]; `url_launcher`'s `launchUrl` in the app.
typedef UrlLauncher = Future<bool> Function(Uri url, {LaunchMode mode});

/// [LinkOpener] that, for a web link, asks [networkCheck] first and
/// launches only when the link's host can be reached, in an external app
/// (the browser). Other links (tel:, mailto:) launch without a check.
class BrowserLinkOpener implements LinkOpener {
  const BrowserLinkOpener({
    required this.networkCheck,
    this.launch = launchUrl,
  });

  final NetworkCheck networkCheck;
  final UrlLauncher launch;

  @override
  Future<LinkOpenResult> open(Uri url) async {
    // Only web links need a connection; a tel: or mailto: link hands off to
    // the phone or mail app at once.
    final isWeb = const {'http', 'https'}.contains(url.scheme.toLowerCase());
    if (isWeb && !await networkCheck.isOnline(url)) {
      return LinkOpenResult.offline;
    }
    try {
      final launched = await launch(url, mode: LaunchMode.externalApplication);
      return launched ? LinkOpenResult.opened : LinkOpenResult.noApp;
    } on PlatformException {
      return LinkOpenResult.noApp;
    }
  }
}
