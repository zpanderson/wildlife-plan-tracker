import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/database.dart';
import '../../core/data/providers.dart';
import '../../core/data/watch_providers.dart';
import '../../core/domain/activity.dart';
import '../../core/domain/plan_input.dart';
import '../plan/coverage_banner.dart';
import 'wizard_layout.dart';

/// Step 3: tick the plan's activities, with the coverage warning updating
/// as boxes are ticked (S01-8 AC17–AC20). Unticking an activity that has
/// practices asks first and removes them (S01-9 AC12).
class ActivitiesStep extends ConsumerStatefulWidget {
  const ActivitiesStep({
    super.key,
    required this.draft,
    required this.onBack,
    required this.onNext,
  });

  final PlanVersion draft;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<ActivitiesStep> createState() => _ActivitiesStepState();
}

class _ActivitiesStepState extends ConsumerState<ActivitiesStep> {
  late final Set<Activity> _ticked = widget.draft.activities.toSet();
  String? _error;
  var _saving = false;

  Future<void> _toggle(Activity activity, bool tick) async {
    if (tick) {
      setState(() {
        _ticked.add(activity);
        _error = null;
      });
      return;
    }
    final practices =
        ref.read(practicesProvider(widget.draft.id)).value ?? const [];
    final count = practices.where((p) => p.activity == activity).length;
    if (count == 0) {
      setState(() => _ticked.remove(activity));
      return;
    }
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(removePracticesQuestion(activity, count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove != true || !mounted) return;
    await ref
        .read(planImportServiceProvider)
        .removeActivity(widget.draft.id, activity);
    if (mounted) setState(() => _ticked.remove(activity));
  }

  Future<void> _next() async {
    if (_saving) return;
    if (_ticked.isEmpty) {
      setState(() => _error = 'Tick at least one activity to continue.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(planImportServiceProvider)
          .saveActivitiesStep(widget.draft.id, _ticked);
      widget.onNext();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the practices loaded so unticking can count them at once.
    ref.watch(practicesProvider(widget.draft.id));
    final error = _error;
    return WizardStepBody(
      content: [
        const Text('Tick each activity your plan includes.'),
        const SizedBox(height: 16),
        CoverageBanner(activities: _ticked),
        const SizedBox(height: 8),
        for (final activity in Activity.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(activity.label),
            value: _ticked.contains(activity),
            onChanged: (tick) => _toggle(activity, tick ?? false),
          ),
        if (error != null) StepError(error),
      ],
      actions: stepActions(
        onBack: widget.onBack,
        primary: 'Next',
        onPrimary: _saving ? null : _next,
      ),
    );
  }
}
