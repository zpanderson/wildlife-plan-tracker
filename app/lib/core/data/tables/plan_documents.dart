// Drift's `check()` refers to the column being declared, which the linter
// reads as a getter returning itself.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'common.dart';
import 'documents.dart';
import 'plan_versions.dart';

/// The attached files of a plan version (PLN-3, IMP-1): documents and page
/// photos in one ordered list (Q41). Several versions can link the same
/// document (S02-12).
@TableIndex(
  name: 'plan_documents_version_position',
  columns: {#planVersionId, #position},
)
class PlanDocuments extends Table with CommonColumns {
  TextColumn get planVersionId => text().references(PlanVersions, #id)();
  TextColumn get documentId => text().references(Documents, #id)();

  /// The file's place in the version's list, 1 to n. Not a page number: a
  /// PDF in the list has many pages. Not UNIQUE, because reordering
  /// rewrites the numbers in one transaction; the repository keeps them 1
  /// to n.
  IntColumn get position => integer().check(position.isBiggerOrEqualValue(1))();
}
