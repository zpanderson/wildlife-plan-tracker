import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/catalog.dart' show placesFor;
import '../catalog/catalog_provider.dart';
import '../data/watch_providers.dart' show PropertyYear;
import '../domain/report/entries_off_map.dart';
import 'report_providers.dart';

/// The year's entries to tie to the map (S13-5; `entriesOffMap`), again
/// whenever the report changes. Null while the report loads or when it
/// fails or is gone. Without the catalog there are none, since Log work
/// then offers no places either.
final entriesOffMapProvider = Provider.autoDispose
    .family<List<EntryOffMap>?, PropertyYear>((ref, key) {
      final report = ref.watch(yearReportProvider(key)).value;
      final catalog = ref.watch(catalogProvider).value;
      if (report == null) return null;
      if (catalog == null) return const [];
      return entriesOffMap(report, (practice) {
        final key = practice.catalogKey;
        return placesFor(
          key == null ? null : catalog.byKey(key),
          practice.unit,
        );
      });
    });
