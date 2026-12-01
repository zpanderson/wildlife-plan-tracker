import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/map/saved_imagery.dart';
import 'map_providers.dart';

/// Property details' "Saved imagery" section (S03-8 AC13): the size of the
/// tile store, which every property shares, and "Clear saved imagery".
/// Here in `core/map/` so Property details (S03-1) and S03-28's saving can
/// show it.
class SavedImagerySection extends ConsumerStatefulWidget {
  const SavedImagerySection({super.key, this.inset = 16});

  /// The space at the section's sides: 16 on its own, 0 inside a screen
  /// that already pads its content, as Property details does (D03-112).
  final double inset;

  @override
  ConsumerState<SavedImagerySection> createState() =>
      _SavedImagerySectionState();
}

class _SavedImagerySectionState extends ConsumerState<SavedImagerySection> {
  late Future<int> _size;

  @override
  void initState() {
    super.initState();
    _size = ref.read(savedImageryProvider).sizeBytes();
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(clearSavedImageryTitle),
        content: const Text(clearSavedImageryMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final store = ref.read(savedImageryProvider);
    final cleared = store.clear().then((_) => store.sizeBytes());
    setState(() {
      _size = cleared;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inset = widget.inset;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(inset, 16, inset, 8),
          child: Semantics(
            header: true,
            child: Text(savedImageryTitle, style: theme.textTheme.titleMedium),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: inset),
          title: FutureBuilder<int>(
            future: _size,
            builder: (context, snapshot) => Text(
              snapshot.hasError
                  ? "Saved imagery: the size couldn't be read"
                  : snapshot.hasData
                  ? savedImageryLabel(snapshot.requireData)
                  : 'Saved imagery: …',
            ),
          ),
          subtitle: const Text(savedImageryScope),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: OutlinedButton.icon(
            onPressed: _clear,
            icon: const Icon(Icons.delete_outline),
            label: const Text(clearSavedImageryButton),
          ),
        ),
      ],
    );
  }
}
