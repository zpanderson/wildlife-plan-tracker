// S14-1: the plan form's provider, on the real bundle. Plain tests, because
// a `testWidgets` hangs loading an asset over 50 KB.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('S14-1: the bundled plan form loads as an asset, beside the report '
      'form', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect((await container.read(planFormProvider.future)).id, 'pwd885');
    expect(
      (await container.read(formDefinitionProvider.future)).form,
      'pwd888',
    );
  });
}
