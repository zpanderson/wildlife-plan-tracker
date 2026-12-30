// S07-5: a property's species list on screen: the repository (one that can
// be told to fail), the species picker and its box opened on their own
// (with no form), and the large-text view.
import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_species_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/species.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_box.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_group_heading.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';

import 'system_bar_checks.dart' show GuardView;
import 'test_app.dart';

/// [app]'s species repository, which fails each write with [failWith]
/// while it is set, and can hold a write until [hold] completes.
class TestSpeciesRepository extends PropertySpeciesRepository {
  TestSpeciesRepository(TestApp app)
    : super(
        app.db,
        clock: app.clock,
        currentUserId: () async => 'local:test-user',
      );

  /// What each write throws while set: a [WriteRefused] or another
  /// [Exception].
  Object? failWith;

  /// While set, each write waits for it first.
  Completer<void>? hold;

  Future<void> _before() async {
    if (hold case final hold?) await hold.future;
    if (failWith case final error?) throw error;
  }

  @override
  Future<PropertySpeciesInfo> setListed(
    String propertyId,
    String speciesKey, {
    required bool listed,
  }) async {
    await _before();
    return super.setListed(propertyId, speciesKey, listed: listed);
  }

  @override
  Future<PropertySpeciesInfo> addCustom(
    String propertyId, {
    required String name,
    required String group,
  }) async {
    await _before();
    return super.addCustom(propertyId, name: name, group: group);
  }

  @override
  Future<PropertySpeciesInfo> rename(
    String propertyId,
    String speciesKey, {
    String? name,
    String? group,
  }) async {
    await _before();
    return super.rename(propertyId, speciesKey, name: name, group: group);
  }
}

/// A refused write (D45).
const refusedWrite = WriteRefused(WriteRefusalReason.invalid, 'test');

/// The overrides that put [repository] in the app.
List<Override> speciesOverrides(TestSpeciesRepository repository) => [
  propertySpeciesRepositoryProvider.overrideWithValue(repository),
];

/// The species picker and its box on their own, with no form: a page with
/// "Open the picker" and "Open the box" buttons, under the app's theme and
/// [app]'s overrides. What each returned is in [SpeciesHarness].
class SpeciesHarness {
  SpeciesHarness(this.app, this.repository);

  final TestApp app;
  final TestSpeciesRepository repository;

  /// What the picker returned, once it has closed.
  final picked = <SpeciesInfo?>[];

  /// What the box returned, once it has closed.
  final boxed = <PropertySpeciesChoice?>[];

  /// The property the picker and the box are for.
  late String propertyId;

  /// Pumps the page.
  ///
  /// With [boxSpeciesFirst], the picker is a box's (S17-2).
  Future<void> pump(
    WidgetTester tester, {
    PropertySpeciesChoice? editing,
    bool boxSpeciesFirst = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...app.overrides, ...speciesOverrides(repository)],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () async => picked.add(
                        await SpeciesPicker.open(
                          context,
                          propertyId: propertyId,
                          boxSpeciesFirst: boxSpeciesFirst,
                        ),
                      ),
                      child: const Text('Open the picker'),
                    ),
                    TextButton(
                      onPressed: () async => boxed.add(
                        await showSpeciesBox(
                          context,
                          propertyId: propertyId,
                          editing: editing,
                        ),
                      ),
                      child: const Text('Open the box'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.text('Open the picker'));
    await tester.pumpAndSettle();
  }

  Future<void> openBox(WidgetTester tester) async {
    await tester.tap(find.text('Open the box'));
    await tester.pumpAndSettle();
  }
}

/// A harness for [app] with Home Ranch.
Future<SpeciesHarness> speciesHarness(TestApp app) async {
  final harness = SpeciesHarness(app, TestSpeciesRepository(app));
  harness.propertyId = (await app.addProperty('Home Ranch')).id;
  return harness;
}

