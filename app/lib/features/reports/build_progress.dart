import 'package:material_ui/material_ui.dart';

import '../../core/domain/report/built_report_texts.dart';

/// A build running (S06-13 AC10; design 6.1): "Building the PDF…" with
/// "Stop", in the place of "Build PDF".
class BuildProgress extends StatelessWidget {
  const BuildProgress({super.key, required this.onStop});

  /// "Stop"; null once it was tapped, while the build ends.
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('build-progress'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  buildingPdfText,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              TextButton(
                key: const ValueKey('build-stop'),
                onPressed: onStop,
                child: const Text(stopLabel),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

/// "Stop building the PDF?" (S06-13 AC7; D43): asked before the screen is
/// left, or replaced by a notification's route, while a build runs. True
/// for "Stop and leave"; "Keep building", system back and a tap outside
/// are false.
Future<bool> askStopBuilding(BuildContext context) async {
  final stop = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text(StopBuildingTexts.title),
      content: const Text(StopBuildingTexts.text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(StopBuildingTexts.keepBuilding),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(StopBuildingTexts.stopAndLeave),
        ),
      ],
    ),
  );
  return stop ?? false;
}
