import 'package:material_ui/material_ui.dart';

/// Home tab. Placeholder until the dashboard arrives (S01-7, S01-10).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Your plan progress will appear here.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
