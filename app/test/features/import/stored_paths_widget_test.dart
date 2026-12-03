// S03-23 AC2 and AC4 in the app: the wizard opens and removes plan files at
// the paths the file store builds, whatever a row's stored local_path says.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';

import '../../support/test_app.dart';

void main() {
  for (final stored in [
    '../shared_prefs/x.xml',
    'wildlife_plan_tracker.sqlite',
    '/data/data/com.wildlifeplantracker.app/app_flutter/device_id',
  ]) {
    testWidgets(
      'S03-23 AC2 AC4: a plan file whose local_path is "$stored" opens and is removed at its own documents/ path',
      (tester) async {
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.importService.attachFiles(draft.id, [pickedFile('Plan.pdf')]);
        final id = newId();
        await app.documents.add(
          id: id,
          propertyId: property.id,
          kind: DocumentKind.planSource,
          fileName: 'Hostile.pdf',
          localPath: stored,
          mimeType: 'application/pdf',
          sizeBytes: 2400000,
        );
        await app.planDocuments.link(draft.id, [id]);
        final own = 'documents/${property.id}/$id.pdf';

        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));
        await tapVisible(tester, find.text('Hostile.pdf'));

        expect(app.opener.calls.single.path, '${FakeFileStore.root}/$own');
        expect(app.opener.calls.single.mimeType, 'application/pdf');

        await fileOption(tester, 'Hostile.pdf', 'Remove');
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(app.store.deleted, [own]);
        expect(await app.documents.getById(id), isNull);
      },
    );
  }
}
