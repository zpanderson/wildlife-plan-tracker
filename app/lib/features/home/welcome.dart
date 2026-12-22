import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app/app_routes.dart';
import '../../core/app/app_theme.dart';
import '../../core/domain/about_texts.dart' show appDisplayName;

/// Home's first-run sentence (S09-10, I2).
const welcomeText = 'Track your wildlife plan and build the yearly report.';

/// The three steps, in order (S09-10).
const welcomeSteps = ['Add your property', 'Enter your plan', 'Log work'];

/// Home with no property yet (S09-10; ux-review.md I2): the app's name,
/// what it does in one sentence, the three steps to start, and "Add
/// property". The other tabs keep their short prompt.
class Welcome extends StatelessWidget {
  const Welcome({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        key: const ValueKey('home-welcome'),
        padding: const EdgeInsets.all(AppSpace.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.landscape_outlined,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpace.l),
              Semantics(
                header: true,
                child: Text(
                  appDisplayName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpace.s),
              Text(
                welcomeText,
                textAlign: TextAlign.center,
                style: theme.bodyText,
              ),
              const SizedBox(height: AppSpace.xl),
              for (final (i, step) in welcomeSteps.indexed)
                Padding(
                  key: ValueKey('welcome-step-$i'),
                  padding: const EdgeInsets.only(bottom: AppSpace.m),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                        child: Text('${i + 1}'),
                      ),
                      const SizedBox(width: AppSpace.m),
                      Expanded(child: Text(step, style: theme.bodyText)),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpace.l),
              FilledButton.icon(
                key: const ValueKey('welcome-add-property'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpace.primaryAction),
                ),
                onPressed: () => context.push(AppRoutes.newProperty),
                icon: const Icon(Icons.add),
                label: const Text('Add property'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
