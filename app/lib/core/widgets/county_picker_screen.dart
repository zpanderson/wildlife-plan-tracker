import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/county_directory.dart';
import '../catalog/county_directory_provider.dart';

/// "Choose county" (S02-6 AC1): every county in `search` order, filtered as
/// the user types. Pops with the chosen [County].
class CountyPickerScreen extends ConsumerStatefulWidget {
  const CountyPickerScreen({
    super.key,
    this.initialQuery = '',
    this.exclude = const {},
  });

  /// Search text to start with, e.g. Sprint 1's county text (AC5).
  final String initialQuery;

  /// FIPS codes of counties left out of the list, e.g. the County and the
  /// counties already added under "Additional counties" (S03-29 AC8).
  final Set<String> exclude;

  /// Opens the picker and returns the chosen county, or null.
  static Future<County?> open(
    BuildContext context, {
    String query = '',
    Set<String> exclude = const {},
  }) => Navigator.of(context).push<County>(
    MaterialPageRoute(
      builder: (_) => CountyPickerScreen(initialQuery: query, exclude: exclude),
    ),
  );

  @override
  ConsumerState<CountyPickerScreen> createState() => _CountyPickerState();
}

class _CountyPickerState extends ConsumerState<CountyPickerScreen> {
  late final _search = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final directory = ref.watch(countyDirectoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose county')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _search,
              autofocus: widget.initialQuery.isEmpty,
              decoration: const InputDecoration(
                labelText: 'Search counties',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: switch (directory) {
              AsyncData(:final value) => _results(value),
              AsyncError() => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text("The county list couldn't be loaded."),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }

  Widget _results(CountyDirectory directory) {
    final counties = [
      for (final county in directory.search(_search.text))
        if (!widget.exclude.contains(county.fips)) county,
    ];
    if (counties.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No county matches that name.'),
        ),
      );
    }
    return ListView.builder(
      itemCount: counties.length,
      itemBuilder: (context, index) {
        final county = counties[index];
        return ListTile(
          key: ValueKey('county-${county.fips}'),
          title: Text(county.displayName),
          onTap: () => Navigator.of(context).pop(county),
        );
      },
    );
  }
}