/// The box's fields and buttons.
final boxName = find.byKey(const ValueKey('species-box-name'));
final boxKind = find.byKey(const ValueKey('species-box-kind'));
final boxSave = find.byKey(const ValueKey('species-box-save'));
final boxCancel = find.byKey(const ValueKey('species-box-cancel'));
final boxSameName = find.byKey(const ValueKey('species-box-same-name'));

/// Chooses [kind] (a group's name) in the box's "Kind".
Future<void> chooseKind(WidgetTester tester, String kind) async {
  await tester.tap(boxKind);
  await tester.pumpAndSettle();
  await tester.tap(find.text(kind).last);
  await tester.pumpAndSettle();
}

/// The texts under [field]'s decoration: its error, if any.
String? errorUnder(WidgetTester tester, Finder field) => tester
    .widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    )
    .decoration
    ?.errorText;

/// 320 dp wide, 640 high, with 2.0x text and Roboto, in [brightness].
Future<void> useNarrowLargeText(WidgetTester tester, Brightness brightness) =>
    GuardView(
      '320 x 640, 2.0x text, ${brightness.name}',
      width: 320,
      textScale: 2,
      brightness: brightness,
      inset: 0,
    ).apply(tester);

/// No text under [within] is cut short.
void expectNoClippedText(WidgetTester tester, Finder within) {
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    find.descendant(of: within, matching: find.byType(RichText)),
  )) {
    expect(paragraph.didExceedMaxLines, isFalse, reason: '${paragraph.text}');
  }
}

/// The guidelines every species surface meets at large text.
Future<void> expectGuidelines(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Pumps the whole app with [h]'s repository, at Home.
Future<void> pumpSpeciesApp(WidgetTester tester, SpeciesHarness h) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...h.app.overrides, ...speciesOverrides(h.repository)],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pushes [location] with the app's router.
Future<void> pushLocation(WidgetTester tester, String location) async {
  unawaited(
    GoRouter.of(tester.element(find.byType(Navigator).first)).push(location),
  );
  await tester.pumpAndSettle();
}

/// Opens every closed group heading ([SpeciesGroupHeading], S07-30) under
/// [within] (the picker's open "More species", or the "Species" screen's
/// "Not shown"), scrolling down through the list, then scrolls back to the
/// top.
Future<void> openSpeciesGroups(WidgetTester tester, Finder within) async {
  final scrollable = find
      .descendant(of: within, matching: find.byType(Scrollable))
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  final closed = find.descendant(
    of: within,
    matching: find.byWidgetPredicate(
      (w) => w is SpeciesGroupHeading && !w.open,
    ),
  );
  for (var i = 0; i < 200; i++) {
    if (closed.evaluate().isNotEmpty) {
      await tester.ensureVisible(closed.first);
      await tester.pumpAndSettle();
      await tester.tap(closed.first);
      await tester.pumpAndSettle();
      continue;
    }
    final before = position.pixels;
    position.jumpTo(
      (before + 300).clamp(position.minScrollExtent, position.maxScrollExtent),
    );
    await tester.pumpAndSettle();
    if (position.pixels == before) break;
  }
  position.jumpTo(position.minScrollExtent);
  await tester.pumpAndSettle();
}

/// The group headings ([SpeciesGroupHeading], S07-30) built, top to
/// bottom: each group's key, name, count and whether it is open.
List<(String, String, int, bool)> groupHeadings(WidgetTester tester) {
  final elements = find.byType(SpeciesGroupHeading).evaluate().toList()
    ..sort(
      (a, b) => tester
          .getTopLeft(find.byWidget(a.widget))
          .dy
          .compareTo(tester.getTopLeft(find.byWidget(b.widget)).dy),
    );
  return [
    for (final e in elements)
      if (e.widget case final SpeciesGroupHeading h)
        (
          h.section.group.key,
          h.section.group.name,
          h.section.species.length,
          h.open,
        ),
  ];
}
