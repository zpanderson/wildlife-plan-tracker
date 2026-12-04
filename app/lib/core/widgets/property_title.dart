import 'package:material_ui/material_ui.dart';

import 'property_switcher_sheet.dart';

/// The hint a screen reader gives for tapping [PropertyTitle].
const switchPropertyHint = 'Switch property';

/// The current property's name with a dropdown arrow, as an app bar's
/// title: tapping it opens "Switch property" (S01-7 AC8). Home and the Map
/// tab use it (S04-5 AC1, design 4.3).
///
/// With [enabled] false it doesn't open the sheet and its arrow is dimmed:
/// the Map tab turns it off while a tool runs (S04-5 AC3). The name keeps
/// its color, so it stays readable.
///
/// With [offerAllProperties] (the Map tab's), the sheet offers "All
/// properties" (S04-14 AC2); Home's never does.
class PropertyTitle extends StatelessWidget {
  const PropertyTitle({
    super.key,
    required this.name,
    this.enabled = true,
    this.offerAllProperties = false,
  });

  final String name;
  final bool enabled;
  final bool offerAllProperties;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      onTapHint: enabled ? switchPropertyHint : null,
      child: InkWell(
        onTap: enabled
            ? () => offerAllProperties
                  ? showPropertySwitcher(context, offerAllProperties: true)
                  : showPropertySwitcher(context)
            : null,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
                Icon(
                  Icons.arrow_drop_down,
                  color: enabled ? null : Theme.of(context).disabledColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
