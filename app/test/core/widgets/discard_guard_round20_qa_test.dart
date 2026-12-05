// QA round 20 (S04-22, observation 70's change): what a guarded form does
// when its `discard` throws while navigation that replaces the stack (a
// tapped reminder) drops it. As built, outside observation 70's `try`;
// S04-35 AC13 covers it since 2026-12-05.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';

import '../../support/discard_helpers.dart';

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _name = TextEditingController(text: 'Feeder 4');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DiscardGuard(
    inputs: () => [_name.text],
    listenable: _name,
    discard: () async => throw StateError('file not deleted'),
    child: Scaffold(
      appBar: AppBar(title: const Text('Sample form')),
      body: TextField(controller: _name),
    ),
  );
}

void main() {
  // Changed on 2026-12-05 by S04-35 AC13 (observation 77): the form is now
  // usable again: registered again while it has a change, and Back asks
  // "Discard changes?" while it has one and closes it at once when it
  // doesn't. Was "(as built): … stays open, unregistered, and Back no
  // longer closes it or asks". "Keep editing" is tapped, since this form's
  // discard always throws.
  testWidgets('QA observation 77 (S04-35 AC13): a form whose `discard` '
      'throws after "Discard" from a notification stays open and usable: '
      'registered again, and Back asks while it has a change and closes it '
      'when it has none', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('Start')),
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const _Form()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Feeder 5');
    await tester.pump();
    final guards = container.read(formGuardsProvider);
    expect(guards.hasChanges, isTrue);

    final answer = guards.mayReplaceStack();
    final failed = expectLater(answer, throwsStateError);
    await tester.pumpAndSettle();
    await tester.tap(dialogButton('Discard'));
    await tester.pumpAndSettle();
    await failed;

    // The navigation is dropped: the form is still open, with its text.
    expect(find.text('Sample form'), findsOneWidget);
    expect(find.text('Feeder 5'), findsOneWidget);
    expect(guards.hasChanges, isTrue, reason: 'registered again');

    // Back, the system's and the app bar's, asks while it has a change.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(dialogButton('Keep editing'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(dialogButton('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Sample form'), findsOneWidget);

    // With no change, Back closes it at once.
    await tester.enterText(find.byType(TextField), 'Feeder 4');
    await tester.pump();
    expect(guards.hasChanges, isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Sample form'), findsNothing);
    expect(find.text('Start'), findsOneWidget);
  });
}
