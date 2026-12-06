// A scope to call a feature's functions that take a `WidgetRef` from a test
// (S05-25 AC1: `showHiddenFeature`, which replaced
// `MapFilterStore.showFeature`).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps a [ProviderScope] with [overrides] and returns a [WidgetRef] from
/// inside it. [watch] runs in its build, so the providers it watches stay
/// alive and loaded as a screen's would.
Future<WidgetRef> pumpRefScope(
  WidgetTester tester,
  List<Override> overrides, {
  void Function(WidgetRef ref)? watch,
}) async {
  late WidgetRef captured;
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: Consumer(
        builder: (context, ref, _) {
          captured = ref;
          watch?.call(ref);
          return const SizedBox();
        },
      ),
    ),
  );
  await tester.pump();
  return captured;
}
