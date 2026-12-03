// QA (round 8) for S04-3 AC10: the empty card's address sentence comes and
// goes with the offline banner while the tab is open (failing tiles, a slow
// network check), and when the Map tab asks `isAvailable()`: once per map
// state, which the tab keeps across tab switches. Fake surface.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import 'map_screen_test.dart' show MapTestApp, navTab, openMap;

final _sentence = find.text(emptyMapAddressSentence);
final _banner = find.text(offlineBannerText);
final _title = find.text(emptyMapTitle);

void main() {
  testWidgets('QA S04-3 AC10: online with the lookup available, tiles that '
      'fail later bring the banner and take the sentence away; tiles that '
      'load again bring it back', (tester) async {
    final map = MapTestApp();
    map.app.network.online = true;
    map.app.addressLookup.available = true;
    await map.property('Rocking R');
    await map.pump(tester);
    await openMap(tester);
    expect(_title, findsOneWidget);
    expect(_banner, findsNothing);
    expect(_sentence, findsOneWidget);

    map.surface.tilesFailed();
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);
    expect(_title, findsOneWidget);
    expect(_sentence, findsNothing);

    map.surface.tilesRecovered();
    await tester.pumpAndSettle();
    expect(_banner, findsNothing);
    expect(_sentence, findsOneWidget);
    expect(map.app.addressLookup.requests, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA S04-3 AC10 (observation 2): while the network check has not '
      'answered, the sentence shows; when it answers "offline" the banner '
      'comes and the sentence goes', (tester) async {
    final map = MapTestApp();
    map.app.addressLookup.available = true;
    final later = map.app.network.answerLater = Completer<bool>();
    await map.property('Rocking R');
    await map.pump(tester);
    await openMap(tester);
    expect(_banner, findsNothing);
    expect(_sentence, findsOneWidget);
    later.complete(false);
    await tester.pumpAndSettle();
    expect(_banner, findsOneWidget);
    expect(_sentence, findsNothing);
  });

  testWidgets('QA S04-3 AC10 (observation 1): the Map tab asks isAvailable() '
      'once when its map state is made, the first time the tab opens; the '
      'state and its answer are kept across tab switches, so a lookup that '
      'has become available shows no sentence until the state is made '
      'again', (tester) async {
    final map = MapTestApp();
    map.app.network.online = true;
    await map.property('Rocking R');
    await map.pump(tester);
    final atStart = map.app.addressLookup.availabilityChecks;
    await openMap(tester);
    expect(_title, findsOneWidget);
    expect(_sentence, findsNothing);
    final firstOpen = map.app.addressLookup.availabilityChecks;
    expect(firstOpen, atStart + 1);

    map.app.addressLookup.available = true;
    await tester.tap(navTab('Home'));
    await tester.pumpAndSettle();
    await openMap(tester);
    expect(map.app.addressLookup.availabilityChecks, firstOpen);
    expect(_title, findsOneWidget);
    expect(_sentence, findsNothing);
    expect(map.app.addressLookup.requests, isEmpty);
  });
}
