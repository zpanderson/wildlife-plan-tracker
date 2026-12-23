import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../catalog/county_directory_provider.dart';
import '../catalog/ecoregion_data_provider.dart';
import '../catalog/form_file_provider.dart';
import '../data/database.dart';
import '../data/mappers.dart';
import '../data/providers.dart';
import '../data/watch_providers.dart';
import '../domain/plan_reading/plan_proposals.dart';
import '../domain/plan_reading/plan_reading.dart';
import '../domain/plan_reading/plan_says.dart';
import '../domain/plan_reading/word_fields.dart';
import '../platform/file_store.dart';
import '../reading/plan_reader.dart';
import '../reading/word_fields_reader.dart';
import '../reading/word_plan_reader.dart';
import 'today.dart';

/// Reads a Word file's fields, in an isolate of its own; a widget test, which
/// has no isolates or files, gives its own.
final wordFieldsReaderProvider =
    Provider<Future<WordReading> Function(String path)>((ref) => readWordFile);

/// The readers of an attached plan (S14-4; plan-reading design 6.2), best
/// first: the first that takes a file's kind reads it. A PDF's and a scan's
/// join here (S14-6, S14-8), and the Attach step's card and file lines then
/// say so.
final planReadersProvider = Provider<List<PlanReader>>(
  (ref) => [
    WordPlanReader(
      form: () => ref.read(planFormProvider.future),
      lists: () async {
        final counties = await ref.read(countyDirectoryProvider.future);
        return PlanLists(
          county: (text) => switch (counties.matchCounty(text)) {
            final county? => (fips: county.fips, name: county.name),
            null => null,
          },
          ecoregions: await ref.read(ecoregionDataProvider.future),
        );
      },
      today: () => ref.read(todayProvider),
      readFile: ref.watch(wordFieldsReaderProvider),
    ),
  ],
);

/// An attached file as [planFileReadingProvider] knows it. A replaced file
/// is another row, so what this names never changes.
typedef PlanFileRef = ({String name, FileKey? key});

/// [document] as [planFileReadingProvider] knows it.
PlanFileRef planFileRef(Document document) =>
    (name: document.fileName, key: document.fileKey);

/// What an attached file says, or null when no reader takes its kind. It is
/// worked out when a screen needs it and never stored (D95).
final planFileReadingProvider = FutureProvider.autoDispose
    .family<PlanReading?, PlanFileRef>((ref, file) async {
      final named = PlanSourceFile(name: file.name, path: '');
      final reader = ref
          .watch(planReadersProvider)
          .where((reader) => reader.reads(named))
          .firstOrNull;
      if (reader == null) return null;
      final key = file.key;
      if (key == null) {
        return const PlanReading.notRead(PlanReadOutcome.unreadable);
      }
      final copy = await ref.read(fileStoreProvider).open(key);
      return reader.read(PlanSourceFile(name: file.name, path: copy.path));
    }, retry: noRetry);

/// What the plan version's attached files say, for the wizard's "From your
/// plan": the ones that were read so far.
final planSaysProvider = Provider.autoDispose.family<PlanSays, String>(
  (ref, versionId) => PlanSays([
    for (final document
        in ref.watch(planDocumentsProvider(versionId)).value ??
            const <Document>[])
      if (document.deletedAt == null)
        if (ref.watch(planFileReadingProvider(planFileRef(document))).value
            case final reading? when reading.outcome == PlanReadOutcome.read)
          reading,
  ]),
);
