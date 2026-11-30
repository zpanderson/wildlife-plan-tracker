import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/catalog/catalog.dart';
import '../../core/catalog/catalog_provider.dart';
import 'open_link.dart';

/// "Learn more about" and the practice's name: the tooltip of the catalog picker's button and
/// the title of the links sheet (S02-4 AC1, AC2).
String learnMoreTitle(CatalogPractice practice) =>
    'Learn more about ${practice.name}';

/// The catalog picker's info button for [practice] (S02-4 AC1). It opens
/// the practice's only link, or a sheet listing its links. It takes the tap,
/// so the row's own action (opening the editor) doesn't run.
class LearnMoreButton extends ConsumerWidget {
  const LearnMoreButton({super.key, required this.practice});

  final CatalogPractice practice;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    icon: const Icon(Icons.info_outline),
    tooltip: learnMoreTitle(practice),
    onPressed: () => showLearnMore(context, ref, practice),
  );
}

/// Opens [practice]'s TPWD material: its link when it has one, otherwise a
/// bottom sheet titled [learnMoreTitle] listing every link (S02-4 AC2).
Future<void> showLearnMore(
  BuildContext context,
  WidgetRef ref,
  CatalogPractice practice,
) async {
  final references = practice.references;
  if (references.isEmpty) return;
  if (references.length == 1) {
    return openLink(context, ref, references.single.uri);
  }
  final chosen = await showModalBottomSheet<CatalogReference>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(
              header: true,
              child: Text(
                learnMoreTitle(practice),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          for (final reference in references)
            ListTile(
              title: Text(reference.title),
              subtitle: Text(reference.uri.host),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => Navigator.of(context).pop(reference),
            ),
        ],
      ),
    ),
  );
  // The sheet closes first, so a message about the link shows on the screen.
  if (chosen != null && context.mounted) {
    await openLink(context, ref, chosen.uri);
  }
}

/// The practice editor's "Learn more" section (S02-4 AC3): one row per TPWD
/// link of the catalog practice [catalogKey]. Nothing shows for a custom
/// practice, a key the catalog doesn't have, or while the catalog is loading
/// or has failed.
class LearnMoreSection extends ConsumerWidget {
  const LearnMoreSection({super.key, required this.catalogKey});

  final String? catalogKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = catalogKey;
    if (key == null) return const SizedBox.shrink();
    final practice = switch (ref.watch(catalogProvider)) {
      AsyncData(:final value) => value.byKey(key),
      _ => null,
    };
    final references = practice?.references ?? const <CatalogReference>[];
    if (references.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('learn-more'),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Learn more',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final reference in references)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(reference.title),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => openLink(context, ref, reference.uri),
            ),
        ],
      ),
    );
  }
}
