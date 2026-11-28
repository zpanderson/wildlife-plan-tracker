import 'package:material_ui/material_ui.dart';

/// Entries tab. Placeholder until the year's entry list arrives (S01-11).
class EntriesScreen extends StatelessWidget {
  const EntriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Entries')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Logged work will appear here.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
