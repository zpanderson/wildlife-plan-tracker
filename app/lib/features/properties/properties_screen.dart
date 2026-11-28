import 'package:material_ui/material_ui.dart';

/// Properties tab. Placeholder until the property list arrives (S01-7).
class PropertiesScreen extends StatelessWidget {
  const PropertiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Properties')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your properties will appear here.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
